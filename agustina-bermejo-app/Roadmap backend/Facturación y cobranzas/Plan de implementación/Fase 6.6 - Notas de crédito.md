---
proyecto: agustina-bermejo-app
tipo: spec por feature
fase: 6.6
estado: implementado (verificado contra código 2026-09-08, PR #44 + #45)
---

# Fase 6.6 — Notas de crédito

[[Plan de implementación - Facturación y cobranzas|↑ Volver al plan]]

> **Nota de implementación (2026-09-08)**: implementado sustancialmente igual
> a esta spec, con algunas desviaciones reales. `CreditApplication.payment`
> se implementó **nullable** (la spec lo pedía `optional = false`) — hace
> falta para el crédito retroactivo de becas, que referencia una `Invoice`
> ya `PAID` sin que exista ningún `Payment` nuevo asociado a ese crédito.
> `InvoiceRepository.findByBillableAndStatusAndPeriodAfter` (genérico sobre
> `BillableEnrollment`) no se implementó tal cual — el repositorio no tiene
> ninguna query polimórfica sobre esa interfaz en ningún otro lado del
> proyecto (`CourseEnrollment`/`ProgramEnrollment` siempre van por queries
> separadas), así que se mantuvo ese mismo patrón:
> `findByCourseEnrollmentIdAndStatusIn`/`findByProgramEnrollmentIdAndStatusIn`
> ya existentes, con el filtro de período resuelto en memoria dentro de
> `EnrollmentWithdrawalCreditService`. `CreditNoteRepository.saldoDisponible`
> tampoco se implementó como query — se calcula en `CreditNoteService`
> sumando `getRemainingAmount()` de las notas no consumidas, mismo criterio
> de "nunca guardar como contador mutable" que el resto de esta fase de
> facturación.
>
> **Auditoría cruzada (2026-09-07)**: 2 agentes en paralelo (uno de
> cumplimiento de spec, otro de auditoría técnica adversarial) confirmaron,
> cada uno con un test de concurrencia real independiente, el mismo bug:
> `CreditNoteService.consumeForInvoice` traía la lista de `CreditNote`
> disponibles SIN lock para el pre-chequeo de saldo total, dejando esas
> entidades cacheadas en el persistence context de la transacción — al
> relockearlas después por id (`findByIdForUpdate`), Hibernate devolvía la
> instancia ya cacheada en vez de refrescarla tras esperar el lock
> pesimista (el `SELECT ... FOR UPDATE` sí bloqueaba la fila en la base,
> pero no pisaba los campos ya cargados en memoria). Consecuencia: un pago
> con `CREDIT_BALANCE` con crédito suficiente en el pool podía fallar
> espuriamente con `ObjectOptimisticLockingFailureException` en vez de
> tener éxito. **Fix**: se reemplazó esa lectura por una query que solo trae
> `id`s (sin hidratar la entidad completa) — la primera vez que una
> `CreditNote` entra al persistence context de esa transacción es siempre
> vía `findByIdForUpdate`, ya bajo lock. Test de regresión permanente en
> `CreditNoteServiceTest.dosConsumosConcurrentesDentroDelSaldoTotalTienenAmbosExito`.
> Otros hallazgos menores corregidos en la misma auditoría: guarda de
> estado en `Invoice.cancel()` (no permite cancelar una Invoice
> `PAID`/`WAIVED`/`CANCELLED`), desempate por `id` en el orden FIFO de
> locking de `CreditNote`, guard `> 0` antes de crear crédito retroactivo
> de beca por `$0`, índices faltantes en `credit_application(invoice_id/
> payment_id)`.
>
> **QA manual post-mergeo (2026-09-08)**: probados los 3 endpoints y el
> flujo `CREDIT_BALANCE` end-to-end contra una instancia local real (alta
> manual con razón válida/rechazada, autorización por rol, pago parcial de
> una `CreditNote`, rechazo por saldo insuficiente con rollback completo).
> Encontrado y corregido un gap real: `GET /students/{id}/credit-notes` y
> `GET /students/{id}/billing-overview` (Fase 6.3) devolvían `200` con
> lista vacía para un `studentId` inexistente en vez de `404` —
> inconsistente con `POST /students/{id}/credit-notes`, que sí valida. PR
> #45.

Depende de [[Fase 6.2 - Pagos y allocations]] (`Payment`, lock pesimista) y
[[Fase 6.4 - Becas, descuentos y deuda global]] (`ScholarshipService.otorgarBeca`
retroactiva, que esta fase completa). Agrega `CreditNote`/`CreditApplication`
para el caso "el alumno pagó de más y hay que devolverle algo sin devolver
plata real" — nunca se cancela una `Invoice` `PAID` (inmutabilidad del pago),
se emite una nota de crédito que referencia esas cuotas como origen, sin
tocarlas.

**Completa hacia atrás**: la rama `invoice.status == PAID` de
`ScholarshipService.otorgarBeca` (Fase 6.4) y el método de pago
`CREDIT_BALANCE` de `PaymentService.registrarPago` (Fase 6.2) quedan
funcionales recién con esta fase implementada.

## Flujos de usuario (spec funcional)

**Flujo 11 — Baja voluntaria**: si un alumno se da de baja por su cuenta (no
por falta de pago), las cuotas futuras que no se generaron directamente no
se generan más, y las ya generadas pero no vencidas se cancelan — no se le
sigue cobrando nada de un curso al que ya no asiste.

**Flujo 16 (saldo a favor) — Baja voluntaria de un alumno que ya pagó
adelantado**: si un alumno pagó los 10 meses de una carrera de una sola vez
y se da de baja en el mes 3, los meses 4-10 ya están cobrados de verdad — la
institución no puede "borrar" ese cobro. Ese monto queda como **saldo a
favor**, utilizable para una inscripción futura (otra carrera, otro curso,
una reincorporación). No es una devolución de dinero en efectivo — es un
crédito interno que se aplica como si fuera un pago la próxima vez que el
alumno tenga algo que pagar.

### Criterios de aceptación (Dado/Cuando/Entonces, spec funcional)

- Alumno se da de baja voluntariamente a mitad de año → no se genera
  ninguna cuota futura, las ya generadas pero no vencidas quedan canceladas.
- Alumno que pagó 10 meses de una de una sola vez, se da de baja en el mes 3
  → los meses ya pagados y no cursados no se pierden ni se cancelan, quedan
  como saldo a favor utilizable después.
- Alumno que nunca pagó adelantado, se da de baja → no se genera ningún
  saldo a favor, solo se cancelan las cuotas futuras no pagadas.
- Saldo a favor disponible, el alumno lo usa para pagar una cuota nueva →
  funciona igual que cualquier otro pago, el saldo restante queda actualizado.
- Alumno dado de baja por falta de pago (no voluntaria) → nunca se le genera
  saldo a favor, no pagó nada de más que devolver.
- Alumno pagó el año completo y se da de baja el día 3 de un mes → ese mes
  cuenta como cursado (no se prorratea por día), el saldo a favor es por los
  meses siguientes completos.
- Beca retroactiva sobre una cuota ya pagada sin el beneficio → genera saldo
  a favor por la diferencia.
- Dos personas usan el mismo saldo a favor al mismo tiempo → nunca se
  duplica el efecto ni queda un saldo negativo.

**Patrón de diseño usado**: `CreditApplication` es el mismo patrón de tabla
de asociación "un origen de plata reparte contra varios comprobantes" que
`PaymentAllocation` (Fase 6.2) — reutilizado, no reinventado, para una fuente
distinta (un crédito interno en vez de un cobro real).
`EnrollmentWithdrawalCreditService` es un **Domain Service**: coordina
`Invoice`/`CreditNote`/`Student` para una regla (crédito por baja anticipada)
que no pertenece a una sola entidad.

## Entidades

```java
@Entity @Table(name = "credit_note")
public class CreditNote {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    @ManyToOne(optional = false) @JoinColumn(name = "student_id", nullable = false) private Student student;   // no atado a un enrollment puntual — se puede usar en un ciclo/carrera futura
    @Column(name = "amount", nullable = false) private BigDecimal amount;         // monto original de la nota
    // El motivo no es solo texto libre para humanos — es un discriminador tipado que puede gobernar
    // efectos automáticos futuros. Ej.: un reembolso real que se implemente más adelante puede necesitar
    // tratamiento distinto según sea ADMINISTRATIVE_CORRECTION (error nuestro, se corrige solo) vs.
    // EARLY_WITHDRAWAL_UPFRONT_UNUSED (crédito real que el alumno se ganó, no un error a revertir).
    // Patrón tomado de benchmarking sobre un sistema real de suscripciones (Mercado Libre): un
    // refundReason tipado que decide efectos automáticos, en vez de parsear texto libre.
    @Enumerated(EnumType.STRING) @Column(name = "reason_type", nullable = false) private CreditNoteReasonType reasonType;
    @Column(name = "reason", length = 500, nullable = false) private String reason;   // detalle humano, sigue existiendo — reasonType no lo reemplaza, lo complementa
    @Enumerated(EnumType.STRING) @Column(name = "status", nullable = false) private CreditNoteStatus status;
    @ManyToOne(optional = false) @JoinColumn(name = "created_by_id", nullable = false) private Person createdBy;
    @CreatedDate @Column(name = "created_at", nullable = false, updatable = false) private LocalDateTime createdAt;
    @LastModifiedDate @Column(name = "updated_at", nullable = false) private LocalDateTime updatedAt;   // el status cambia (AVAILABLE→PARTIALLY_CONSUMED→CONSUMED)

    // Las Invoice PAID que generaron este crédito (ej. las cuotas 4-10 de un UPFRONT con baja en el mes 3)
    // — solo trazabilidad, esas Invoice NUNCA se modifican (inmutabilidad del pago).
    @ManyToMany
    @JoinTable(name = "credit_note_source_invoice",
        joinColumns = @JoinColumn(name = "credit_note_id"), inverseJoinColumns = @JoinColumn(name = "invoice_id"))
    private Set<Invoice> sourceInvoices;

    @OneToMany(mappedBy = "creditNote", cascade = CascadeType.ALL, orphanRemoval = true)
    private List<CreditApplication> applications;

    public BigDecimal getRemainingAmount() {
        BigDecimal consumido = applications.stream().map(CreditApplication::getAmountApplied)
                .reduce(BigDecimal.ZERO, BigDecimal::add);
        return amount.subtract(consumido);
    }
}

@Entity @Table(name = "credit_application")
public class CreditApplication {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    @ManyToOne(optional = false) @JoinColumn(name = "credit_note_id", nullable = false) private CreditNote creditNote;
    @ManyToOne(optional = false) @JoinColumn(name = "invoice_id", nullable = false) private Invoice invoice;
    @ManyToOne(optional = false) @JoinColumn(name = "payment_id", nullable = false) private Payment payment;   // el Payment(method=CREDIT_BALANCE) que representa este consumo
    @Column(name = "amount_applied", nullable = false) private BigDecimal amountApplied;
    @CreatedDate @Column(name = "created_at", nullable = false, updatable = false) private LocalDateTime createdAt;   // append-only, sin updatedAt
}
```

Mismo patrón exacto que `PaymentAllocation` (Fase 6.2), aplicado a una fuente
de "plata" distinta (un crédito interno en vez de un cobro real) — reutiliza
la misma forma en vez de inventar una tercera.

## Servicios de dominio

**`EnrollmentWithdrawalCreditService`** — se invoca desde
`ProgramEnrollmentService.darDeBaja`/`CourseEnrollmentService.darDeBaja`
cuando la baja es voluntaria (no por falta de pago — ese caso termina en
`WITHDRAWN_FOR_NONPAYMENT` sin generar crédito, el alumno no pagó, no hay
nada que devolverle):

```
función generarCréditoPorBajaAnticipada(enrollment: BillableEnrollment):
    invoicesPagadasNoConsumidas := invoiceRepository.findByBillableAndStatusAndPeriodAfter(enrollment, PAID, hoy)
    si invoicesPagadasNoConsumidas está vacío: no hacer nada, no se genera crédito
    monto := suma de invoicesPagadasNoConsumidas.getAmountDue()
    creditNote := new CreditNote(student = enrollment.getStudent(), amount = monto, reasonType = EARLY_WITHDRAWAL_UPFRONT_UNUSED,
        reason = "Baja anticipada de " + enrollment, status = AVAILABLE, sourceInvoices = invoicesPagadasNoConsumidas, createdBy = actual)
    creditNoteRepository.save(creditNote)
    // Las invoicesPagadasNoConsumidas NO se tocan — siguen PAID para siempre (inmutabilidad del pago).
    // Las Invoice PENDING (no vencidas, no pagadas) del mismo enrollment sí se cancelan, como ya estaba diseñado:
    para cada Invoice PENDING del enrollment: status = CANCELLED, cancelledBy = actual, cancelledReason = "Baja voluntaria", cancelledAt = now()
```

**Fórmula de "meses consumidos" — comparación por mes calendario, no por
fecha exacta**: el mes en el que se procesa la baja se considera **consumido
en su totalidad** (el alumno cursó al menos una parte, no se prorratea por
día); solo los meses **estrictamente posteriores**
(`period > YearMonth.from(fechaDeBaja)`) que ya estén `PAID` generan crédito.
Se descarta el prorrateo por día porque agrega una complejidad de cálculo
(¿día calendario? ¿día hábil?) que no resuelve un problema real — la
institución ya factura por mes completo en todo el resto del sistema. Esto
precisa el filtro de `findByBillableAndStatusAndPeriodAfter` de arriba: el
corte real es por `YearMonth`, no por `LocalDate` de hoy.

**Completar `ScholarshipService.otorgarBeca`** (Fase 6.4) — la rama que
faltaba:
```
        si invoice.status == PAID:
            diferenciaCobradaDeMás := request.value.resolve(invoice.baseAmount)
            si diferenciaCobradaDeMás > 0:
                creditNote := new CreditNote(billable.getStudent(), diferenciaCobradaDeMás, reasonType = RETROACTIVE_SCHOLARSHIP,
                    reason = "Beca retroactiva sobre " + invoice, status = AVAILABLE, sourceInvoices = [invoice], createdBy = actual)
                creditNoteRepository.save(creditNote)
```

**Completar `PaymentService.registrarPago`** (Fase 6.2) — la rama
`CREDIT_BALANCE`:
```
        si method == CREDIT_BALANCE:
            creditNote := creditNoteRepository.findByIdForUpdate(...)   // mismo lock pesimista que Invoice, evita que dos consumos concurrentes dejen el crédito en negativo lógico
            validar montoAplicado contra creditNote.getRemainingAmount() — si excede: InsufficientCreditBalanceException (400)
        ...
        (al confirmar la allocation) si method == CREDIT_BALANCE: crear CreditApplication(creditNote, invoice, payment, montoAplicado)
```

**Lock pesimista extendido a `CreditNote`**: consumir un `CreditNote` se
envuelve en el mismo `findByIdForUpdate` (`@Lock(PESSIMISTIC_WRITE)`) que ya
usa `PaymentService.registrarPago` sobre `Invoice` — dos consumos
concurrentes del mismo crédito tienen el mismo riesgo de carrera que dos
pagos parciales simultáneos.

## Repositorios

- `CreditNoteRepository`: `saldoDisponible(studentId)` (suma de
  `getRemainingAmount()` de todas las `CreditNote` `AVAILABLE`/`PARTIALLY_CONSUMED`
  del alumno), `findByStudentIdAndStatusNot(studentId, CONSUMED)`,
  `findByIdForUpdate` (`@Lock(PESSIMISTIC_WRITE)`).
- `CreditApplicationRepository`.
- `InvoiceRepository` (agregado): `findByBillableAndStatusAndPeriodAfter`.

## Excepciones nuevas

| Excepción | HTTP | Cuándo |
|---|---|---|
| `CreditNoteNotFoundException` | 404 | id de nota de crédito inexistente |
| `InsufficientCreditBalanceException` | 400 | se intenta pagar con `CREDIT_BALANCE` un monto mayor al saldo disponible del alumno |
| `InvalidCreditNoteReasonException` | 400 | `POST /students/{id}/credit-notes` con `reasonType` distinto de `ADMINISTRATIVE_CORRECTION`/`OTHER` |

## DTOs

```java
public record CreditNoteResponse(
        Long id, Long studentId, BigDecimal amount, BigDecimal remainingAmount, String reasonType, String reason, String status,
        String createdByName, LocalDateTime createdAt, LocalDateTime updatedAt) {}
public record CreateCreditNoteRequest(
        @NotNull BigDecimal amount, @NotNull CreditNoteReasonType reasonType, @NotBlank String reason) {}   // el service valida que reasonType sea ADMINISTRATIVE_CORRECTION u OTHER; EARLY_WITHDRAWAL_UPFRONT_UNUSED/RETROACTIVE_SCHOLARSHIP se rechazan acá porque esos dos solo nacen automáticos desde sus services, nunca a mano
```

**Único camino manual**: `POST /students/{id}/credit-notes`
(`ADMINISTRATIVO|DIRECTOR`) para cargar una corrección administrativa
(`ADMINISTRATIVE_CORRECTION`, ej. cobro duplicado) — los otros dos
`reasonType` siguen naciendo automáticos desde sus services, nunca a mano.

## Endpoints y autorización

```
GET    /students/{id}/credit-notes                                                -> 200  ADMINISTRATIVO|DIRECTOR
GET    /me/credit-notes                                                           -> 200  autoservicio alumno
POST   /students/{id}/credit-notes                  CreateCreditNoteRequest       -> 201  ADMINISTRATIVO|DIRECTOR (corrección manual, ej. cobro duplicado; reasonType=ADMINISTRATIVE_CORRECTION)
```

## Migración (fragmento de `V23` para esta fase)

```sql
create table credit_note (
    id bigint generated by default as identity,
    student_id bigint not null, amount numeric(12,2) not null,
    reason_type varchar(40) not null, reason varchar(500) not null,
    status varchar(20) not null, created_by_id bigint not null, created_at timestamp(6) not null, updated_at timestamp(6) not null,
    primary key (id),
    constraint fk_credit_note_student foreign key (student_id) references student,
    constraint fk_credit_note_created_by foreign key (created_by_id) references person
);
create table credit_note_source_invoice (
    credit_note_id bigint not null, invoice_id bigint not null,
    primary key (credit_note_id, invoice_id),
    constraint fk_cnsi_credit_note foreign key (credit_note_id) references credit_note,
    constraint fk_cnsi_invoice foreign key (invoice_id) references invoice
);
create table credit_application (
    id bigint generated by default as identity,
    credit_note_id bigint not null, invoice_id bigint not null, payment_id bigint not null,
    amount_applied numeric(12,2) not null,
    primary key (id),
    constraint fk_ca_credit_note foreign key (credit_note_id) references credit_note,
    constraint fk_ca_invoice foreign key (invoice_id) references invoice,
    constraint fk_ca_payment foreign key (payment_id) references payment
);
alter table credit_application add column created_at timestamp(6) not null;
```

(`created_at`/`updated_at` de `credit_note` ya van en el `create table`
directo, sin `alter` separado — a diferencia de otras entidades de esta
spec, acá no hubo una versión anterior sin esas columnas.)

## Tests

15. `bajaVoluntariaAMitadDeAñoNoGeneraCuotasFuturasYCancelaLasNoVencidas` — alumno con `Invoice` futuras (`PENDING`, `dueDate` no vencida) y se lo da de baja (`darDeBaja`, no por falta de pago). Verificar: esas `Invoice` pasan a `CANCELLED` (con `cancelledBy`/`cancelledReason`/`cancelledAt`, ver `EnrollmentWithdrawalCreditService` arriba); corriendo el generador de cuotas para el mes siguiente, no se genera ninguna nueva para ese enrollment.
25 (base, ya cubierta en el diseño original — referencia). `bajaVoluntariaConPlanUpfrontYaCobradoNoCancelaPaidGeneraCreditNote` — `PaymentPlanSelection(UPFRONT)` pagada de una; baja voluntaria en el mes 3 → las `Invoice` de los meses 1-3 quedan `PAID` sin tocar; las 4-10 (`PAID`, no consumidas) siguen `PAID`, no pasan a `CANCELLED`; se crea un `CreditNote` por la suma de esos 7 meses.
71. `bajaEnMesTresDeUnBloqueDeDiezPagadoGeneraCréditoPorLosSieteRestantes` — mismo escenario, con `sourceInvoices` apuntando a esas 7 filas.
72. `bajaSinInvoicesPagadasFuturasNoGeneraCréditoDeMás` — alumno `MONTHLY` (nunca pagó adelantado) que se da de baja → no se crea ningún `CreditNote`, las `Invoice PENDING` futuras se cancelan como siempre.
73. `bajaPorFaltaDePagoNuncaGeneraCrédito` — un `WITHDRAWN_FOR_NONPAYMENT` (baja automática por mora) no dispara `EnrollmentWithdrawalCreditService` en absoluto.
74. `elCréditoSeConsumeComoUnPagoConMétodoCreditBalance` — alumno con `CreditNote` de $50.000 disponible se inscribe a un curso nuevo; registra un pago con `method=CREDIT_BALANCE` por $30.000 contra una `Invoice` nueva → la `Invoice` pasa a `PAID`, el `CreditNote.getRemainingAmount()` baja a $20.000 (`status=PARTIALLY_CONSUMED`), se crea un `CreditApplication`.
75. `pagarConCreditBalanceMásDelSaldoDisponibleSeRechaza` — intentar aplicar más crédito del disponible → 400 `InsufficientCreditBalanceException`, no se crea nada.
106. `dosConsumosConcurrentesDeLaMismaCreditNoteNoDejanSaldoNegativo` — `CreditNote` con $10.000 disponibles; dos pagos `CREDIT_BALANCE` de $6.000 cada uno en paralelo → con el lock, uno se aplica y el otro falla por saldo insuficiente en vez de dejar el crédito en -$2.000.
129. `creditNoteDeBajaAnticipadaNaceConReasonTypeCorrectoSinIntervenciónManual` (completo acá) — `EnrollmentWithdrawalCreditService.generarCréditoPorBajaAnticipada` → `reasonType=EARLY_WITHDRAWAL_UPFRONT_UNUSED`, sin que nadie lo haya cargado a mano. Análogo para `ScholarshipService.otorgarBeca` retroactiva → `reasonType=RETROACTIVE_SCHOLARSHIP`.
130. `administrativoCargaUnaCorrecciónManualConReasonTypeAdministrativeCorrection` — `POST /students/{id}/credit-notes` con `reasonType=ADMINISTRATIVE_CORRECTION` → se crea correctamente; con `reasonType=EARLY_WITHDRAWAL_UPFRONT_UNUSED` desde este endpoint manual → rechazado.

## Verificación

- [ ] Migración corre limpia después de `V23` (fragmentos 6.1-6.5).
- [ ] Una `Invoice PAID` nunca se modifica al generar un `CreditNote` —
      solo se referencia en `sourceInvoices`.
- [ ] Consumo de `CreditNote` usa lock pesimista — test 106 en verde bajo
      concurrencia real.
- [ ] Tests 15, 71-75, 106, 129 (completo), 130 en verde.
