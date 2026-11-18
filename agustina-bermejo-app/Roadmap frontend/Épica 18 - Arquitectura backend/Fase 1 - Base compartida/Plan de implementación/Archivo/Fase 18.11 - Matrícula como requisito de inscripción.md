---
proyecto: agustina-bermejo-app
tipo: fase de implementación
estado: diseñada, con preguntas abiertas
---

> [!warning] Archivada (7-oct-2026): fase mergeada, es historia; las reglas de negocio viven en el Registro. Vigente: [[Plan de implementación - Base compartida]], [[Registro de decisiones de facturación]]

# Fase 18.11 — Matrícula como requisito de inscripción

Parte de [[Plan de implementación - Base compartida]]. Pedido de Gabriel del 3 de octubre de
2026: "en algunas universidades vos tenés 2 matrículas, 1 por cuatrimestre, y si no pagás la
matrícula no podés anotarte a las materias. Quiero esa capacidad y que se tenga en cuenta
tanto en la inscripción como en la creación de cuotas."

No es un refactor: es una **feature nueva** que construye sobre [[Fase 18.10 - Emisión mensual de cuotas]].
Va en la Épica 18 porque toca billing, enrollment y las cuotas que emite 18.10.

## Decisiones de Gabriel (3 de octubre de 2026, noche)

- **La matrícula es requisito de inscripción.** Cada carrera define si cobra **1 o 2 matrículas por año**.
  - **1 (anual):** con la matrícula del año pagada alcanza para inscribirse a las materias de los dos cuatrimestres.
  - **2 (por cuatrimestre):** cada cuatrimestre exige su propia matrícula pagada completa.
- **Materia anual** (con 2 matrículas): exige la matrícula del **1.er cuatrimestre**.
- **Monto:** no es una regla fija (ni completo ni mitad). El precio de la matrícula se define al abrir el año y puede ir cambiando: cada matrícula se emite con el precio vigente de `ENROLLMENT_FEE` en el momento de emitirla (`PriceRevision`).
- **Descuento del ingresante de agosto:** opcional y con porcentaje configurable (hoy está fijo en 50% en `ProgramEnrollmentBillingScheduler.generateEnrollmentFee`). Se configura como `Percentage` (0 = sin descuento). Para no cambiar el comportamiento actual, las carreras existentes arrancan con 50% y se puede editar.
- **Condición:** pagada completa; un comprobante en revisión o un pago parcial no alcanzan.
- **Excepción:** director o administrativo, con motivo y registro.

## Cierre final (Gabriel, 4 de octubre de 2026)

- **Vencimiento de cuotas:** a los **10 días de emitida** (configurable). Ninguna nace vencida.
- **Suspendido que no regulariza:** baja y cancelación de la deuda del cohorte al **terminar el cuatrimestre en que se suspendió** (configurable).
- **Períodos irregulares:** ninguno por defecto; enero y febrero sin cuota los define el rango de cuotas del año lectivo.
- **Matrícula pagada en la admisión:** no recibe descuento de ingreso.

## Decisiones de Gabriel tras la revisión del PR #152 (4 de octubre de 2026)

- **Suspensión por falta de pago:** se **congela**: mientras está suspendido no se emite nada nuevo. Se levanta pagando lo que debía al suspenderse y desde ahí vuelve a recibir cuotas. Si no paga y termina el cohorte/ciclo, se lo da de baja y **su deuda de ese cohorte se cancela** (con motivo registrado); si se inscribe a otro cohorte arranca de cero.
- **Pausa académica:** configurable por año lectivo, por defecto **no paga** mientras está en pausa.
- **Pago anual (UPFRONT):** el alumno **vuelve a elegir plan cada año** al reinscribirse; si no elige, pasa a mensual y el planificador le emite matrícula y cuotas del año lectivo.
- **Becas:** configurable **por beca** a qué aplica (cuotas, matrícula o ambas); por defecto solo cuotas.
- **Matrícula de la solicitud de admisión:** es la **matrícula de ingreso** y cuenta para el ciclo del cohorte; no se emite otra.
- **Reactivación o alta después del cierre de la ventana:** la matrícula se emite en el momento con **vencimiento a 10 días** (configurable), nunca nace vencida.
- **Anticipación:** la matrícula se emite en la **ventana del 1 al 5 del mes anterior a la apertura** de la inscripción (configurable en meses; por defecto 1).
- **Mesas de examen:** exigen la matrícula **del ciclo en que el alumno cursó** esas materias, no la del ciclo nuevo.
- **Certificados:** no exigen nada a egresados, dados de baja ni a quien completó el plan; con "solo finales", la misma exención que mesas.
- **Cambio de configuración de un año en curso:** no puede generar matrículas de más (idempotencia por inscripción, año lectivo y número de matrícula, con índice único).

## Modelo de datos acordado con Gabriel (3 de octubre de 2026, noche) — manda sobre el resto de esta nota

**Año lectivo de la carrera** (hoy `ProgramYearBillingTemplate`: carrera + `Term` del año) es la unidad de configuración de cobro. Se configura por carrera y puede cambiar año a año. Define:
- cantidad de matrículas del ciclo (**1 o 2**);
- meses de matrícula de los que ya cursan (reinscripción) y, con 2, la del 2.º cuatrimestre se emite antes de que abra la inscripción a materias del 2.º cuatrimestre;
- rango y cantidad de cuotas mensuales;
- montos: **la misma cuota para todos los alumnos de la carrera en ese año lectivo**, sin importar en qué año de la carrera estén; los precios pueden cambiar durante el año.

**Cohortes** (marzo/agosto) solo definen las fechas del **ingresante** (admisión, inicio de cursada, matrícula de ingreso y su descuento opcional configurable). Un alumno que ingresó en 2026 factura en 2027 contra el **año lectivo 2027** de su carrera, no contra su cohorte ni su plantilla de ingreso. Esto reemplaza el vínculo fijo actual `ProgramEnrollment.programCohort → template` para la facturación (hoy un alumno de 2.º año factura contra la plantilla de su ingreso, que además ya agotó su cantidad de cuotas).

**Año** = **año lectivo**: la cursada va de **marzo a diciembre (10 meses)**. Enero y febrero no tienen cursada ni cuota: la matrícula de reinscripción que se emite antes de marzo pertenece al año lectivo que empieza, y las mesas de febrero pertenecen al año lectivo en que se cursó. No es año calendario. La cuenta de "1 o 2 matrículas por año" se hace por ciclo. La **matrícula de ingreso cuenta** como matrícula de ese ciclo (con 2 por año, cubre el cuatrimestre en que ingresa).

**Sin configuración:** si llega la ventana de emisión y el año lectivo de la carrera no está configurado, **no se emite nada para esa carrera y queda una alerta visible** para administración; al configurarlo, la ventana del 1 al 5 o la emisión manual completan lo pendiente.

**Cambio de precio a mitad de año:** las cuotas ya emitidas **conservan su precio**; el nuevo aplica a las que se emitan desde el cambio.

**Planificador:** `MonthlyChargePlanner` resuelve, por alumno y mes, el año lectivo vigente de su carrera y desde ahí todas las preguntas de la sección "Motor de decisión de cargos".

## Motor de decisión de cargos (Gabriel, 3 de octubre de 2026, noche)

**Cuándo se emite (alternativa 1, elegida por Gabriel):**
- El job corre del **día 1 al 5** de cada mes. El día 1 emite; los días 2 a 5 solo completan lo que falló o no corrió. Fuera de esa ventana el job no emite nada.
- **Alta tardía y reactivación:** el cargo del mes se emite en el momento, dentro de la misma operación que inscribe o reactiva al alumno, con la misma lógica de decisión.
- Se descarta el job diario: un error de lógica o un dato cambiado a mitad de mes se propagaría cualquier día.

**Cómo decide, alumno por alumno:** la emisión deja de estar repartida entre el job y `InvoiceGenerationService`. Un componente único (`MonthlyChargePlanner`, patrón *Policy/Specification*) recibe la inscripción y el mes y devuelve la lista de cargos que corresponden, cada uno con su motivo, o la razón por la que no corresponde ninguno. El job y la inscripción solo ejecutan ese plan. Antes de emitir cada factura responde, en este orden:
1. ¿La inscripción está activa (ENROLLED/PAUSED), no suspendida, no dada de baja, con plan mensual vigente?
2. ¿En qué año del ciclo y de la carrera está el alumno? ¿Qué plantilla y qué cohorte le corresponden?
3. ¿Cuántas matrículas por año cobra **la carrera** (1 o 2)? ¿En qué meses, según **el cohorte**?
4. ¿Ya tiene las matrículas de este año? ¿Falta crear la primera o la segunda? ¿La de ingreso cuenta como la de este año?
5. ¿Le toca la cuota de este mes según la plantilla? ¿Ya llegó al tope de cuotas?
6. ¿Solo debe finales?
7. ¿Ya existe cada cargo para este período? (idempotencia por tipo y período)

En un mismo mes puede emitir **dos facturas** (la cuota y la matrícula). El plan se loguea con sus motivos para poder auditar por qué se emitió o no cada cargo, y es la pieza que cubren los escenarios de [[Fase 18.12 - Simulación temporal del motor de cuotas]].

## Depende de

- [[Fase 18.10 - Emisión mensual de cuotas]] mergeada (PR #148, abierto al momento de escribir
  esto). Esta fase reutiliza `program_cohort.enrollment_fee_month`, `InvoiceGenerationService.generateEnrollmentFeeForProgram`
  y `MonthlyInstallmentIssuanceJob`, y **corrige un problema que 18.10 introduce** (ver
  "Impacto en 18.10").
- [[Fase 18.4 - Billing con Money]] y [[Fase 18.2 - Jerarquía de excepciones]] ya mergeadas
  (`Money`, `BadRequestException`/`ConflictException`).
- Las preguntas abiertas del final. Las marcadas **(bloquea)** hay que cerrarlas antes de
  implementar.

## Decisiones de Gabriel (3 de octubre de 2026)

- **Se configura por carrera.** Cada carrera define (a) si cobra una matrícula **anual** o una
  **por cuatrimestre**, y (b) si la matrícula impaga **bloquea** la inscripción a materias. Un
  instituto puede tener carreras con un esquema y carreras con el otro.
- **Condición para inscribirse:** la matrícula del cuatrimestre correspondiente **pagada
  completa**. Un comprobante en revisión no alcanza.
- **Excepción:** el director o el administrativo pueden habilitar puntualmente a un alumno sin
  la matrícula pagada (por ejemplo, plan de pago acordado), registrando **quién y por qué**.
- Ya decidido en 18.10: por defecto, una matrícula anual más cuotas mensuales. Esta fase no lo
  reemplaza.

## Estado actual verificado

Leído en `origin/develop` (`e1587ec`+) y en `origin/refactor/fase-18.10-monthly-installments`.

| Hecho | Dónde |
|---|---|
| Hoy **ya existe un bloqueo** por matrícula, pero es solo la **de ingreso**: `enroll` llama a `validateEnrollmentFeePaid`, que busca **una** factura `ENROLLMENT_FEE` por inscripción a carrera y exige `PAID` o `WAIVED`. Si la inscripción no tiene cohorte, no bloquea. | `SubjectSectionEnrollmentService.java` (método `validateEnrollmentFeePaid`, en 18.10 línea ~317) y `ProgramEnrollment.canEnrollInSubjects` (línea ~97) |
| El bloqueo usa `InvoiceRepository.findByProgramEnrollmentIdAndFeeType`, que devuelve `Optional<Invoice>`: **revienta con 2 matrículas** (ingreso más reinscripción) | `InvoiceRepository.java:31` (18.10) |
| La excepción actual `EnrollmentFeeNotPaidException` da el código `ENROLLMENT_FEE_NOT_PAID`. El front **no** lo mapea (no hay referencias en `frontend/src`) | `EnrollmentFeeNotPaidException.java`; `ErrorCodeResponse.java` |
| La ventana de inscripción vive en `Term`: `enrollmentStart`, `enrollmentEnd` y `enrollmentOverride` (`OPEN`/`CLOSED`), validada en `validateEnrollmentWindow`. El override es **global por período**, no por alumno | `Term.java:41-48`, `TermEnrollmentOverride.java`, `SubjectSectionEnrollmentService.validateEnrollmentWindow` |
| `Term` es **global** (no tiene programa): `year`, `type` (string libre: `"1C"`, `"2C"`, `"ANUAL"` en los tests), `startDate`, `endDate`. El programa se relaciona con un `Term` a través de las `SubjectSection` de sus materias | `Term.java`, `CycleTestFixtures.java:63`, `SubjectSectionControllerTest.java:139,170` |
| La inscripción a materias entra por **tres puertas** que terminan en el mismo `enroll`: alumno (`POST /me/section-enrollments`), preceptor y administrativo (`POST /program-enrollments/{id}/section-enrollments`). `changeSection` es dentro del mismo `Term`, así que no necesita el chequeo | `MeEnrollmentController.java:110`, `SubjectSectionEnrollmentController.java:28`, `changeSection` |
| La matrícula de ingreso la emite `ProgramEnrollmentBillingScheduler.generateEnrollmentFee` con período = mes de `cursadaStart`, vencimiento = `cursadaStart`, y **50 % de descuento** si la cohorte es `SECOND` ("Matrícula proporcional") | `ProgramEnrollmentBillingScheduler.java:39-57` |
| 18.10 emite la matrícula de reinscripción solo si `programCohort.isEnrollmentFeeMonth(mes)` y si no hay ninguna `ENROLLMENT_FEE` en el **año calendario** (`countBy...PeriodBetween`). Necesita un `PaymentPlanSelection` activo y si no, lanza `NoActivePaymentPlanException` | `InvoiceGenerationService.generateEnrollmentFeeForProgram`, `MonthlyInstallmentRowProcessor.java:36-50` (18.10) |
| El pago `UPFRONT` emite todas las `RECURRING_FEE` de una vez (`generateByFrequency`); nunca emite matrícula. La de ingreso ya salió al inscribirse | `InvoiceGenerationService.generateByFrequency` |
| Idempotencia ya resuelta: índice único parcial `uk_invoice_billable_period` sobre `(inscripción, fee_type, period)` para `RECURRING_FEE`, `ENROLLMENT_FEE`, `SUBSCRIPTION_FEE`; `InvoiceFactory.createForProgram` es `REQUIRES_NEW` y `saveIdempotently` | `V45__rename_tuition_to_recurring_fee.sql:13-16`, `InvoiceFactory.java` |
| **Verificado en 18.10:** en la rama no existe `second_enrollment_fee_month` (grep en `backend` y `frontend` sin resultados), y `V82` agrega solo `enrollment_fee_month`. La "segunda matrícula opcional" está en la nota de 18.10 pero **no en el código del PR #148** | `V82__cohort_enrollment_fee_month.sql` |
| Cursos libres: `ENROLLMENT_FEE` solo se emite en flujos de carrera (`ProgramEnrollmentBillingScheduler`, `InvoiceGenerationService.generateEnrollmentFeeForProgram`, `RequestProgramEnrollmentApplicationService`). `generateNextInstallmentForCourse` emite solo `RECURRING_FEE`. **No aplica a cursos** | grep de `ENROLLMENT_FEE` en `backend/src/main` |

## Impacto en 18.10 (cambios explícitos propuestos)

1. **Bug a corregir (en 18.10 o en el primer commit de esta fase).** Con 18.10, una inscripción
   a carrera tiene **dos** `ENROLLMENT_FEE` a partir del segundo año (ingreso en marzo del año
   Y más reinscripción en febrero de Y+1). `findByProgramEnrollmentIdAndFeeType` devuelve
   `Optional` y lanza `IncorrectResultSizeDataAccessException` en `enroll`: la inscripción a
   materias da 500 para todo alumno reinscripto. Además, aunque no reventara, el bloqueo actual
   mira una sola factura y **nunca vería** la reinscripción impaga. Propuesta: borrar
   `findByProgramEnrollmentIdAndFeeType` y `validateEnrollmentFeePaid`, y reemplazarlos por
   `EnrollmentFeeRequirementService` (abajo).
2. **El mes fijo no alcanza para bloquear.** Con `enrollment_fee_month = 2` (febrero), la
   ventana de inscripción del 1.º cuatrimestre suele abrir en diciembre o enero, **antes** de
   que el job emita la matrícula. Si el bloqueo exige "factura pagada" y la factura todavía no
   existe, el alumno quedaría bloqueado sin nada para pagar. Dos cambios, ambos aditivos:
   - **Emisión diferida a demanda:** el chequeo de inscripción, si falta la factura, la
     emite en ese momento (idempotente por el índice único y `REQUIRES_NEW`, así no se
     deshace si el `enroll` falla).
   - **Emisión proactiva anticipada** (job nuevo, abajo) N días antes de que abra la ventana.
   El `enrollment_fee_month` de 18.10 se mantiene como **período contable** de la matrícula
   anual de reinscripción (el `period` de la factura) y como disparador de respaldo.
3. **Deduplicación por año ya compatible.** El corte de 18.10 (`issuedThisYear > 0`) deja
   pasar sin cambios a la matrícula anual emitida de forma anticipada, siempre que use
   `period = YearMonth.of(term.year, enrollmentFeeMonth)`.
4. **Programas por cuatrimestre.** `enrollment_fee_month` y la segunda matrícula de 18.10 **se
   ignoran** para los programas con esquema `PER_TERM`: `MonthlyInstallmentRowProcessor` no
   emite `ENROLLMENT_FEE` para ellos (lo emite el job nuevo por cuatrimestre). El diálogo de
   cohorte oculta esos campos según el esquema del programa.
5. **Segunda matrícula opcional (`second_enrollment_fee_month`).** Es el mismo concepto que
   `PER_TERM`, pero atado a un mes fijo y a la cohorte. Propuesta: **no implementarla** (queda
   superada por esta fase) y sacarla de la nota de 18.10. Pregunta abierta 1.
6. **`UPFRONT` y matrícula de reinscripción.** `generateEnrollmentFeeForProgram` exige un
   `PaymentPlanSelection` activo en el mes. Un alumno `UPFRONT` cuyo plan venció antes de
   febrero tira `NoActivePaymentPlanException` y queda sin matrícula. **A verificar en
   implementación** con `findActiveForProgramEnrollment` (`PaymentPlanSelectionRepository.java:41`).
   Para el bloqueo, la matrícula tiene que emitirse **sin importar la cadencia**.

## Modelo de configuración (por carrera)

En `Program` (no en la plantilla ni en la cohorte: la decisión de Gabriel es por carrera).

| Campo | Tipo | Default | Efecto |
|---|---|---|---|
| `enrollmentFeeScheme` | enum `EnrollmentFeeScheme { ANNUAL, PER_TERM }` | `ANNUAL` | `ANNUAL`: una matrícula por año, como hoy. `PER_TERM`: una matrícula por cuatrimestre |
| `enrollmentFeeBlocksEnrollment` | boolean | `true` | Si es `true`, la matrícula impaga bloquea `enroll`. Si es `false`, se cobra pero no bloquea |

Los defaults **no cambian el comportamiento actual**: hoy el bloqueo existe (para la matrícula de ingreso)
y el esquema es una matrícula por año. La única diferencia observable, que es el objetivo de
la fase: en `ANNUAL` el bloqueo ahora también exige la matrícula de reinscripción del año.
Las inscripciones sin cohorte siguen sin bloqueo (como `canEnrollInSubjects` hoy).

El monto de cada matrícula sale de `PriceRevision` para `FeeType.ENROLLMENT_FEE` de la carrera
(`Program.enrollmentFeeAmount`), igual que hoy. **En `PER_TERM` ese monto es el de cada
cuatrimestre**: no se divide solo (pregunta abierta 4). El monto de la matrícula sigue fuera
de esta fase, como en 18.10.

## Vínculo matrícula ↔ cuatrimestre

`Invoice` no sabe de `Term`. Se agrega:

- `invoice.term_id` (FK a `term`, nullable): el cuatrimestre que habilita esa matrícula. Es
  nulo para todo lo que no sea una matrícula de `PER_TERM`.
- Índice único parcial `(program_enrollment_id, term_id)` donde `fee_type = 'ENROLLMENT_FEE'`
  y `term_id is not null`.

Regla de cobertura, en una clase de dominio pura (sin Spring) `EnrollmentFeeCoverage`:

| Esquema | Una factura `ENROLLMENT_FEE` cubre al `Term` T si |
|---|---|
| `ANNUAL` | `invoice.period.year == T.year` |
| `PER_TERM` | `invoice.term_id == T.id` |
| `PER_TERM`, matrícula de ingreso (emitida sin `term_id`) | `term_id` es nulo y T es el **primer** `Term` del programa que empieza en o después de `cohort.cursadaStart`. Al cubrirlo, el chequeo la **vincula** (`term_id = T.id`) para que no se cobre dos veces |

Esto aplica a cualquier `Term` con ventana de inscripción, sin mirar su `type`
(`"1C"`, `"2C"`, `"ANUAL"`): cada `Term` del programa exige su matrícula. Pregunta abierta 2.

Un `Term` es "del programa" si tiene al menos una `SubjectSection` de una materia del plan del
programa (`ProgramSubject`).

Matrícula de ingreso en `PER_TERM`: `generateEnrollmentFee` no aplica el descuento del 50 %
de la cohorte `SECOND` (la matrícula de un cuatrimestre se cobra entera), y completa
`term_id` si ya existe el `Term` de inicio. Si todavía no existe, queda nulo y lo vincula el
chequeo.

## Flujo funcional

### Emisión de las matrículas

- **Anticipada.** Un job diario emite la matrícula de cada `Term` **N días antes de que abra su
  ventana de inscripción** (`term.enrollmentStart`; default 15 días, configurable). A quién:
  inscripciones a carrera `ENROLLED` o `PAUSED`, con cohorte, de programas con
  `enrollmentFeeBlocksEnrollment = true` o con `PER_TERM`, sin importar la cadencia de pago
  (incluye `UPFRONT`).
- **A demanda.** Si el alumno llega a inscribirse y la factura todavía no existe, el chequeo
  la emite en el acto.
- **Vencimiento (por defecto):** el último día de la ventana de inscripción del cuatrimestre
  (`enrollmentEnd`); si no tiene ventana, `startDate` del `Term`. Pregunta abierta 5.
- **No se emite** si la inscripción está suspendida o dada de baja por falta de pago, o si el
  plan está cumplido (mismo corte que `isBillableProgramEnrollment` de 18.10).
- **No se emite nada retroactivo** al desplegar: solo para `Term` cuya fecha de emisión es
  futura o cuya ventana está abierta (pregunta abierta 6).

### Bloqueo en la inscripción

Se aplica en `SubjectSectionEnrollmentService.enroll`, **después** de validar la ventana (hay
un `Term` concreto) y **antes** de correlativas. Reemplaza a `validateEnrollmentFeePaid`.
Cubre las tres puertas (alumno, preceptor, administrativo) y la reactivación de una inscripción
dada de baja, porque todas pasan por `enroll`.

Pseudocódigo del `EnrollmentFeeRequirementService.check(programEnrollment, term)`:

1. Si la inscripción no tiene cohorte, o el programa tiene `enrollmentFeeBlocksEnrollment = false`: no bloquea.
2. Si existe una habilitación vigente (`EnrollmentFeeExemption`) para ese `(programEnrollment, term)`: no bloquea.
3. Busca la factura que cubre al `Term` (regla de cobertura). Si no existe, la emite (a demanda).
4. Si la factura está `PAID` o `WAIVED`: no bloquea. Cualquier otro estado, incluido un comprobante en revisión
   (`PENDING_REVIEW` de `payment_receipt`) o un pago parcial: lanza `EnrollmentFeeNotPaidForTermException`.

`WAIVED` (condonada) cuenta como cumplida: es el criterio actual de `canEnrollInSubjects`. Pregunta abierta 3.

Criterios de aceptación:

- Dado un programa `PER_TERM` con bloqueo, y un alumno con la matrícula del 2.º cuatrimestre
  en `PENDING`, cuando se inscribe a una comisión del 2.º cuatrimestre, entonces recibe 400
  `{ "code": "ENROLLMENT_FEE_NOT_PAID_FOR_TERM" }` y no se crea la inscripción.
- Dado el mismo alumno con la matrícula del **1.er** cuatrimestre pagada, cuando se inscribe a
  una comisión del 1.er cuatrimestre, entonces se inscribe (la matrícula del 2.º no lo bloquea).
- Dado un alumno cuyo único pago de la matrícula es un comprobante en revisión, cuando se
  inscribe, entonces recibe 400 con el mismo código.
- Dado un alumno con la matrícula con pago parcial, cuando se inscribe, entonces recibe 400.
- Dado un programa `ANNUAL` con bloqueo y la matrícula del año en curso paga, cuando se inscribe
  a las comisiones de los dos cuatrimestres, entonces se inscribe en ambas.
- Dado un programa `ANNUAL` y un alumno reinscripto cuya matrícula de este año todavía no se emitió,
  cuando abre la ventana y se inscribe, entonces el sistema emite la matrícula, y recibe 400 con el
  código (en vez de 500).
- Dado un programa con `enrollmentFeeBlocksEnrollment = false`, cuando el alumno tiene la
  matrícula impaga, entonces se inscribe igual y la factura sigue pendiente.
- Dado un alumno con una habilitación vigente para el cuatrimestre, cuando se inscribe con la
  matrícula impaga, entonces se inscribe y la factura sigue pendiente.
- Dado un alumno habilitado para el 1.er cuatrimestre, cuando se inscribe al 2.º con su matrícula
  impaga, entonces recibe 400 (la habilitación es por cuatrimestre).
- Dado un alumno `UPFRONT`, cuando llega la ventana del cuatrimestre, entonces también recibe la matrícula.
- Dado un curso libre, cuando el alumno se inscribe, entonces no se evalúa ninguna matrícula.

### Habilitación excepcional

- Director o administrativo habilitan a un alumno para **un cuatrimestre** sin la matrícula
  pagada. Obligatorio indicar el motivo (texto, mínimo 10 caracteres, máximo 1000).
- Queda registrado: quién la otorgó, cuándo y por qué. Se puede **revocar** (con quién y cuándo).
- La habilitación **no toca la factura**: sigue `PENDING` y entra en la mora y el billing
  standing como cualquier otra. Solo salta el bloqueo de `enroll`.
- Si el alumno paga la factura después, la habilitación queda como antecedente (no se borra).
- Criterios de aceptación:
  - Dado un director, cuando habilita a un alumno con motivo, entonces se crea la habilitación con su
    id, fecha y motivo, y el alumno puede inscribirse a ese cuatrimestre.
  - Dado un administrativo, idem.
  - Dado un preceptor o un alumno, cuando intenta habilitar, entonces recibe 403.
  - Dado un motivo vacío o de menos de 10 caracteres, entonces 400 de validación.
  - Dado un alumno ya habilitado para ese cuatrimestre, cuando se lo habilita de nuevo, entonces 409.
  - Dado una habilitación revocada, cuando el alumno se inscribe con la matrícula impaga,
    entonces recibe 400 con el código.
  - Dado un programa sin bloqueo, cuando se intenta habilitar, entonces 409 (no hay nada que habilitar).

## Patrón de diseño usado

- **Specification / regla de dominio pura** para la cobertura: `EnrollmentFeeCoverage` decide
  "esta factura cubre este `Term`" sin Spring ni repositorios, con tests unitarios puros.
  Alternativa descartada: `if` por esquema dentro del servicio, que haría crecer
  `SubjectSectionEnrollmentService`, que ya es grande.
- **Domain Service** (`EnrollmentFeeRequirementService`, en `enrollment`) que orquesta:
  esquema, habilitación, factura, emisión a demanda. `SubjectSectionEnrollmentService` solo lo
  invoca (una línea), sin lógica nueva adentro.
- **Template Method por fila**, reutilizado de `MonthlyInstallmentRowProcessor` (18.10) y de
  `EnrollmentBillingComplianceRowProcessor` (18.8) para el job nuevo: una fila por inscripción,
  `REQUIRES_NEW`, una que falla no frena a las demás.
- **Use Case por operación** (convención del repo, `docs/context/backend.md`) para la
  habilitación: `GrantEnrollmentFeeExemptionUseCase`, `RevokeEnrollmentFeeExemptionUseCase`,
  `ListEnrollmentFeeExemptionsUseCase`, `GetEnrollmentFeeStatusUseCase`.
- **El patrón de `TermEnrollmentOverride` no sirve para la excepción:** es global por `Term`
  (abre o cierra a todos) y no guarda quién ni por qué. Tampoco `DirectorApprovalRequest`: exige
  materia, flujo solicitar-aprobar y rol director. Por eso la habilitación es una entidad nueva,
  chica y de un paso.

## Diseño técnico

### Backend

Paquetes (package-by-feature, identificadores en inglés, sin comentarios):

- `academicstructure`: `EnrollmentFeeScheme` (enum), campos nuevos en `Program` (con `@Builder.Default`),
  validación en el `UseCase` de actualizar programa y en el DTO de alta y edición.
- `billing`:
  - `Invoice.term` (`@ManyToOne` lazy, `term_id`).
  - `EnrollmentFeeCoverage` (dominio puro).
  - `TermEnrollmentFeeIssuanceJob` (`billing`): `@Scheduled(cron = "0 0 3 * * *", zone = "America/Argentina/Buenos_Aires")`
    más `@SchedulerLock(name = "TermEnrollmentFeeIssuanceJob", lockAtMostFor = "PT30M")` (`SchedulerLockCoverageTest` de 18.8 lo
    exige). Logs como 18.8: candidatas, emitidas, omitidas, fallidas, duración.
  - `TermEnrollmentFeeRowProcessor` (`REQUIRES_NEW`), que llama a `InvoiceGenerationService.generateTermEnrollmentFee(enrollment, term)`.
  - Cambios en `InvoiceGenerationService`: método nuevo `generateTermEnrollmentFee`, que respeta
    `isBillableProgramEnrollment`. Resuelve el `PaymentPlanSelection` activo **si existe**; si
    no hay (por ejemplo `UPFRONT` vencido), emite con `selection = null` (`InvoiceFactory.createForProgram` ya acepta `selection` nulo).
  - Ajuste en `MonthlyInstallmentRowProcessor.issueForProgramEnrollment`: si el programa es
    `PER_TERM`, no emite `ENROLLMENT_FEE` (cae a `RECURRING_FEE`).
  - Ajuste en `ProgramEnrollmentBillingScheduler.generateEnrollmentFee`: en `PER_TERM`, sin
    descuento de cohorte `SECOND` y con `term_id`.
- `enrollment`:
  - `EnrollmentFeeRequirementService` y `EnrollmentFeeNotPaidForTermException extends BadRequestException`
    (código derivado: `ENROLLMENT_FEE_NOT_PAID_FOR_TERM`). Se eliminan `EnrollmentFeeNotPaidException` y `ProgramEnrollment.canEnrollInSubjects`.
  - Entidad `EnrollmentFeeExemption` (tabla `enrollment_fee_exemption`):
    `id`, `version`, `programEnrollment`, `term`, `reason` (1000, no nulo), `grantedBy` (`Person`), `grantedAt`,
    `revokedBy`, `revokedAt`, `revocationNotes`. Método de dominio `isActive()` y `revoke(Person, LocalDateTime)`.
  - `EnrollmentFeeExemptionRepository` con `findActive(programEnrollmentId, termId)`.
  - Excepciones: `EnrollmentFeeExemptionNotNeededException` (409), `EnrollmentFeeExemptionAlreadyExistsException` (409),
    `EnrollmentFeeExemptionNotFoundException` (404), todas sobre las bases de 18.2.

Endpoints:

| Método y ruta | Rol | Qué hace |
|---|---|---|
| `POST /program-enrollments/{id}/enrollment-fee-exemptions` `{ termId, reason }` | `DIRECTOR` o `ADMINISTRATIVO` | Crea la habilitación. 201 |
| `POST /enrollment-fee-exemptions/{id}/revoke` `{ notes }` | `DIRECTOR` o `ADMINISTRATIVO` | Revoca. 204 |
| `GET /program-enrollments/{id}/enrollment-fee-exemptions` | `DIRECTOR`, `ADMINISTRATIVO` o `PRECEPTOR` | Lista, con quién, cuándo y por qué |
| `GET /program-enrollments/{id}/enrollment-fee-status` | `PRECEPTOR`, `ADMINISTRATIVO` o `DIRECTOR` | Estado por `Term` con inscripción abierta o próxima |
| `GET /me/program-enrollments/{id}/enrollment-fee-status` | alumno dueño (`requireOwner`, como `MeEnrollmentController`) | Lo mismo para el alumno |

Respuesta de `enrollment-fee-status`, un elemento por `Term` del programa con ventana abierta o
que abre pronto: `{ termId, termLabel, required, status, invoiceId, exempted }`, con `status` en
`NOT_REQUIRED`, `NOT_ISSUED`, `PENDING`, `IN_REVIEW`, `PARTIAL`, `PAID`, `WAIVED`. Es de **solo
lectura**: no emite la factura (la emisión a demanda ocurre solo en `enroll`).

**Auditoría:** `grantedBy`, `grantedAt`, `reason`, `revokedBy`, `revokedAt` en la propia fila
(la fila se conserva, nunca se borra) más log `info` con ids al otorgar y al revocar. No se
agrega un sistema de auditoría genérico. Pregunta abierta 7 (notificar al alumno).

**Error en la inscripción:** el cuerpo es el `{ code }` de siempre. El `invoiceId` para el
link de pago **no viaja en el error**: el front lo toma del endpoint `enrollment-fee-status`.
Así no se cambia el contrato de `ErrorCodeResponse` (18.2 dice que los códigos no cambian).

### Frontend

Mockup pendiente: según el protocolo del repo, antes de implementar se arma el mockup
(`vidrio-liquido-mockup`) y lo revisa `ux-advisor`. Lo de abajo es el contenido **mínimo** que
tiene que cubrir.

- **Alumno, `InscripcionMaterias.jsx`:** al elegir la comisión, se consulta
  `GET /me/program-enrollments/{id}/enrollment-fee-status` (hook nuevo en `useAlumno.js`).
  Si el `Term` de la comisión está sin pagar, la tarjeta de confirmación se reemplaza por un aviso:
  - sin pagar: "Para anotarte a materias del 2.º cuatrimestre 2027 tenés que pagar la matrícula. Pagala y volvé a esta pantalla." con botón **Pagar matrícula**, que va a `/alumno/pagos/{invoiceId}/seleccion` (ruta existente);
  - comprobante en revisión: "Tu comprobante está en revisión. Cuando se acredite el pago vas a poder anotarte."
    (sin botón de pago; link a ver el pago);
  - pago parcial: "Te falta pagar $ X de la matrícula" más el botón;
  - habilitado por la institución: aviso informativo "La institución te habilitó para anotarte sin la matrícula pagada" y el flujo sigue normal.
  - Red de seguridad: si igual llega 400 con `ENROLLMENT_FEE_NOT_PAID_FOR_TERM` (otra pestaña, carrera de pago), el
    `catch` de `confirmar` muestra el mismo aviso y recarga el estado. Hoy `confirmar` no captura errores (`InscripcionMaterias.jsx`): se agrega.
  - Los textos de `Term` en castellano: 1.er cuatrimestre, 2.º cuatrimestre, anual, a partir de `type`.
- **Gestión (director y administrativo):** en la pantalla del legajo / inscripción a carrera del
  alumno, una sección **Matrícula por cuatrimestre**: tabla de `Term` con estado, monto, vencimiento y la
  acción **Habilitar sin matrícula**. El diálogo pide el motivo (obligatorio) y muestra que la
  deuda se mantiene. Debajo, el historial de habilitaciones (quién, cuándo, motivo, revocada o no) con **Revocar**.
  Dónde queda exactamente la sección se define al armar el mockup (hay que ubicar la pantalla
  de legajo del alumno en el front).
- **Preceptor:** cuando inscribe a un alumno (`POST /program-enrollments/{id}/section-enrollments`) y recibe el
  código, mensaje en castellano "El alumno no tiene pagada la matrícula del cuatrimestre. Pedí a administración que la
  gestione o que lo habilite." Mapa de códigos en el front, como `MENSAJES_ERROR_INSCRIPCION`.
- **Configuración de la carrera:** en el formulario de carrera (gestión académica), dos controles:
  "Matrícula" (anual o por cuatrimestre) y "Bloquear inscripción a materias si la matrícula está impaga" (sí, por defecto).
  En `NuevaCohortDialog.jsx` se ocultan los campos de mes de matrícula cuando la carrera es por cuatrimestre.
- Todo texto visible en castellano. Los enums (`PER_TERM`, `ANNUAL`, estados) se traducen en el front.

## Migración

Número: **V86** (`develop` termina en V81, 18.10 usa V82). Se toma al abrir el PR y se
revalida contra `develop`, `master` y PRs abiertos.

```sql
alter table program add column enrollment_fee_scheme varchar(20) not null default 'ANNUAL';
alter table program add column enrollment_fee_blocks_enrollment boolean not null default true;
alter table program add constraint ck_program_enrollment_fee_scheme
    check (enrollment_fee_scheme in ('ANNUAL', 'PER_TERM'));

alter table invoice add column term_id bigint references term (id);
create unique index uk_invoice_enrollment_fee_term on invoice (program_enrollment_id, term_id)
    where fee_type = 'ENROLLMENT_FEE' and term_id is not null;

create table enrollment_fee_exemption (
    id bigint generated by default as identity primary key,
    version bigint not null default 0,
    program_enrollment_id bigint not null references program_enrollment (id),
    term_id bigint not null references term (id),
    reason varchar(1000) not null,
    granted_by_id bigint not null references person (id),
    granted_at timestamp(6) not null,
    revoked_by_id bigint references person (id),
    revoked_at timestamp(6),
    revocation_notes varchar(500)
);
create unique index uk_enrollment_fee_exemption_active
    on enrollment_fee_exemption (program_enrollment_id, term_id) where revoked_at is null;
create index ix_enrollment_fee_exemption_enrollment on enrollment_fee_exemption (program_enrollment_id);
```

Los nombres exactos de las tablas (`program_enrollment`, `person`, `term`) y el tipo de
timestamp se validan contra el esquema vigente al implementar. Backfill: ninguno. Los
defaults dejan todos los programas existentes en `ANNUAL` con bloqueo, que es el
comportamiento actual. Sin datos que migrar en `Invoice` (`term_id` nulo para todas las existentes).

## Tests

Unitarios puros (sin Spring):
- `EnrollmentFeeCoverage`: `ANNUAL` por año; `PER_TERM` por `term_id`; ingreso sin `term_id` cubre solo el primer `Term` desde `cursadaStart`; no cubre el segundo.
- `EnrollmentFeeExemption`: otorgar, revocar, no revocar dos veces, `isActive`.

Integración (Testcontainers, `docs/context/testing.md`):
- Los criterios de aceptación de arriba, uno por caso, para las tres puertas de entrada (alumno, preceptor y administrativo) y para la reactivación de una inscripción dada de baja.
- **Regresión del bug de 18.10:** alumno con dos `ENROLLMENT_FEE` (ingreso paga y reinscripción impaga) se inscribe: da 400 con el código, no 500.
- Estados de la factura: `PENDING`, `OVERDUE`, comprobante en revisión, pago parcial, `PAID`, `WAIVED`.
- `TermEnrollmentFeeIssuanceJob`: emite N días antes de la ventana; no duplica al correr dos veces; no emite a suspendidos, dados de baja ni con plan cumplido; incluye `UPFRONT`; emite con `selection` nulo; una fila que falla no frena a las demás; programas `ANNUAL` y `PER_TERM`.
- `MonthlyInstallmentIssuanceJob` (18.10): en un programa `PER_TERM` no emite `ENROLLMENT_FEE` en el mes de la cohorte; en `ANNUAL` no duplica una matrícula ya emitida de forma anticipada.
- Habilitaciones: 201 por director y por administrativo; 403 preceptor y alumno; validación del motivo; 409 por duplicada y por programa sin bloqueo; revocar; listado.
- `enrollment-fee-status` del alumno: 403 para una inscripción ajena (`requireOwner`).
- Cursos: la inscripción a un curso nunca evalúa matrícula.
- `SchedulerLockCoverageTest` (de 18.8) cubre el job nuevo; las reglas de `ArchUnit` (18.9), si ya están mergeadas, también.
- Front (Vitest): `InscripcionMaterias` para cada estado del aviso (sin pagar, en revisión, parcial, habilitado, 400 con el código); diálogo de habilitación con el motivo obligatorio; formulario de carrera.

## Verificación

- `./mvnw clean verify` en verde y lint y tests del front.
- En la base demo, crear una carrera `PER_TERM` con bloqueo, y un alumno con la matrícula del
  2.º cuatrimestre impaga: confirmar que la inscripción devuelve el código y que el aviso del
  front lleva al pago. Pagar completo (acreditar el comprobante) y confirmar que se inscribe.
- Habilitar a otro alumno desde la pantalla de gestión y confirmar quién, cuándo y por qué en el listado.
- Reporte de QA endpoint por endpoint antes de mergear (regla del repo).

## Respuestas de Gabriel a las preguntas abiertas (3 de octubre de 2026, noche)

- **P1 (segunda matrícula de 18.10):** descartada; la reemplaza la configuración de 2 matrículas por año lectivo.
- **P2 (materia anual):** exige la matrícula del 1.er cuatrimestre.
- **P3 (condonada):** una matrícula `WAIVED` cuenta como pagada.
- **P4 (monto):** precio vigente de `ENROLLMENT_FEE` del año lectivo al emitir; el descuento del ingresante de agosto es opcional y configurable.
- **P5 (vencimiento):** al cierre de la ventana de inscripción del cuatrimestre.
- **P6 (anticipación y retroactividad):** se emite **15 días antes** de que abra la inscripción. Al activar la función, a quien tenga la inscripción ya abierta y no tenga matrícula se le emite en el momento. **En cuanto la paga, puede inscribirse en la inscripción que está abierta** (sin esperar al próximo período).
- **P7 (notificación):** se avisa al alumno al otorgar o revocar una habilitación (patrón Outbox).
- **P8 (habilitación en ANNUAL):** cubre todo el año lectivo.
- **P9 (vencimiento de la habilitación):** dura hasta que se revoque.
- **P10 (otros trámites):** la matrícula impaga bloquea la inscripción a **materias, mesas de examen y la emisión de certificados**.
- **P11 (`changeSection`):** sin cambios (es dentro del mismo `Term`).
- **Alumno sin cohorte:** también usa el año lectivo vigente de su carrera (planificador y requisito de matrícula).
- **Solo debe finales:** no se le exige matrícula para rendir; paga solo el derecho de examen. Configurable por año lectivo, default no exigir.
- **Cuota de la fase:** Gabriel autorizó hasta 650k tokens.

## Preguntas abiertas para Gabriel (respondidas arriba)

1. **(bloquea) Segunda matrícula de 18.10.** `second_enrollment_fee_month` no está en el código
   del PR #148. ¿Se descarta y queda reemplazada por `PER_TERM`? ¿O hay un caso que `PER_TERM`
   no cubra (dos matrículas anuales en meses fijos, sin bloquear)?
2. **(bloquea) Qué es "el cuatrimestre correspondiente".** Hoy `Term.type` es texto libre (`1C`, `2C`,
   `ANUAL`). ¿Las materias anuales (`Term` tipo `ANUAL`) exigen la matrícula del 1.er cuatrimestre del año,
   una matrícula propia, o ninguna? La propuesta es "cada `Term` con ventana exige la suya". ¿Hay que
   restringir los `Term` a un tipo cerrado?
3. **Condonada.** Una factura `WAIVED` (condonada por la institución) hoy cuenta como cumplida. ¿Se mantiene?
4. **(bloquea) Monto en `PER_TERM`.** ¿Se carga el monto de cada matrícula cuatrimestral directamente en
   el precio de la carrera, o querés que sea una fracción de la anual? En esta fase no se divide solo.
   Además, ¿la matrícula del ingresante de agosto sigue prorrateada al 50 % en `PER_TERM`? (La propuesta: no.)
5. **Vencimiento.** La propuesta es el fin de la ventana de inscripción del cuatrimestre. ¿Preferís una
   fecha fija, o N días desde la emisión? Hay que tener en cuenta que una factura vencida e impaga
   puede llevar la inscripción a mora y suspensión por el billing standing existente.
6. **Anticipación y retroactividad.** ¿Cuántos días antes de la ventana se emite la matrícula
   (propuesta: 15)? ¿Se emite a los alumnos que hoy tienen una ventana ya abierta cuando se despliega esto, o solo hacia adelante?
7. **Notificación.** Al otorgar o revocar una habilitación, ¿se avisa al alumno (usa el patrón Outbox de
   notificaciones) o solo se registra?
8. **Habilitación por cuatrimestre.** En `ANNUAL`, ¿una habilitación debería cubrir todo el año
   (una sola) en vez de un cuatrimestre?
9. **Vencimiento de la habilitación.** ¿Debe vencer sola (por ejemplo al cierre de la ventana) o dura hasta
   revocarse? La propuesta: dura hasta revocarse, porque ya está acotada al cuatrimestre.
10. **Otros trámites.** ¿La matrícula impaga también debe bloquear la inscripción a mesas de examen,
    rendir finales o pedir certificados? Esta fase solo bloquea la inscripción a materias, como pediste.
11. **Alcance del bloqueo.** ¿Bloquea también `changeSection` a otro `Term`? Hoy `changeSection` es solo
    dentro del mismo `Term` y no lo necesita.
