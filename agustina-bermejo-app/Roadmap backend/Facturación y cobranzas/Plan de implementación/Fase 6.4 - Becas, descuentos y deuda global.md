---
proyecto: agustina-bermejo-app
tipo: spec por feature
fase: 6.4
estado: implementado (verificado contra código 2026-09-04)
---

# Fase 6.4 — Becas, descuentos y deuda global

[[Plan de implementación - Facturación y cobranzas|↑ Volver al plan]]

> **Reconciliación 2026-09-04**: implementado sobre `feature/facturacion-cobranzas-fase-6-4`
> (apilada sobre Fase 6.3, PR #37). Desvíos reales contra este documento:
> - Migración real `V50` (no `V23` — numeración corrida por el resto del roadmap).
> - `Scholarship` no tiene columna `subscription_id` — mismo criterio ya aplicado en Fase 6.1 a
>   `Invoice`/`PaymentPlanOption`: no se agrega una FK a una tabla que todavía no existe
>   (`Subscription` nace en Fase 6.10).
> - `ReinstatementDecision { SALDAR, CONDONAR }` de esta spec se implementó como
>   `{ SETTLE, WAIVE }` — identificadores de código en inglés, regla fija del proyecto (ver
>   `CLAUDE.md`), sin excepción para nombres de decisión de negocio.
> - **Endpoint de reincorporación dividido en dos rutas explícitas**, no el único
>   `POST /students/{id}/reenrollment/{programOrCourseId}` polimórfico de esta spec:
>   `POST /students/{id}/reenrollment/program/{programId}` y
>   `.../reenrollment/course/{courseId}` — mismo patrón ya establecido en todo el resto del
>   proyecto para cualquier operación Course/Program polimórfica (nunca un solo endpoint con un
>   id ambiguo "programa o curso").
> - **Bug real encontrado corriendo los tests de esta fase**:
>   `InvoiceRepository.existsByStudentIdAndStatus` navegaba `i.courseEnrollment.student.id` como
>   path JPQL implícito de un solo valor, que Hibernate resuelve como INNER JOIN — para una
>   `Invoice` que solo tiene `programEnrollment` seteado (`courseEnrollment` null), esa fila se
>   caía del join antes de poder evaluar el `OR` con `i.programEnrollment.student.id`. Resultado:
>   la deuda de una carrera nunca bloqueaba una re-matriculación (el gate global de deuda no
>   funcionaba para `ProgramEnrollment`, solo aparentaba funcionar en los tests que usaban
>   `CourseEnrollment`). Corregido reescribiendo la query con `LEFT JOIN` explícitos sobre
>   `courseEnrollment`/`programEnrollment` antes del `WHERE`.
> - Test 129 (parcial, `CreditNote.reasonType=RETROACTIVE_SCHOLARSHIP`) queda diferido a
>   [[Fase 6.6 - Notas de crédito]], decisión explícita del dueño del producto — la rama
>   `invoice.status == PAID` de `ScholarshipService.grantForCourse/grantForProgram` no está
>   implementada todavía, el resto de la fase (`PENDING`/`OVERDUE`) sí.
>
> **Auditoría de dos rondas (agentes dedicados, spec + calidad de tests) sobre Fases 6.1-6.4** —
> hallazgos ya corregidos en PR #37, no específicos de esta fase: ver reconciliación de
> [[Fase 6.3 - Mora, suspensión y baja automática]] para el detalle completo de esa auditoría.

Depende de [[Fase 6.1 - Núcleo de facturación]], [[Fase 6.2 - Pagos y
allocations]] y [[Fase 6.3 - Mora, suspensión y baja automática]]. Agrega
`Scholarship` (beca de todo el año/ciclo, con vigencia propia) y la regla de
negocio de deuda global: ningún alumno con `Invoice OVERDUE` en cualquiera de
sus enrollments puede matricularse en nada nuevo hasta resolverla.

**Dependencia hacia adelante parcial**: la rama de `ScholarshipService.otorgarBeca`
que otorga una beca retroactiva sobre una `Invoice` ya `PAID` genera un
`CreditNote` — la entidad `CreditNote` nace recién en [[Fase 6.6 - Notas de
crédito]]. Implementar ambas fases juntas si el orden real de desarrollo lo
requiere, o dejar esa rama puntual (`invoice.status == PAID`) como pendiente
hasta que 6.6 esté lista — el resto de `otorgarBeca` (`PENDING`/`OVERDUE`) no
depende de nada de 6.6.

## Flujos de usuario (spec funcional)

**Flujo 9 — Becas y descuentos**: el Administrativo otorga una beca sobre
una carrera/curso puntual — siempre porcentaje o monto fijo, nunca una
mezcla ambigua, con o sin fecha de vencimiento. Se aplica sola a cada cuota
nueva que se genere, sin que el Administrativo tenga que acordarse. También
puede aplicar un descuento puntual sobre una cuota ya generada, que no se
repite en las siguientes — misma regla de "una de las dos, nunca ambas".

**Flujo 8.b — Reincorporación tras baja por falta de pago**: si un alumno
fue dado de baja automáticamente y quiere volver a cursar la misma carrera o
curso, primero hay que resolver la deuda vieja: el Administrativo (o el
Director, si es condonar) elige que el alumno pague lo que debía, o
condonarle esa deuda explícitamente (auditado quién y por qué). **Esta regla
no se limita a la carrera/curso del que se dio de baja — es general para
cualquier alta nueva**: ningún alumno con una cuota vencida sin pagar (en
cualquiera de sus carreras/cursos) puede darse de alta en algo nuevo hasta
resolverla.

### Reglas de negocio citadas en esta fase

- Una beca otorgada con vigencia retroactiva (aprobada en mayo, válida desde
  marzo) ajusta de inmediato las cuotas de ese período que todavía no se
  pagaron, y genera saldo a favor por la diferencia sobre las ya pagadas sin
  el beneficio.

### Criterios de aceptación (Dado/Cuando/Entonces, spec funcional)

- Beca del 100% sobre una cuota → nace saldada sin necesitar ningún pago.
- Alumno dado de baja por falta de pago paga toda su deuda vieja → se le
  permite reinscribirse. Si paga solo una parte → sigue sin poder hasta
  cubrir el total.
- Pedido de condonar deuda vieja por un Administrativo → se rechaza (exige
  Director). Autorizado por el Director → la deuda se da por saldada sin
  pago, queda registrado quién lo autorizó.
- Alumno con dos ciclos distintos de baja por falta de pago en la misma
  carrera → tiene que resolver la deuda de los dos ciclos, no solo el más
  reciente.
- Alumno con cuota vencida sin pagar en cualquiera de sus carreras/cursos
  intenta darse de alta en algo nuevo (relacionado o no) → se rechaza hasta
  que pague o el Director condone.
- Alumno con cuota vencida hace muy poco (todavía dentro de días de gracia)
  intenta darse de alta → se le permite — el bloqueo es para deuda ya
  vencida de verdad.
- Alumno reincorporado que tenía una beca en el ciclo viejo → esa beca no se
  traslada sola al ciclo nuevo, hay que otorgarla de nuevo si corresponde.
- Beca retroactiva sobre una cuota ya vencida y con recargo aplicado → el
  recargo ya aplicado no se recalcula, se suma la beca como un descuento más.

**Patrón de diseño usado**: `Scholarship` reutiliza el Value Object
polimórfico `MonetaryAdjustmentValue` (Fase 6.1) — mismo idioma "porcentaje o
monto fijo, nunca los dos" ya resuelto, sin mecanismo nuevo. `StudentDebtResolutionService`
es un **Domain Service**: coordina `Invoice`/`Student`/`ProgramEnrollmentService`/
`CourseEnrollmentService` para una regla (deuda global) que no pertenece a
una sola entidad.

## `Scholarship` (tabla `scholarship`)

```java
@Entity @Table(name = "scholarship")
public class Scholarship {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    @ManyToOne @JoinColumn(name = "course_enrollment_id") private CourseEnrollment courseEnrollment;   // exactamente una de las tres
    @ManyToOne @JoinColumn(name = "program_enrollment_id") private ProgramEnrollment programEnrollment;
    @ManyToOne @JoinColumn(name = "subscription_id") private Subscription subscription;   // null hasta Fase 6.10
    @Convert(converter = MonetaryAdjustmentValueConverter.class)
    @Column(name = "value", nullable = false, columnDefinition = "jsonb") private MonetaryAdjustmentValue value;   // mismo Value Object que InvoiceAdjustment (Fase 6.1)
    @Column(name = "reason", length = 500, nullable = false) private String reason;
    @Column(name = "valid_from", nullable = false) private LocalDate validFrom;
    @Column(name = "valid_until") private LocalDate validUntil;      // null = sin vencimiento
    @ManyToOne(optional = false) @JoinColumn(name = "granted_by_id", nullable = false) private Person grantedBy;
    @CreatedDate @Column(name = "granted_at", nullable = false, updatable = false) private LocalDateTime grantedAt;   // cuándo se otorgó de verdad, distinto de validFrom (que puede ser retroactivo)
}
```

**`InvoiceFactory.crear`** (Fase 6.1) se completa acá: al construir cada
`Invoice` nueva, consulta `scholarshipRepository.buscarVigente(billable,
period)` y, si existe, le agrega automáticamente el `InvoiceAdjustment(SCHOLARSHIP,
...)` correspondiente.
```
función crear(billable, feeType, period, dueDate):
    precio := priceRevisionRepository.resolverVigente(billable, feeType, period)
    invoice := new Invoice(billable, feeType, period, dueDate, baseAmount = precio, status = PENDING)
    becaActiva := scholarshipRepository.buscarVigente(billable, period)
    si becaActiva existe:
        invoice.aplicarAjuste(SCHOLARSHIP, becaActiva.value, becaActiva.reason, appliedBy = null)
    intentar: devolver invoiceRepository.saveAndFlush(invoice)
    capturar DataIntegrityViolationException: devolver null
```

**Monto fijo no se ajusta por inflación — comportamiento esperado, no bug**:
una `Scholarship(FixedAmount)` no se recalcula cuando sube el precio por un
`PriceRevision` nuevo, porque eso es la definición de "monto fijo". Si la
institución quiere que la beca acompañe los aumentos, tiene que otorgarla
como `PercentageAmount` — son dos herramientas distintas a propósito.

**Beca retroactiva** (`validFrom` en el pasado, ej. otorgada en mayo pero
válida desde marzo) — `ScholarshipService.otorgarBeca`:
```
función otorgarBeca(billable, request: CreateScholarshipRequest):
    scholarship := new Scholarship(billable, request.value, request.reason, request.validFrom, request.validUntil, grantedBy = actual)
    scholarshipRepository.save(scholarship)
    invoicesEnRango := invoiceRepository.findByBillableAndPeriodBetween(billable, request.validFrom, request.validUntil ?? hoy)
    para cada invoice en invoicesEnRango:
        si invoice.status in (PENDING, OVERDUE):
            invoice.aplicarAjuste(SCHOLARSHIP, request.value, request.reason, appliedBy = actual)   // efecto inmediato
        si invoice.status == PAID:
            diferenciaCobradaDeMás := request.value.resolve(invoice.baseAmount)
            si diferenciaCobradaDeMás > 0:
                // Depende de CreditNote — ver Fase 6.6.
                creditNote := new CreditNote(billable.getStudent(), diferenciaCobradaDeMás, reasonType = RETROACTIVE_SCHOLARSHIP,
                    reason = "Beca retroactiva sobre " + invoice, status = AVAILABLE, sourceInvoices = [invoice], createdBy = actual)
                creditNoteRepository.save(creditNote)
        // CANCELLED/WAIVED no se tocan — no hay nada que compensar sobre una cuota que ya no cuenta o que ya está saldada de otra forma
```

**Beca retroactiva sobre una cuota `OVERDUE` con recargo ya aplicado**: no se
recalcula ni se revierte el `InvoiceAdjustment(SURCHARGE)` ya aplicado — es
coherente con "nunca se recalcula retroactivamente lo ya generado". La beca
se agrega como un `InvoiceAdjustment(SCHOLARSHIP)` más, con su propio
`resolvedBase` snapshot; el neto resultante puede dar más bajo que si el
recargo se hubiera calculado con la beca ya aplicada desde el principio — eso
es aceptable: el recargo fue correcto en el momento en que se generó.

**Lock pesimista extendido**: otorgar un ajuste de beca (`Invoice.aplicarAjuste(...)`)
se envuelve en el mismo `findByIdForUpdate` que ya usa `PaymentService.registrarPago`
(Fase 6.2) — dos Administrativos otorgando un descuento a la misma cuota
tienen el mismo riesgo de carrera que dos pagos parciales simultáneos.

**Reincorporación no arrastra becas**: `reincorporar` (ver debajo) no copia
ninguna `Scholarship` del enrollment viejo al nuevo — una beca vive atada al
enrollment sobre el que se otorgó. Si corresponde mantener el beneficio, se
otorga una `Scholarship` nueva explícita.

## Deuda global — `StudentDebtResolutionService`

**Regla**: un alumno con **cualquier** `Invoice OVERDUE` en **cualquiera** de
sus enrollments (activos o dados de baja) no puede matricularse en nada
nuevo — otra carrera, otro curso, lo que sea — hasta que esa deuda se pague o
el Director la condone explícitamente. Nace como el caso de reincorporación
tras una baja por falta de pago, pero se generalizó a toda alta nueva.

```
función verificarSinDeuda(studentId):   // hook al inicio de ProgramEnrollmentService.matricular y CourseEnrollmentService.matricular, para TODA alta, no solo reincorporaciones
    tieneDeuda := invoiceRepository.existsByStudentAndStatus(studentId, OVERDUE)   // en cualquier enrollment del alumno, pasado o presente
    si tieneDeuda: lanzar StudentInDebtException(studentId)
```

El bloqueo dispara en `OVERDUE`, no en `PENDING` (una cuota recién generada,
todavía dentro del período de gracia, no es "no estar al día" — bloquear ahí
sería más estricto de lo pedido). **Pregunta abierta**: ¿el umbral correcto
es `OVERDUE` (cualquier mora) o recién `SUSPENDED` (mora sostenida)? Se
implementa con `OVERDUE` por ser la lectura literal de "no está al día" — ver
spec funcional para la pregunta abierta completa.

**Flujo de reincorporación** (pedido: "si un usuario con deuda se quiere dar
de alta, cómo saldamos la deuda pendiente"):
```
función reincorporar(studentId, programId o courseId, decisión: SALDAR | CONDONAR):
    enrollmentViejo := buscar el último enrollment WITHDRAWN_FOR_NONPAYMENT de ese student+program/course
    deudaVieja := invoiceRepository.findByBillableAndStatusIn(enrollmentViejo, [PENDING, OVERDUE])
    si decisión == SALDAR:
        exigir que se registre un pago (o varios) que cubra el saldo total de deudaVieja ANTES de permitir la nueva matriculación
        (mismo PaymentService.registrarPago de siempre, contra las Invoice del enrollment viejo — no se "resetean", se pagan como corresponde)
    si decisión == CONDONAR:
        para cada Invoice de deudaVieja: aplicar InvoiceAdjustment(WAIVE_DEBT, saldoPendienteActual, "Condonado en reincorporación", appliedBy = actual); status = WAIVED   // WAIVE_DEBT, no DISCOUNT — distingue condonación total auditada de un descuento parcial
        (decisión explícita del Administrativo/Director, queda auditado quién condonó y por qué — nunca automático)
    recién con deudaVieja en PAID o WAIVED para todas: permitir programEnrollmentService.matricular / courseEnrollmentService.matricular (sin cambios en esos métodos)
```

Si se intenta matricular sin pasar por este service (ej. llamando directo al
endpoint de matriculación existente) con `Invoice OVERDUE` en cualquiera de
sus enrollments: `StudentInDebtException` (409) — se agrega esta validación
al inicio de `ProgramEnrollmentService.matricular`/`CourseEnrollmentService.matricular`.

Autorización: `CONDONAR` exige `DIRECTOR`; `SALDAR` alcanza con `ADMINISTRATIVO`.

## Repositorios

- `ScholarshipRepository`: `findVigente(billableId, LocalDate)`.
- `InvoiceRepository` (agregado): `findByBillableAndPeriodBetween` (para
  `otorgarBeca` retroactiva), `findByBillableAndStatusIn` (deuda vieja de
  reincorporación), `existsByStudentAndStatus(studentId, OVERDUE)` (gate
  global de deuda).

## Excepciones nuevas

| Excepción | HTTP | Cuándo |
|---|---|---|
| `ScholarshipNotFoundException` | 404 | id de beca inexistente |
| `StudentInDebtException` | 409 | se intenta matricular (a lo que sea) a un alumno con `Invoice OVERDUE` en cualquiera de sus enrollments, sin pasar por `StudentDebtResolutionService` |

## DTOs

```java
public record CreateScholarshipRequest(
        MonetaryAdjustmentValueRequest value, @NotBlank String reason, @NotNull LocalDate validFrom, LocalDate validUntil) {}
public record ScholarshipResponse(
        Long id, String valueType, BigDecimal valueAmount, String reason, LocalDate validFrom, LocalDate validUntil,
        String grantedByName, LocalDateTime grantedAt) {}   // valueType "FIXED"|"PERCENTAGE", mismo patrón que MonetaryAdjustmentValueRequest
public record ReinstateEnrollmentRequest(@NotNull ReinstatementDecision decision) {}   // enum SALDAR|CONDONAR
```

## Endpoints y autorización

```
POST   /course-enrollments/{id}/scholarships     CreateScholarshipRequest -> 201  DIRECTOR (decisión 2026-09-03: solo el Director otorga becas — Administrativo solo registra pagos y emite dentro de las reglas ya definidas)
POST   /program-enrollments/{id}/scholarships    CreateScholarshipRequest -> 201  DIRECTOR
POST   /students/{id}/reenrollment/{programOrCourseId}   {decision: SALDAR|CONDONAR}  -> 200  ADMINISTRATIVO|DIRECTOR (SALDAR: registrar el pago es tarea de Administrativo; CONDONAR exige DIRECTOR por ser equivalente a un descuento/beca)
```

## Migración (fragmento de `V23` para esta fase)

```sql
create table scholarship (
    ...,
    value jsonb not null   -- mismo MonetaryAdjustmentValue que invoice_adjustment
);
alter table scholarship add column granted_at timestamp(6) not null;
```

## Tests

11. `becaParcialYBecaTotalAplicanCorrectamenteAlGenerarLaCuota` — `Scholarship(percentage=30%)` vigente → cada `Invoice` nueva nace con `InvoiceAdjustment(SCHOLARSHIP, -30%)`, `getAmountDue()` refleja el neto. `Scholarship(percentage=100%)` → la `Invoice` nace directo en `WAIVED`.
32 (implícito en decisión 32). `becaDeMontoFijoNoSeAjustaSolaPorUnAumentoDePrecio` — `Scholarship(FixedAmount($5.000))`; sube el precio del curso vía un `PriceRevision` nuevo → las cuotas nuevas siguen descontando exactamente $5.000, no un % actualizado — comportamiento esperado, no un bug.
44. `saldarCompletoHabilitaLaReMatriculación` — deuda vieja pagada por completo → `matricular` permitido.
45. `saldarParcialSigueBloqueando` — un pago que cubre solo parte de la deuda vieja → `matricular` sigue rechazando con `StudentInDebtException`.
46. `condonarConRolAdministrativoSeRechaza` — `POST /students/{id}/reenrollment/...` con `decision=CONDONAR` autenticado como `ADMINISTRATIVO` → 403.
47. `condonarConRolDirectorLiberaLaDeudaSinPago` — mismo request con `DIRECTOR` → `Invoice` viejas pasan a `WAIVED` vía `InvoiceAdjustment(WAIVE_DEBT, 100%)`, `matricular` permitido de inmediato.
48. `múltiplesCiclosViejosConDeudaDebenResolverseTodos` — alumno con dos ciclos `WITHDRAWN_FOR_NONPAYMENT` distintos del mismo `Program` — la reincorporación exige resolver la deuda de **ambos** ciclos, no solo del más reciente.
49. `bypassDirectoDelEndpointDeMatriculaciónSigueBloqueado` — llamar directo a `ProgramEnrollmentService.matricular` (sin pasar por `StudentDebtResolutionService`) con deuda vieja pendiente → 409, mismo resultado que yendo por la UI pensada para esto.
68. `becaDelCicloViejoNoSeArrastraAutomáticamenteAlReincorporar` — alumno con `Scholarship` activa en su enrollment `WITHDRAWN_FOR_NONPAYMENT`; al reincorporarlo, las cuotas nuevas **no** traen esa beca aplicada.
80. `becaOtorgadaDespuésDeQueLaCuotaYaExistíaDejaLaCuotaEnWaivedSiLlegaACero` — `Invoice PENDING` de $5.000 ya generada; se le otorga una `Scholarship`/ajuste manual del 100% después → transiciona sola a `WAIVED`.
81. `unaCuotaWaivedNuncaRecibeRecargoAunqueVenza` — `Invoice WAIVED` con `dueDate` ya pasada → el sweep de mora no la toca.
82. `becaDeMontoFijoNoSeAjustaSolaPorUnAumentoDePrecio` — ver arriba (duplicado del punto de decisión 32, listado dos veces en la spec original — un solo test cubre ambos).
129 (parcial). `creditNoteDeBajaAnticipadaNaceConReasonTypeCorrectoSinIntervenciónManual` — la mitad de `ScholarshipService.otorgarBeca` retroactiva (`reasonType=RETROACTIVE_SCHOLARSHIP`); test completo se ejecuta junto con Fase 6.6.
118. `alumnoConDeudaOverdueEnUnaCarreraNoPuedeMatricularseEnUnCursoDistinto` — alumno con `Invoice OVERDUE` en su `ProgramEnrollment` de Enfermería intenta matricularse en un `Course` corto de otra área, sin ninguna relación con la deuda → 409 `StudentInDebtException` — confirma que el bloqueo es global, no solo "misma carrera/curso".
119. `alumnoConCuotaPendienteDentroDeLaGraciaPuedeMatricularseEnOtraCosa` — `Invoice PENDING` (vencida pero todavía dentro de `gracePeriodDays`, aún no `OVERDUE`) → matriculación en algo nuevo se permite.
120. `saldarLaDeudaEnCualquierEnrollmentDesbloqueaAltasEnCualquierOtro` — mismo alumno del test 118 salda la deuda de Enfermería (no necesita ser en el enrollment que se está por crear) → la matriculación en el `Course` nuevo pasa a estar permitida.

## Verificación

- [x] Migración corre limpia (`V50`, ver reconciliación arriba).
- [x] `InvoiceFactory.construirParaCurso/construirParaCarrera` aplica
      automáticamente la beca vigente al nacer (`applyActiveScholarshipIfPresent`).
- [x] `StudentDebtResolutionService.verifyNoDebt` bloquea toda alta nueva (no
      solo reincorporación) con `Invoice OVERDUE` en cualquier enrollment del
      alumno — corregido el bug real de `existsByStudentIdAndStatus` (ver
      reconciliación) que hacía que esto no funcionara para `ProgramEnrollment`.
- [x] Tests 11 (`becaDelCienPorCientoHaceNacerLaInvoiceDirectamenteEnWaived`,
      `becaParcialDescuentaCorrectamenteDeCadaCuotaNueva`), 32/82
      (`becaDeMontoFijoNoSeAjustaSolaPorUnAumentoDePrecio`), 44-49, 68, 80
      (`unAjusteManualQueSaldaElTotalDejaLaInvoiceEnWaived`), 81
      (`unaCuotaWaivedNuncaRecibeRecargoAunqueVenza`) en verde.
- [ ] Test 129 (parcial, `CreditNote`) — diferido a Fase 6.6, ver reconciliación.
