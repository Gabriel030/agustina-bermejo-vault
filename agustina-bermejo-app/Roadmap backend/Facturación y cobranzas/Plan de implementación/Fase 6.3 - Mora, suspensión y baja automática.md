---
proyecto: agustina-bermejo-app
tipo: spec por feature
fase: 6.3
estado: implementado (verificado contra código 2026-09-04)
---

# Fase 6.3 — Mora, suspensión y baja automática

[[Plan de implementación - Facturación y cobranzas|↑ Volver al plan]]

> **Reconciliación 2026-09-04**: implementado sobre `feature/facturacion-cobranzas-fase-6-3`
> (apilada sobre Fase 6.2). Desvíos reales contra este documento:
> - Migración real `V47` (no `V23` — numeración corrida por el resto del roadmap).
> - `Subscription` no existe todavía (nace en Fase 6.10): `EnrollmentBillingComplianceSweepService`
>   solo recorre `CourseEnrollment`/`ProgramEnrollment`, la columna `billing_standing` de
>   `subscription` queda para cuando esa tabla nazca.
> - **`SUSPENDED` es "pegajoso"**: la spec original recalculaba el standing desde cero en cada
>   corrida a partir de días/cantidad de cuotas `OVERDUE`, lo cual — tomado literal — permitía que
>   un pago parcial (que baja la cantidad por debajo del umbral) destrabara la suspensión sin
>   llegar a cero deuda, contradiciendo la propia regla de negocio de más arriba ("hace falta
>   llegar a cero"). Se implementó con stickiness explícita: una vez `SUSPENDED`, se mantiene
>   mientras exista alguna `Invoice` `OVERDUE`, sin importar si días/cantidad vuelven a bajar del
>   umbral (test 134).
> - `InvoiceGenerationService` agrega también un chequeo de status **académico** (no exclusivamente
>   `billingStanding`) — una baja manual (`darDeBaja`, no por mora) corta la generación de
>   inmediato sin depender de que ningún scheduler externo filtre el universo (ese scheduler todavía
>   no existe como componente invocable).
> - `SuspensionLiftedEvent` se implementó como `DomainNotificationEvent` real (notifica al alumno
>   que se levantó la suspensión) en vez de "evento sin listener" — el pipeline de notificaciones
>   del proyecto ya existe y consumir genéricamente cualquier `DomainNotificationEvent` es gratis,
>   dejarlo sin listener hubiera sido código muerto.
> - `BatchExecutionLog` se implementó en su versión mínima necesaria para esta fase (job, corrida,
>   contadores, duración, status, errores como JSON) — el diseño completo de observabilidad
>   (reintentos, alertas) queda para [[Fase 6.11 - Productos, cobro manual y observabilidad]].
> - `GET /students/{id}/billing-overview` y `GET /me/billing-standing` se implementaron en su
>   versión mínima (billingStanding + invoices por enrollment) — el detalle de "vista 360°" queda
>   para Fase 6.11.
>
> **Auditoría 2026-09-04 (segunda pasada, agente dedicado) — hallazgos corregidos**:
> - **Bug real en la stickiness de `SUSPENDED`**: la condición de "cero deuda" para volver a
>   `UP_TO_DATE` filtraba `Invoice` `PENDING` **o** `OVERDUE`, no solo `OVERDUE` como dice el punto
>   de arriba — un enrollment `SUSPENDED` que saldaba toda su mora pero tenía una `Invoice`
>   `PENDING` futura ya generada (plan UPFRONT, o matrícula+primera cuota nacidas juntas) nunca veía
>   "cero" y quedaba suspendido para siempre. Corregido: la condición mira exclusivamente
>   `countByStatus(OVERDUE) == 0`. Test de regresión agregado
>   (`saldarTodaLaMoraLevantaLaSuspensionAunqueHayaUnaCuotaFuturaPendienteTodaviaNoVencida`).
> - **`EnrollmentBillingComplianceSweepService` pasó a keyset pagination**: la justificación
>   original de "OFFSET es seguro acá porque no muta el campo del WHERE" era falsa — al llegar a
>   `WITHDRAWN_FOR_NONPAYMENT`, el row processor llama a `darDeBaja`, que sí cambia el status
>   académico (justo el campo que filtra la paginación), pudiendo saltear una fila de la página
>   siguiente en la misma corrida. Mismo patrón de fix que ya tenía `InvoiceOverdueSweepService`.
> - `CollectionsPolicyRepository`: el desempate de "política vigente" pasó de `id DESC` a
>   `createdAt DESC, id DESC` — `id` solo aproxima el orden de creación real, `createdAt` es el
>   campo que la propia entidad declara para esto.

Depende de [[Fase 6.1 - Núcleo de facturación]] y [[Fase 6.2 - Pagos y
allocations]] (`CollectionsPolicy` ya existe y tiene datos). Agrega el estado
financiero persistido de cada enrollment (`EnrollmentBillingStanding`) y los
dos jobs diarios que lo mantienen: uno aplica el recargo por mora sobre
cuotas vencidas, el otro decide suspensión/baja según la antigüedad de la
deuda y dispara la baja académica real reutilizando los services ya
existentes (`ProgramEnrollmentService.darDeBaja`/`CourseEnrollmentService.darDeBaja`).

**Depende hacia adelante**: `InvoiceGenerationService.generarProximaCuota`
(Fase 6.1) queda completo recién acá — se le agrega el chequeo "no generar si
`SUSPENDED`/`WITHDRAWN_FOR_NONPAYMENT`", que hasta esta fase no existía
porque `billingStanding` no existía todavía.

## Flujo de usuario (spec funcional)

**Flujo 8 — Mora, recargo, suspensión y baja automáticas**: cada cuota tiene
10 días corridos de gracia desde su vencimiento (configurable). Pasado ese
plazo, pasa a vencida y se le aplica un recargo (% configurable, editable
sin afectar recargos ya aplicados). Si sigue un mes completo de mora, el
alumno queda suspendido — **mientras está suspendido no se le generan cuotas
nuevas**, no sigue acumulando deuda por algo a lo que además tiene el acceso
restringido. Si sigue sin pagar dos meses, se lo da de baja automáticamente,
igual que si el Administrativo lo hubiera dado de baja a mano. Si paga y se
pone al día antes de los dos meses, la suspensión se levanta sola, se retoma
la generación normal (sin recuperar retroactivo los meses salteados) y no se
lo da de baja.

**Flujo 18 — El recargo respeta becas y descuentos ya aplicados**: si un
alumno tiene una beca del 90% sobre una cuota, el recargo se calcula sobre
lo que efectivamente debía pagar (el 10% restante), no sobre el precio de
lista — de lo contrario, un alumno becado pagaría un recargo
desproporcionado.

### Reglas de negocio citadas en esta fase

- El recargo por mora es siempre un % simple sobre el monto de la cuota,
  aplicado una sola vez al entrar en mora — no compone mes a mes. Se calcula
  siempre sobre lo que el alumno efectivamente sigue debiendo en ese momento
  (descontando becas, descuentos y pagos parciales), nunca sobre el precio
  de lista completo.
- Los días de gracia son siempre días corridos, no hábiles. Si el
  vencimiento cae en fin de semana o feriado, la mora se aplica igual ese
  día — no se difiere.
- Si la matrícula de una carrera queda impaga y vencida, eso empuja al
  alumno hacia la suspensión igual que cualquier otra cuota atrasada — misma
  regla, sin excepción aparte para la matrícula.

### Criterios de aceptación (Dado/Cuando/Entonces, spec funcional)

- Cuota vencida hace más de 10 días corridos sin pago → pasa a vencida con
  el recargo % vigente aplicado.
- Alumno con cuota vencida hace más de 1 mes → queda suspendido.
- Alumno suspendido que sigue sin pagar 2 meses desde el vencimiento
  original → dado de baja automáticamente de esa carrera/curso.
- Alumno suspendido que paga y se pone al día antes de los 2 meses → vuelve
  a estar al día, no se lo da de baja.
- Deudor que paga $4.000 de $10.000 el mismo día del vencimiento y al día
  siguiente entra en mora → el recargo se calcula sobre los $6.000 que
  efectivamente sigue debiendo, no sobre los $10.000 originales.
- Carrera cuya matrícula nunca se paga → el alumno queda suspendido igual
  que por cualquier otra cuota impaga, deja de generársele cuotas nuevas.
- Proceso diario que revisa cuotas vencidas, una parte del lote falla por un
  problema puntual → el resto del lote se sigue procesando igual.
- Administrativo quiere confirmar que el proceso diario corrió anoche →
  puede consultarlo sin depender de los logs del servidor (`BatchExecutionLog`,
  Fase 6.11).
- Proceso diario debe revisar 400 cuotas vencidas → revisa las 400, ninguna
  queda sin procesar por casualidad (bug de `OFFSET` corregido, keyset
  pagination).

## `BillableEnrollment` (interfaz Java pura, `entity/BillableEnrollment.java`, no anotada con `@Entity`)

```java
public interface BillableEnrollment {
    Student getStudent();
    EnrollmentBillingStanding getBillingStanding();
    void setBillingStanding(EnrollmentBillingStanding standing);
}
```

`CourseEnrollment`, `ProgramEnrollment` y `Subscription` la implementan
(agregar `implements BillableEnrollment` a las tres, sin cambiar su mapeo
JPA). Permite que `InvoiceGenerationService`, `InvoiceOverdueSweepService` y
`EnrollmentBillingComplianceSweepService` traten los tres tipos de forma
polimórfica sin un `if/else` por tipo ni forzar una superclase JPA que hoy no
existe entre `CourseEnrollment`/`ProgramEnrollment`.

**Patrón de diseño usado**: interfaz de dominio pura (no un patrón GoF/DDD
con nombre propio) — resuelve tratar tres entidades sin superclase común de
forma polimórfica, sin forzar herencia JPA invasiva sobre entidades ya en
producción.

## `EnrollmentBillingStanding` — columna agregada, no tabla nueva

Se agrega la columna `billing_standing varchar(30) not null default
'UP_TO_DATE'` a `course_enrollment`, `program_enrollment` y a la tabla
`subscription` (nace en Fase 6.10 — la columna se agrega igual desde ahora,
queda sin uso hasta entonces) — no se crea una entidad aparte, es un campo
más de cada una de las tres, mantenido por
`EnrollmentBillingComplianceSweepService`. Se agrega también
`billing_standing_updated_at timestamp(6)` a las tres — sin esto, un cambio
de `UP_TO_DATE` a `SUSPENDED` no dejaba ningún rastro de cuándo pasó, solo el
valor actual.

Enum: `EnrollmentBillingStanding { UP_TO_DATE, OVERDUE, SUSPENDED,
WITHDRAWN_FOR_NONPAYMENT }`.

**Por qué es un campo persistido y no calculado on-demand** (a diferencia de
"¿tiene deuda?", que sí se puede recalcular al vuelo sin costo): las
transiciones dependen de *cuánto tiempo* lleva impaga la cuota más vieja —
recalcularlo en cada consulta repetiría ese cómputo constantemente. Se
mantiene actualizado por el sweep diario. Se nombra distinto del viejo
`PaymentStanding` (Fase 6.0, eliminado) para no arrastrar su semántica.

**Regla de transición** — `OVERDUE` cuando pasa `gracePeriodDays` de la
`CollectionsPolicy` vigente sobre la `Invoice` impaga más vieja, igual que
antes. **`SUSPENDED`/`WITHDRAWN_FOR_NONPAYMENT` usan un criterio doble**
(decisión del dueño del producto, 2026-09-03, revisando el estándar real de
instituciones/servicios recurrentes): se dispara por **cualquiera** de dos
condiciones, la que se cumpla primero —
- antigüedad en días de la `Invoice` `OVERDUE` más vieja del enrollment
  (`suspensionAfterDays`/`withdrawalAfterDays`), **o**
- cantidad de `Invoice` `OVERDUE` simultáneas del enrollment
  (`suspensionAfterInvoiceCount`/`withdrawalAfterInvoiceCount`).

Una sola cuota muy vieja y varias cuotas nuevas acumuladas son dos señales
distintas del mismo problema (mora real y sostenida) — no hace falta que se
cumplan las dos a la vez. Al llegar a `WITHDRAWN_FOR_NONPAYMENT` se llama a
`ProgramEnrollmentService.darDeBaja`/`CourseEnrollmentService.darDeBaja`
(contexto verificado de la spec técnica) para disparar la baja real — no se
duplica esa lógica de transición académica. Un pago parcial no levanta la
suspensión solo: hace falta llegar a **cero** `Invoice` `OVERDUE` para volver
a `UP_TO_DATE` — evita el caso "paga una cuota vieja y al mes siguiente cae
en el mismo problema con una cuota nueva".

**`gracePeriodDays` son siempre días corridos, no hábiles** — si el día en
que vencería la gracia cae sábado, domingo o feriado, la mora se aplica igual
ese mismo día, no se difiere. Se evaluó diferir a favor del alumno (como
bancos/juzgados) pero se descarta por ahora: exige un calendario de feriados
argentino real que no existe en el proyecto (dependencia nueva no pedida).

**Matrícula (`ENROLLMENT_FEE`) impaga bloquea `TUITION` del mismo período,
sin estado nuevo**: reutiliza el mecanismo de `SUSPENDED` que ya existe acá —
como `EnrollmentBillingComplianceSweepService` calcula `billingStanding` a
partir de la `Invoice` impaga más vieja (que en el mes de ingreso casi
siempre es la matrícula, por nacer primero), una matrícula que pasa a
`OVERDUE` empuja al enrollment hacia `SUSPENDED` en el plazo normal, y
`InvoiceGenerationService` ya deja de generar en ese estado. No hace falta
una regla especial — es un caso particular de la regla general ya diseñada.

## `InvoiceGenerationService.generarProximaCuota` — completar el chequeo de Fase 6.1

```
función generarProximaCuota(billable: BillableEnrollment, hoy: YearMonth):
    // Un billable SUSPENDED o WITHDRAWN_FOR_NONPAYMENT no debe seguir acumulando deuda nueva.
    // Un CourseEnrollment/ProgramEnrollment WITHDRAWN ya queda afuera del universo que recorre el
    // scheduler (solo se itera sobre ENROLLED/PAUSED), pero SUSPENDED sigue ENROLLED académicamente
    // — hace falta este chequeo explícito, no alcanza con el estado académico.
    si billable.billingStanding in (SUSPENDED, WITHDRAWN_FOR_NONPAYMENT):
        no generar nada, salir
    (resto igual a Fase 6.1)
```

## Servicios de dominio

**`InvoiceOverdueSweepService`** (`@Scheduled(cron = "0 0 3 * * *")`, **cada
`Invoice` se procesa en su propia transacción, en páginas por keyset**):

> **Corrección crítica sobre una versión anterior de esta spec**: paginar con
> `Pageable(página, 200)` (`OFFSET`) sobre `WHERE status = PENDING` mientras
> la misma corrida muta ese status a `OVERDUE` pierde filas sin error visible
> — con 400 cuotas `PENDING`, la página 1 (`OFFSET 200`) se ejecuta contra un
> conjunto que ya solo tiene 200 filas `PENDING`, y las 200 restantes nunca se
> procesan. Se usa **keyset pagination** (`id > :lastId`), inmune a que el
> propio lote saque filas del filtro.

```
función correr():
    inicio := System.currentTimeMillis(); procesados := 0; fallidos := 0; candidatos := 0; errores := []
    política := collectionsPolicyRepository.resolverVigente(hoy)   // resuelta una sola vez para toda la corrida
    lastId := 0
    mientras verdadero:
        lote := invoiceRepository.findByStatusAndDueDateBeforeAndIdGreaterThanOrderByIdAsc(
            PENDING, hoy - política.gracePeriodDays, lastId, Pageable(size = 200))
        si lote está vacío: salir del bucle
        candidatos += lote.size()
        para cada invoice en lote:
            intentar: procesarUna(invoice, política); procesados++   // @Transactional por fila
            capturar Exception e: fallidos++; errores.add({invoice.id, e.mensaje})
        lastId := lote.último().id   // avanza el cursor por id real, no por "página número N"
    batchExecutionLogRepository.save(new BatchExecutionLog("InvoiceOverdueSweepService", now(), procesados, fallidos, candidatos,
        System.currentTimeMillis() - inicio, fallidos == 0 ? SUCCESS : (procesados > 0 ? PARTIAL_FAILURE : FAILED), errores))
        // candidatos vs. procesados+fallidos: métrica de cobertura verificable, no una promesa implícita.

función procesarUna(invoice, política):
    invoice.status = OVERDUE
    invoice.aplicarAjuste(SURCHARGE, new PercentageAmount(política.surchargePercentage), "Mora automática", appliedBy = null)
    invoiceRepository.save(invoice)
```

> `BatchExecutionLog` (entidad + repositorio) se define formalmente en
> [[Fase 6.11 - Productos, cobro manual y observabilidad]] — este sweep ya la
> usa desde esta fase; implementar `BatchExecutionLog` como prerrequisito
> técnico aunque su spec completa esté en 6.11, o adelantar esa entidad
> puntual si el orden de implementación real lo pide.

**`EnrollmentBillingComplianceSweepService`** (`@Scheduled`, corre después del
anterior): mismo patrón de fila-propia-transacción + `BatchExecutionLog`. **La
paginación acá sí puede ser `OFFSET` normal** — a diferencia del sweep
anterior, filtra por `status` académico y solo modifica `billingStanding`, un
campo distinto del que usa el `WHERE` — no hay mutación del filtro propio a
mitad de corrida.

```
función correr():
    política := collectionsPolicyRepository.resolverVigente(hoy)
    para cada billable activo (CourseEnrollment ENROLLED, ProgramEnrollment ENROLLED/PAUSED, Subscription ACTIVE):   // paginado OFFSET
        estandingAnterior := billable.billingStanding
        impagaMásVieja := invoiceRepository.buscarImpagaMásVieja(billable)   // status PENDING u OVERDUE
        si impagaMásVieja no existe:
            billable.billingStanding = UP_TO_DATE
        si no:
            díasVencida := hoy - impagaMásVieja.dueDate
            cantidadOverdue := invoiceRepository.countByBillableAndStatus(billable, OVERDUE)   // criterio doble, decisión 2026-09-03
            si díasVencida > política.withdrawalAfterDays O cantidadOverdue >= política.withdrawalAfterInvoiceCount:
                metrics.increment("billing_withdrawal_attempt_total")
                billable.billingStanding = WITHDRAWN_FOR_NONPAYMENT
                si billable instanceof ProgramEnrollment: programEnrollmentService.darDeBaja(billable.id)
                si billable instanceof CourseEnrollment: courseEnrollmentService.darDeBaja(billable.id)
                si billable instanceof Subscription: billable.status = CANCELLED
                metrics.increment("billing_withdrawal_success_total")   // solo si lo de arriba no lanzó excepción
            si no, si díasVencida > política.suspensionAfterDays O cantidadOverdue >= política.suspensionAfterInvoiceCount:
                metrics.increment("billing_suspension_attempt_total")
                billable.billingStanding = SUSPENDED
                metrics.increment("billing_suspension_success_total")
            si no, si díasVencida > política.gracePeriodDays:
                billable.billingStanding = OVERDUE
            si no:
                billable.billingStanding = UP_TO_DATE   // vencida pero todavía en gracia
        // Punto de extensión para la política institucional todavía sin confirmar sobre "qué pasa con
        // los meses suspendido si el alumno siguió cursando" — hoy sin ningún listener, no cambia el
        // comportamiento actual (no se genera nada retroactivo). Ver pregunta abierta en la spec funcional.
        si estandingAnterior == SUSPENDED y billable.billingStanding == UP_TO_DATE:
            publicar SuspensionLiftedEvent(billable, mesesSuspendidoDesde = impagaMásVieja.period, mesesSuspendidoHasta = hoy)
```

**`invoiceRepository.countByBillableAndStatus`** es un método nuevo de esta
fase — cuenta `Invoice` de un billable puntual en un `InvoiceStatus` dado
(reutilizable, no específico de `OVERDUE`).

**Restricción académica al llegar a `SUSPENDED`** (pedido explícito,
2026-09-03): un enrollment `SUSPENDED` sigue cursando (se le sigue tomando
asistencia) pero **pierde el derecho a anotarse/rendir mesas de examen y
parciales** hasta volver a `UP_TO_DATE`. Esto no se resuelve acá — es una
restricción del módulo de Evaluación (`ExamBoardRegistration`,
`CourseSubjectSectionEnrollment`, ver [[Spec técnica - Evaluación y
asistencia]]), que tiene que consultar `billingStanding` antes de permitir
una inscripción a mesa o el registro de una nota de parcial. Queda como
**dependencia cruzada explícita, fuera del alcance de esta fase**: el
`billingStanding` ya está expuesto (`getBillingStanding()` de
`BillableEnrollment`), lo que falta es el chequeo del lado de Evaluación —
a especificar en una fase de esa spec, no acá, para no mezclar dos dominios
en un solo documento.

Métricas Micrometer usadas acá (`billing_withdrawal_attempt_total`/`_success_total`,
`billing_suspension_attempt_total`/`_success_total`) — patrón "intento vs.
éxito" tomado de benchmarking sobre un sistema real de suscripciones,
documentado completo en [[Fase 6.11 - Productos, cobro manual y
observabilidad]].

## DTOs

```java
public record EnrollmentBillingStatusResponse(String billingStanding, LocalDateTime billingStandingUpdatedAt, List<InvoiceResponse> invoices) {}
```

(Ya declarado en Fase 6.1 con `billingStanding` fijo en `"UP_TO_DATE"` — en
esta fase pasa a reflejar el valor real mantenido por el sweep.)

## Endpoints

```
GET    /students/{id}/billing-overview     -> 200  ADMINISTRATIVO|DIRECTOR   (vista 360° — detalle completo en Fase 6.11, "Reporting")
GET    /me/billing-standing                -> 200  autoservicio alumno
```

## Migración (fragmento de `V23` para esta fase)

```sql
alter table course_enrollment add column billing_standing varchar(30) not null default 'UP_TO_DATE',
    add column billing_standing_updated_at timestamp(6);
alter table program_enrollment add column billing_standing varchar(30) not null default 'UP_TO_DATE',
    add column billing_standing_updated_at timestamp(6);
```

(La misma alteración sobre `subscription` se agrega recién cuando esa tabla
nace en Fase 6.10.)

## Tests

6. `cuotaVencidaHaceMásDeDiezDíasPasaAOverdueConElRecargoVigente` — `Invoice PENDING` con `dueDate` hace 11 días, `CollectionsPolicy(gracePeriodDays=10, surchargePercentage=10%)`. Correr el sweep → `status=OVERDUE`, `InvoiceAdjustment(SURCHARGE, 10% del baseAmount)` creado, `getAmountDue()` refleja el recargo.
   - **Borde**: `dueDate` hace exactamente 10 días → **no** pasa a `OVERDUE` todavía (inclusive el día 10, "del 1 al 10 inclusive").
7. `alumnoConMoraDeUnMesQuedaSuspendido` — `Invoice OVERDUE` con `dueDate` hace `suspensionAfterDays` (ej. 30) días. Correr sweep → `billingStanding=SUSPENDED`.
8. `alumnoSuspendidoSinPagarDosMesesEsDadoDeBajaAutomáticamente` — `dueDate` hace `withdrawalAfterDays` (ej. 60) días sin pago. Correr sweep → `billingStanding=WITHDRAWN_FOR_NONPAYMENT` **y** `ProgramEnrollment.status=WITHDRAWN` (verificar que efectivamente se llamó a `darDeBaja`, no solo el campo de billing).
9. `alumnoSuspendidoQuePagaAntesDeDosMesesVuelveAAlDíaSinDarseDeBaja` — mismo escenario que 7, pero antes de cumplirse `withdrawalAfterDays` se registra un pago que salda la cuota vieja. Correr sweep de nuevo → `billingStanding=UP_TO_DATE`, `ProgramEnrollment.status` sigue `ENROLLED`.

**Criterio doble (decisión 2026-09-03)**:
132. `tresInvoicesOverdueSimultáneasSuspendenAunqueNingunaSeaMuyVieja` — `CollectionsPolicy(suspensionAfterInvoiceCount=2)`, un alumno con 2 `Invoice OVERDUE` recientes (10-15 días, muy por debajo de `suspensionAfterDays=30`) → el sweep igual pasa a `SUSPENDED` por cantidad, no por antigüedad.
133. `unaSolaInvoiceMuyViejaSuspendeAunqueSeaLaÚnicaOverdue` — `CollectionsPolicy(suspensionAfterDays=30)`, un alumno con una sola `Invoice OVERDUE` de 35 días (por debajo de `suspensionAfterInvoiceCount`) → el sweep pasa a `SUSPENDED` por antigüedad, no por cantidad.
134. `unPagoParcialDeUnaDeLasCuotasQueSuspendieronNoLevantaLaSuspensiónSola` — alumno `SUSPENDED` con 2 `Invoice OVERDUE`; paga una de las dos por completo → sigue `SUSPENDED` (queda 1 `Invoice OVERDUE`, no llega a cero) hasta pagar también la restante.
3. `alumnoQueCambiaDePlanDePagoAMitadDeCarreraSigueAlDíaConsistentemente` — primer semestre `PaymentPlanSelection(UPFRONT)` pagado completo; segundo semestre `MONTHLY` pagado mes a mes. Verificar `billingStanding=UP_TO_DATE` en todo momento y que la cantidad total de `Invoice` coincide con la suma esperada de ambos tramos.
5. `calcularEstadoDePagoEsCorrectoSinImportarCombinaciónDePlanes` — reutiliza el escenario 3, agrega una consulta explícita de `billingStanding` en tres momentos distintos del año.
66. `crashDelSweepAMitadDeUnaFilaNoDejaEstadoInconsistente` — se simula una falla entre `invoice.status=OVERDUE` y el guardado del `InvoiceAdjustment(SURCHARGE)` → la transacción de ESA fila hace rollback completo (vuelve a `PENDING` sin recargo), el resto del sweep no se ve afectado, y una corrida posterior la vuelve a tomar correctamente.
70. `políticaDeCobranzaConVigenciaFuturaNoAfectaElPresente` (completa acá — la porción de resolución de política ya se testeó en Fase 6.2) — cargar una `CollectionsPolicy` con `effectiveFrom` = dentro de un mes → el sweep de hoy sigue usando la política actual sin cambios.
79. `recargoDeMoraSeCalculaSobreElMontoConBecaYaAplicadaNoSobreElPrecioDeLista` — depende de que exista una `Scholarship` (Fase 6.4) ya aplicada; test completo se ejecuta recién con esa fase integrada, pero el mecanismo de cálculo (`getSaldoPendiente()` antes del propio SURCHARGE) es responsabilidad de esta fase — cubrir acá con un `InvoiceAdjustment(DISCOUNT)` manual como sustituto mínimo mientras Fase 6.4 no está.

**Un suspendido/dado de baja no debe seguir generando deuda** (completa el chequeo de `InvoiceGenerationService` de arriba):
24. `suspendidoNoGeneraCuotaNuevaElMesSiguiente` — `ProgramEnrollment` académicamente `ENROLLED` pero `billingStanding=SUSPENDED`. Correr `InvoiceGenerationService` para el mes siguiente → cero `Invoice` nuevas.
25. `withdrawnForNonpaymentTampocoGeneraNada` — mismo caso con `billingStanding=WITHDRAWN_FOR_NONPAYMENT` (aunque ya debería estar excluido por `status` académico `WITHDRAWN`, se verifica el chequeo explícito como segunda barrera).
26. `alSaldarLaDeudaViejaSeRetomaLaGeneraciónSinRecuperarLosMesesSalteados` — alumno `SUSPENDED` desde hace 2 meses paga y vuelve a `UP_TO_DATE`; corriendo el generador para el mes actual, se genera solo la cuota del mes actual — **no** aparecen retroactivas las 2 que se saltearon estando suspendido.
27. `laMismaReglaAplicaAlosTresTiposDeBillable` — variantes idénticas a 24 repetidas para `CourseEnrollment` y para `Subscription` — confirma que el chequeo vive en `BillableEnrollment` genérico, no duplicado por tipo.
28. `bajaManualPorAdministrativoDetieneLaGeneraciónDeInmediato` — un `darDeBaja` manual (no por mora) también deja de generar cuotas desde el mes siguiente, sin depender de que el sweep de cobranza haya corrido.

## Verificación

- [x] Migración corre limpia (`V47`, ver reconciliación arriba).
- [x] `InvoiceOverdueSweepService` usa keyset pagination real (`id > :lastId`), no `OFFSET` —
      test de 400 filas `PENDING` en una sola corrida confirma que ninguna se saltea.
- [x] `EnrollmentBillingComplianceSweepService` efectivamente llama a
      `darDeBaja` al cruzar `withdrawalAfterDays` (no solo cambia el campo).
- [x] `InvoiceGenerationService` no genera nada para un billable
      `SUSPENDED`/`WITHDRAWN_FOR_NONPAYMENT` (ni para uno dado de baja manualmente).
- [x] El criterio doble (días O cantidad de cuotas `OVERDUE`) dispara
      `SUSPENDED`/`WITHDRAWN_FOR_NONPAYMENT` con cualquiera de las dos
      condiciones cumplidas — tests 132-134 en verde.
- [x] Tests 3, 5, 6, 7, 8, 9, 24-28, 66, 70 (parcial, resolución de política ya cubierta en Fase
      6.2), 132-134 en verde (test 79 con el sustituto manual de `Scholarship` que indica la spec).
