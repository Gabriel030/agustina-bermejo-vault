---
proyecto: agustina-bermejo-app
tipo: spec técnica
estado: para implementar
---

Ver [[Spec funcional - Plan de pagos, cohortes y motor de facturación
recurrente]] para el flujo completo. **Desbloqueada (2026-08-28)** — todas
las preguntas de negocio quedaron resueltas y están reflejadas en el diseño
de abajo (2 cohortes por año, matrícula de la segunda al 50%, pago
anticipado igual para ambas, idempotencia del motor, corte de generación de
cuotas en baja/pausa sin tocar lo ya facturado). Depende de [[Spec técnica -
Backend, modelo de precios, mora y becas]] (Fase 1, ya implementada) y
coordina un cambio de contrato sobre [[Spec técnica - Detalle de
carrera-curso e inscripción con pago]] (Épica 7 Fase 3, PR #26 ya mergeado
— agrega `cohortId` a `solicitar()`).

# Spec técnica — Plan de pagos, cohortes y motor de facturación recurrente

## Contexto verificado

- `Program` (`entity/Program.java`) hoy tiene `totalYears` (ya sirve para
  "carrera de 3 años") y `admissionStart`/`admissionEnd` — una sola ventana
  de admisión por carrera, no por cohorte. No tiene ningún campo de
  "comienzo de cursada" ni de "cuotas por año".
- `ProgramEnrollmentService.validarVentanaDeAdmision(Program)` (extraído en
  el fix de [PR #26](https://github.com/Gabriel030/agustina-bermejo-app/pull/26))
  valida `admissionStart/admissionEnd` desde dos puntos de entrada
  (`matricular()` y `ProgramEnrollmentApplicationService.solicitarConPago`)
  — es el método que hay que adaptar cuando `admissionStart/admissionEnd`
  deje de ser un campo de `Program` y pase a ser un campo de `ProgramCohort`.
- `Term` (`entity/Term.java`: `year`, `startDate`, `endDate`,
  `enrollmentStart/End`) ya modela "año lectivo" a nivel institucional, pero
  **no pertenece a una carrera puntual** — lo usa `SubjectSection`
  (`entity/SubjectSection.java:43`), y una `SubjectSection` es compartida
  entre TODAS las carreras que tengan ese `Subject` en su plan
  (`ProgramSubject`, ver comentario en `SubjectSection.java:11-19`: "un
  Subject puede estar en el plan de varias Program distintas... una única
  SubjectSection admite alumnos de cualquiera de ellas"). **Conclusión
  importante**: la estructura académica real (qué materia se cursa en qué
  Term) es completamente independiente de a qué "cohorte de admisión" se
  anotó un alumno — un alumno de la cohorte marzo y uno de la cohorte agosto
  del mismo año pueden terminar cursando la misma `SubjectSection` en el
  mismo `Term` sin ningún conflicto. Esto significa que **la cohorte que
  pide esta fase es un concepto puramente administrativo/de facturación**,
  no un concepto académico — no hay que forzarlo a integrarse con
  `Term`/`SubjectSection`, sería acoplar dos cosas que en el dominio real
  son independientes.
- `Course` (`entity/Course.java:29-46`) sí tiene `term` (FK) +
  `registrationStart/registrationEnd` propios — su "cohorte" ya está
  resuelta de forma distinta (un curso corto matricula todas sus materias de
  una, decisión 15 ya documentada en `CourseEnrollmentService`) — no hace
  falta tocarlo, confirmado alcance de la spec funcional (cursos sin
  cohortes múltiples).
- `FeeSchedule` (`entity/FeeSchedule.java`, Épica 8 Fase 1, implementada)
  modela "precio vigente desde una fecha" — no tiene ningún campo de
  cantidad de cuotas. Queda como está, esta fase no lo toca (el plan de
  pagos, "cuántas cuotas hay", es un dato distinto de "cuánto vale cada
  una").
- `Invoice` (`entity/Invoice.java`) hoy solo referencia `student` — **no
  tiene ningún FK a `ProgramEnrollment`/`CourseEnrollment`**, solo un
  `concept` de texto libre. Sin ese vínculo, no hay forma de saber
  programáticamente "esta factura es la cuota 4 de 10 de la matriculación
  X" — es el gap central que esta fase tiene que cerrar para poder generar
  facturas de forma trazable.
- `PaymentService.registrarPago(invoiceId, ...)` y
  `PaymentReceiptService.subir(invoiceId, ...)` ya exigen apuntar a un
  `invoiceId` concreto — la reconciliación pago↔factura puntual ya
  funciona, no se toca.
- Confirmado con `grep -rn "@Scheduled\|@EnableScheduling"` sobre todo
  `backend/src/main/java`: cero resultados. No hay scheduling en el
  proyecto — se agrega `@EnableScheduling` por primera vez.

## Decisiones tomadas

1. **La cohorte es una entidad nueva, `ProgramCohort`, y es puramente
   administrativa** — no se integra con `Term`/`SubjectSection` (ver
   Contexto verificado). Reemplaza el rol de `Program.admissionStart/
   admissionEnd` (esos dos campos se eliminan de `Program`, pasan a vivir
   en `ProgramCohort`, una fila por cohorte). Motivo: forzar la cohorte
   dentro de la estructura académica acoplaría dos conceptos que en el
   dominio real son independientes (a qué cohorte de facturación pertenece
   un alumno no determina ni es determinado por en qué `SubjectSection`
   cursa cada materia).
2. **"Cuotas por año lectivo" vive en `Program`, no en `ProgramCohort`** —
   es parte del plan de pagos general de la carrera (junto a `totalYears`,
   ya existente), no varía cohorte a cohorte del mismo `Program`. Total de
   cuotas de un alumno = `totalYears × cuotasPorAnioLectivo` (campo nuevo).
3. **`Invoice` gana un vínculo real a la matriculación** —
   `programEnrollment`/`courseEnrollment` (FK, exactamente uno de los dos
   cuando la factura es de cuota/matrícula de un plan; ambos null para
   facturación ad-hoc vía `InvoiceService.crear`, que sigue existiendo sin
   cambios) + `installmentNumber`/`totalInstallments` (Integer, null para
   matrícula — la matrícula no es "cuota N de M"). Es lo que permite al
   motor preguntar "¿ya generé la cuota 4 de esta matriculación?" y a
   cualquier pantalla mostrar "Cuota 4 de 10" en vez de un concepto de texto
   plano sin trazabilidad.
4. **Idempotencia del motor vía constraint único, no vía lock/cola** —
   `uk_invoice_enrollment_installment` sobre
   (`program_enrollment_id`, `installment_number`) y equivalente para curso:
   si el motor corre dos veces el mismo mes (reintento manual tras una
   falla a mitad de camino), el segundo intento simplemente no reinserta lo
   que ya existe (skip silencioso, no error) — resuelve la pregunta abierta
   de la spec funcional ("qué pasa si falla a mitad") con el mecanismo más
   simple posible: cualquier reintento es seguro por diseño, sin necesitar
   una tabla de control de corridas ni un job-lock distribuido.
5. **Cada `ProgramCohort` guarda su `ordenEnAnio` (1 o 2), no se infiere por
   fecha** — aunque en la práctica "orden 1" siempre va a ser la de marzo y
   "orden 2" la de agosto, guardarlo explícito (en vez de comparar meses en
   tiempo de ejecución) deja el dato auditable y evita un cálculo implícito
   frágil si algún año la institución corriera las fechas. Es lo que usa la
   regla de "matrícula al 50% para la cohorte 2" (decisión 6) para saber
   cuál es cuál sin adivinar.
6. **La matrícula de la cohorte con `ordenEnAnio = 2` es siempre el 50% del
   monto vigente de `FeeSchedule` (concepto `MATRICULA`) de esa carrera** —
   cálculo automático, no un `FeeSchedule` separado por cohorte (evitaría
   que alguien actualice el precio de la carrera y se olvide de actualizar
   también el de la segunda cohorte). Vive como un método nuevo en
   `PricingCalculator` (Fase 1, clase pura sin `@Service` — mismo criterio
   que ya justifica esa clase): `calcularMontoMatricula(BigDecimal
   montoBase, ProgramCohort cohort)` devuelve `montoBase` si
   `ordenEnAnio == 1`, `montoBase.divide(2)` si `ordenEnAnio == 2`. Se
   aplica ANTES de sumar descuentos/promociones (que siguen calculándose
   sobre el monto ya prorrateado, mismo orden que hoy).
7. **El motor corre una vez por día, no exactamente "el 1° a las 00:00"** —
   `@Scheduled(cron = "0 0 3 * * *")` (todos los días a las 3am) que
   pregunta, por cada matriculación activa, "¿corresponde generar una cuota
   para HOY según su plan?" en vez de un cron mensual rígido — más robusto
   ante un backend caído justo la noche del día 1 (al otro día igual detecta
   que corresponde generar la cuota atrasada), y la idempotencia (decisión
   4) hace que correr de más no genere duplicados.
8. **El motor solo considera matriculaciones en `ENROLLED`** — ni `PAUSED`
   ni `WITHDRAWN` reciben cuotas nuevas. Resuelve la pregunta de negocio
   "baja/pausa a mitad de año": corta la generación FUTURA apenas cambia el
   status (el motor simplemente no la incluye en su próxima corrida — no
   hace falta ningún evento ni lógica de cancelación explícita), y no toca
   ninguna `Invoice` ya generada antes del cambio de status (siguen
   `PENDING` con su `dueDate` como estaban — el alumno las sigue debiendo,
   el cálculo de mora de Fase 1 sigue corriendo sobre ellas igual que sobre
   cualquier otra factura vencida impaga). Deliberadamente NO se prorratea
   la cuota del mes de la baja (a diferencia de la matrícula de la cohorte
   de agosto, decisión 6) — son casos de negocio distintos.

## Patrones de implementación

- **Value Object / cálculo puro** (`InstallmentScheduleCalculator`, clase
  sin `@Service`, mismo criterio que `PricingCalculator`/`LateFeeCalculator`
  de Fase 1 — sin dependencias de Spring, fácil de testear con JUnit puro):
  dado un `Program`/`Course`, su plan de pagos, y una fecha, calcula qué
  número de cuota (si alguno) corresponde a ese mes, y si el plan ya se
  agotó. Encapsula toda la aritmética de "años × cuotas por año" en un solo
  lugar, sin desparramarla en el service.
- **Template Method** (implícito en el motor): la generación de cuotas de
  carrera y de curso comparten el mismo esqueleto (por cada matriculación
  activa → calcular si corresponde cuota → generar si no existe ya) pero
  difieren en el cálculo del plan (`Program` con años×cuotas/año vs.
  `Course` con cuotas totales fijas) — se modela como dos métodos
  concretos de `RecurringBillingService` que comparten el helper de
  idempotencia, no una jerarquía de clases (la diferencia es de datos, no
  de comportamiento polimórfico real — una jerarquía sería sobre-diseño acá).

## Diseño técnico

### Entidad nueva: `ProgramCohort`

```java
@Entity
@Table(name = "program_cohort")
class ProgramCohort {
    Long id;
    Long version;
    Program program;               // FK
    String label;                  // ej. "Marzo 2026" — solo display
    Integer ordenEnAnio;           // 1 o 2 — de cuál de las 2 cohortes del año se trata (decisión 5)
    LocalDateTime admissionStart;
    LocalDateTime admissionEnd;
    LocalDate cursadaStart;        // 1er día de cursada real — ancla del plan de cuotas
}
```

Constraint único `(program_id, cursada_start)` sobre el año calendario de
`cursadaStart` (o más simple: `(program_id, cursada_start)` a secas, dado
que dos cohortes de la misma carrera nunca deberían compartir fecha de
inicio) — evita cargar la misma cohorte duplicada por error. La regla de
"exactamente 2 por año" (una por `ordenEnAnio`) se valida en el service, no
en un CHECK de base — mismo criterio que el resto de validaciones de
negocio del proyecto (ver `FeeScheduleService`, Fase 1).

### Cambios en entidades existentes

- `Program`: se eliminan `admissionStart`/`admissionEnd` (migran a
  `ProgramCohort`), se agrega `cuotasPorAnioLectivo` (Integer).
- `ProgramEnrollmentApplication`/`ProgramEnrollment`: agregan
  `programCohort` (FK, `nullable=false` para filas nuevas — ver migración
  de datos existentes más abajo).
- `Invoice`: agrega `programEnrollment` (FK nullable), `courseEnrollment`
  (FK nullable), `installmentNumber` (Integer nullable),
  `totalInstallments` (Integer nullable). Constraint XOR igual que ya usa
  `InvalidPricingTargetException` en otras entidades de Fase 1.

### Migración de datos

`Program.admissionStart/admissionEnd` ya tiene datos reales (toda carrera
creada hasta ahora). La migración tiene que, para cada `Program` con esos
campos no nulos, crear una `ProgramCohort` con esos mismos valores como
cohorte única (label genérico, `cursadaStart` = `admissionStart` como
aproximación razonable a falta de otro dato) — y solo después dropear las
columnas viejas de `Program`. **Este paso necesita confirmación del usuario
antes de escribirse** (qué `cursadaStart` asumir para las cohortes
migradas no es una decisión técnica, es una decisión de negocio sobre datos
reales existentes).

### Servicio nuevo: `RecurringBillingService`

```java
@Service
class RecurringBillingService {
    @Scheduled(cron = "0 0 3 * * *")
    void generarCuotasDelDia() { ... }

    // package-private, testeable sin esperar al cron
    void generarCuotasDeCarreras(LocalDate hoy) { ... }
    void generarCuotasDeCursos(LocalDate hoy) { ... }
}
```

Reusa `InvoiceService.crearDesdeFeeSchedule` para el cálculo de monto
(descuentos/promociones vigentes ya se aplican solos, sin tocar esa lógica
de Fase 1) — pero esa firma necesita conocer la `ProgramCohort` para poder
aplicar `PricingCalculator.calcularMontoMatricula` (decisión 6) cuando el
concepto es `MATRICULA`; `crearDesdeFeeSchedule` gana un parámetro
`ProgramCohort cohort` (nullable — null para cuota mensual y para
facturación de curso, que no tiene cohortes). El motor agrega además el
vínculo a la matriculación y el número de cuota antes de guardar.

### Endpoints nuevos/modificados

- `PricingController` (Fase 1, ya existe): agrega CRUD de `ProgramCohort`
  bajo el mismo `@PreAuthorize("hasRole('DIRECTOR')")` que el resto de
  precios/mora.
- `ProgramEnrollmentApplicationController.solicitar` (Épica 7 Fase 3):
  necesita un parámetro nuevo `cohortId` — **cambio de contrato sobre un
  endpoint recién mergeado en PR #26**, a coordinar como parte de la
  implementación de esta fase, no antes.
- **`POST /billing/run`** (nuevo, `@PreAuthorize("hasRole('ADMINISTRATIVO')
  or hasRole('DIRECTOR')")`): dispara manualmente
  `RecurringBillingService.generarCuotasDelDia()` — el mismo método que
  llama el cron, sin lógica duplicada. Existe para el caso real que
  preocupa al usuario: si el backend estuvo caído la noche del corte
  mensual (o cualquier corrida diaria), Administración no tiene que
  esperar al día siguiente ni tocar la base a mano — dispara la corrida de
  recupero ahora mismo. Es seguro llamarlo las veces que haga falta:
  hereda la idempotencia de decisión 4 (constraint único), así que correrlo
  "por las dudas" nunca duplica una factura ya generada por el cron.

## Observabilidad

Cada corrida del motor loguea en `INFO`: cuántas matriculaciones activas
revisó, cuántas facturas generó, cuántas saltó por ya existir (idempotencia)
o por estar fuera del rango del plan — para que alguien de soporte pueda
confirmar sin leer la base si el motor corrió anoche y qué hizo. Un error al
generar la cuota de UN alumno no debe frenar la corrida completa (try/catch
por matriculación, log en `ERROR` con el id de la matriculación afectada) —
un dato mal cargado de un alumno no puede bloquear la facturación de todos
los demás.

## Tests

- **`InstallmentScheduleCalculatorTest`** (JUnit puro, sin Spring): dado un
  plan de 3 años × 10 cuotas/año y una `cursadaStart`, calcular
  correctamente qué cuota corresponde a cada mes, que devuelva "ninguna"
  antes del inicio y después de agotado el plan.
- **`PricingCalculatorTest`** (extensión de la clase ya existente, Fase 1):
  `calcularMontoMatricula` devuelve el monto completo para `ordenEnAnio =
  1` y la mitad exacta (con redondeo documentado, ej. `RoundingMode.HALF_UP`
  a 2 decimales) para `ordenEnAnio = 2`.
- **`RecurringBillingServiceTest`** (`AbstractIntegrationTest`): genera la
  cuota correcta para una matriculación activa dentro del plan; no genera
  nada para una matriculación cuya cohorte todavía no arrancó a cursar; no
  duplica si se corre dos veces el mismo día (idempotencia); no genera más
  allá del total de cuotas del plan; no genera nada para una matriculación
  `WITHDRAWN`/`PAUSED`, y las facturas ya generadas antes de la baja quedan
  intactas (no se cancelan ni se prorratean).
- **Karate**: ciclo completo — Director crea `ProgramCohort`, alumno se
  inscribe a ella, se dispara el motor manualmente (exponer un endpoint de
  testing/staff para forzar la corrida, o correrlo vía el mismo mecanismo
  que ya usa el proyecto para verificación manual — a definir al
  implementar) y se verifica la factura generada.

## Alcance explícito

**Entra**: `ProgramCohort`, plan de pagos en `Program` (cuotas por año),
vínculo `Invoice`↔matriculación con número de cuota, motor recurrente con
idempotencia por constraint único.

**No entra**: cohortes múltiples para cursos, pantalla de configuración del
plan de pagos (puede resolverse extendiendo el formulario de precios de
Fase 1, decisión de la fase de frontend correspondiente).

## Verificación

- `./mvnw test` en verde incluyendo los tests nuevos (`InstallmentSchedule
  CalculatorTest`, extensión de `PricingCalculatorTest`,
  `RecurringBillingServiceTest`).
- Karate del ciclo completo: Director crea `ProgramCohort` (orden 1 y 2),
  alumno se inscribe a cada una, se verifica que la matrícula de la cohorte
  2 sale al 50%, se dispara el motor manualmente y se verifican las
  facturas generadas con su número de cuota correcto.
- Verificación manual: el motor no duplica facturas al correr dos veces
  seguidas sobre la misma base; una matriculación dada de baja deja de
  recibir cuotas nuevas sin que se toque ninguna factura ya generada.
