---
proyecto: agustina-bermejo-app
tipo: spec por feature
fase: 6.7
estado: para implementar
---

# Fase 6.7 — Conceptos ad-hoc

[[Plan de implementación - Facturación y cobranzas|↑ Volver al plan]]

Depende de [[Fase 6.1 - Núcleo de facturación]] (`Invoice`, `FeeType`).
Agrega el camino de alta manual para conceptos puntuales y esporádicos —
derecho de examen, recursada de una materia, emisión de título, trámites
administrativos varios — que no están atados a la plantilla anual ni a la
duración del curso. Hallazgo real: una institución educativa real cobra estos
conceptos de forma puntual, no mensual — forzarlos dentro de
`TUITION`/`ENROLLMENT_FEE` rompería la semántica de "una cuota por mes de
cursada".

## Flujo de usuario (spec funcional)

**Flujo 17 — Cobro de conceptos puntuales fuera del plan de cuotas**:
además de la cuota mensual y la matrícula, la institución cobra cosas que no
siguen ningún calendario fijo: derecho de examen, recargo por recursar una
materia, emisión de título/diploma, o un trámite administrativo. El
Administrativo tiene que poder cargar cualquiera de estos sobre un alumno en
el momento que corresponde, sin que interfiera ni desordene el plan de
cuotas mensual de su carrera o curso.

### Criterios de aceptación (Dado/Cuando/Entonces, spec funcional)

- Administrativo necesita cobrar un derecho de examen, recursada, título o
  trámite → puede cargarlo como cobro puntual sin afectar el plan de cuotas
  normal del alumno.
- Dos conceptos puntuales del mismo tipo en el mismo mes para el mismo
  alumno (ej. dos exámenes) → los dos se pueden cobrar sin ningún conflicto.
- Un derecho de examen o recursada se cobra a un alumno → puede quedar
  asociado a la materia o mesa de examen puntual, no solo un monto suelto
  con descripción de texto libre.

**Patrón de diseño usado**: **Factory**, mismo patrón que `InvoiceFactory.crear`
(Fase 6.1) — `crearAdHoc` es un segundo método de fábrica sobre el mismo
`InvoiceFactory`, con sus propias invariantes de nacimiento (sin
`PriceRevision` que resolver, monto a mano), en vez de una clase nueva
paralela.

## `FeeType` — valores ad-hoc (completa el enum de Fase 6.1)

```java
public enum FeeType {
    TUITION, ENROLLMENT_FEE, SUBSCRIPTION_FEE,   // recurrentes (Fase 6.1)
    EXAM_RIGHT, RETAKEN_SUBJECT_FEE, DEGREE_ISSUANCE, ADMINISTRATIVE_FEE   // ad-hoc, catálogo abierto a más
}
```

`EXAM_RIGHT` (derecho de examen), `RETAKEN_SUBJECT_FEE` (recursado de una
materia puntual), `DEGREE_ISSUANCE` (emisión de título/diploma),
`ADMINISTRATIVE_FEE` (trámites administrativos varios).

## `Invoice` — dos FK opcionales (completa la entidad de Fase 6.1)

Las columnas `subject_id`/`exam_board_registration_id` ya nacieron en la
migración de Fase 6.1 (declaradas desde el arranque de la tabla); esta fase
es la que efectivamente las usa:

```java
@ManyToOne @JoinColumn(name = "subject_id") private Subject subject;
@ManyToOne @JoinColumn(name = "exam_board_registration_id") private ExamBoardRegistration examBoardRegistration;
```

Ambas nullable, sin `CHECK` de exclusividad porque un `EXAM_RIGHT`
naturalmente referencia ambas — la materia y la mesa de examen puntual —
mientras que `TUITION`/`ENROLLMENT_FEE`/`SUBSCRIPTION_FEE` nunca las usan.
Sin esto, un derecho de examen quedaba como un monto suelto sin poder
responder "¿de qué materia es este cobro?" sin repetirlo en la `description`
de texto libre. Ambos campos son opcionales incluso para
`EXAM_RIGHT`/`RETAKEN_SUBJECT_FEE`: el Administrativo puede cargarlos sin ese
contexto si el caso no lo tiene (ej. una recursada informal sin mesa de
examen todavía asociada).

## `InvoiceFactory.crearAdHoc`

```
función crearAdHoc(billable: BillableEnrollment, feeType: EXAM_RIGHT|RETAKEN_SUBJECT_FEE|DEGREE_ISSUANCE|ADMINISTRATIVE_FEE,
                    amount, dueDate, description, subjectId?, examBoardRegistrationId?):
    invoice := new Invoice(billable, feeType, period = YearMonth.from(dueDate), dueDate, baseAmount = amount, status = PENDING,
        subject = subjectId != null ? subjectRepository.findOrThrow(subjectId) : null,
        examBoardRegistration = examBoardRegistrationId != null ? examBoardRegistrationRepository.findOrThrow(examBoardRegistrationId) : null)
    devolver invoiceRepository.save(invoice)   // sin resolver PriceRevision — el monto lo define el Administrativo a mano
```

No pasa por `InvoiceGenerationService` (Fase 6.1) — el Administrativo carga
monto y fecha de vencimiento a mano, sin `PriceRevision` mensual que
resolver. No cuenta contra el unique constraint de recurrentes (ver debajo).

## Acotar `uk_invoice_billable_period` a los `FeeType` recurrentes

**Corrige el índice creado en Fase 6.1**: el unique de no-duplicación
(`(course_enrollment_id, program_enrollment_id, subscription_id, fee_type,
period)`) solo tiene sentido para los 3 `FeeType` recurrentes de la
plantilla — los conceptos ad-hoc de esta fase pueden repetirse varias veces
en el mismo mes para el mismo alumno (dos exámenes en el mismo mes, por
ejemplo), así que la regla "un concepto por mes" no debe alcanzarlos.

```sql
-- Reemplaza el índice creado en Fase 6.1 (sin la cláusula WHERE) por esta versión acotada.
drop index if exists uk_invoice_billable_period;
create unique index uk_invoice_billable_period on invoice
    (course_enrollment_id, program_enrollment_id, subscription_id, fee_type, period)
    where fee_type in ('TUITION', 'ENROLLMENT_FEE', 'SUBSCRIPTION_FEE');
```

Si el orden real de implementación permite crear el índice ya acotado desde
Fase 6.1 (por ejemplo, si 6.1 y 6.7 se implementan en la misma sesión de
trabajo), no hace falta el `DROP`/`CREATE` — crear directo la versión con
`WHERE`. El `DROP`/`CREATE` de arriba solo es necesario si Fase 6.1 ya corrió
en producción con la versión sin acotar.

## DTOs

```java
public record CreateAdHocInvoiceRequest(
        @NotNull FeeType feeType, @NotNull BigDecimal amount, @NotNull LocalDate dueDate, @NotBlank String description,
        Long subjectId, Long examBoardRegistrationId) {}   // subjectId/examBoardRegistrationId opcionales
```

## Endpoints y autorización

```
POST   /course-enrollments/{id}/invoices/ad-hoc  CreateAdHocInvoiceRequest  -> 201  ADMINISTRATIVO
POST   /program-enrollments/{id}/invoices/ad-hoc CreateAdHocInvoiceRequest  -> 201  ADMINISTRATIVO
```

## Tests

76. `administrativoCobraDerechoDeExamenSinAfectarLaPlantillaAnual` — `POST /program-enrollments/{id}/invoices/ad-hoc` con `feeType=EXAM_RIGHT` → se crea 1 `Invoice` puntual; verificar que no interfiere con el conteo de `TUITION`/`ENROLLMENT_FEE` de la plantilla anual.
77. `dosDerechosDeExamenEnElMismoMesNoChocanConElUniqueConstraint` — dos `Invoice(EXAM_RIGHT)` distintas para el mismo alumno en el mismo mes (dos materias distintas) → ambas se crean sin problema, el índice único parcial no las alcanza por no ser un `FeeType` recurrente.
78. `altaAdHocSoloDisponibleParaAdministrativo` — intentar `POST .../invoices/ad-hoc` como `Alumno` o `Preceptor` → 403.

## Verificación

- [ ] El índice `uk_invoice_billable_period` acotado corre limpio y permite
      dos `Invoice(EXAM_RIGHT)` del mismo alumno en el mismo mes.
- [ ] `crearAdHoc` no consulta `PriceRevisionRepository` en ningún caso —
      el monto siempre lo define el Administrativo.
- [ ] Tests 76, 77, 78 en verde.
