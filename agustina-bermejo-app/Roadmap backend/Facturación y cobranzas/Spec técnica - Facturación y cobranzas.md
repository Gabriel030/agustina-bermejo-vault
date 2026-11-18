---
proyecto: agustina-bermejo-app
tipo: spec técnica
estado: para implementar
rama base: develop (Fases 1-4 ya mergeadas)
---

# Spec técnica — Facturación y cobranzas (Fase 6)

Ver [[Spec funcional - Facturación y cobranzas]] para el detalle de negocio. **Este documento es solo diseño — todavía no se implementó nada de lo que describe.** Escrito para que lo tome un agente o desarrollador que no participó de la conversación de diseño: todas las decisiones están explicadas con su motivo, y cada pieza técnica nombra el archivo/paquete exacto donde va.

**Nota de procedencia**: esta versión incorpora los hallazgos de tres rondas de auditoría técnica externa (2026-09-03, revisadas por el dueño del producto) sobre la versión anterior de esta spec. La mayoría de los hallazgos se adoptaron tal cual; en varios puntos puntuales se adoptó el problema señalado pero con una solución distinta a la propuesta, o se rechazó explícitamente con justificación — buscar "desviación" o "Rechazo" en el documento para encontrar esos casos.

## Índice

> 🔷 **Migración a specs por feature completa.** Todo el contenido técnico ejecutable de este documento (entidades, Value Objects, servicios de dominio, repositorios, excepciones, DTOs, endpoints, migraciones DDL y los 131 tests) está marcado `🔷 [MIGRADO → Fase 6.X]` y replicado en los 12 documentos de [[Plan de implementación - Facturación y cobranzas]] (`Fase 6.0` a `Fase 6.11`). Lo que NO se migró a ninguna fase — y sigue viviendo solo acá, a propósito — es contenido narrativo/de diseño: la lista completa de decisiones 1-75 con su motivo, "Patrones de implementación", "Consistencia y manejo de fallos", "Brainstorming", "Alcance explícito" y "Verificación". Un agente que va a **implementar** una fase puntual debe leer solo el documento de esa fase; este documento sigue siendo la referencia para entender **por qué** se diseñó así.

> Nota: los links de este índice usan la sintaxis nativa de Obsidian (`[[#Encabezado]]`) para saltar a secciones de esta misma nota — los links markdown estilo `#ancla-en-minúsculas` no los resuelve Obsidian de forma confiable, sobre todo con tildes.

- **[[#Contexto verificado]]** — qué se confirmó leyendo el código real antes de diseñar.
- **[[#Decisiones tomadas]]** — 1-24: diseño original · 25-39: auditoría ronda 1 · 40-49: auditoría ronda 2 · 50-58: auditoría ronda 3 (tabla resumen al principio de esa subsección) · 59-64: `Promotion`, deuda global, desglose de pago, beneficio perdido.
- **[[#Patrones de implementación]]**
- **[[#Diseño técnico]]** — ver diagrama de entidades justo debajo del título.
  - 1-21: enums, cada entidad (`PriceRevision`, `Invoice`, `MonetaryAdjustmentValue`, `CreditNote`, `IncomingWebhookLog`, `BatchExecutionLog`, `BillingDailySnapshot`, `SubscriptionTier`, `Promotion`, etc.), servicios de dominio, repositorios, excepciones, DTOs, endpoints, migraciones.
  - **Buscar una entidad puntual**: el número de sección coincide con el orden de la tabla del diagrama ER de abajo.
- **[[#Observabilidad]]** — logging, `BatchExecutionLog`, métricas, `BillingDailySnapshot`, SLO/alertas, multi-nodo, PII.
- **[[#Máquinas de estado (formalización, auditoría ronda 3 — T08)]]** — tablas de transición de `Invoice`/`Payment`/`FiscalInvoice`.
- **[[#Tests]]** — 1-23: suite base · 24-70: auditoría ronda 1 (por punto) · 71-87: ronda 2 · 88-95: ronda 2 (continuación) · 96-107: ronda 3 · 108-117: `Promotion` · 118-123: deuda global/desglose/beneficio perdido.
- **[[#Consistencia y manejo de fallos]]** — por qué no hace falta un SAGA.
- **[[#Brainstorming — casos borde, colisiones de estado e inconsistencias]]**
- **[[#Reporting]]** — todos los endpoints de consulta/reportes en un solo lugar.
- **[[#Alcance explícito]]** — qué entra, qué no, checklist de salida a producción fiscal, cobertura de las 3 auditorías.
- **[[#Verificación (cuando se implemente)]]**


## Contexto verificado

[[#Índice|↑ Volver al índice]]

Verificado leyendo el código real de `develop`, no asumido:

> **Aclaración de nombres**: el `Invoice` que se menciona en el primer punto de abajo es el sistema **viejo** de Fase 4 (texto libre, sin relación con cuotas), que se **elimina por completo**. El `Invoice` que usa el resto de esta spec de acá en más es un concepto **nuevo y distinto** — se llamaba `Installment` en las rondas anteriores de esta spec, y se renombró a `Invoice` para alinear con la convención estándar del rubro (Stripe, Mercado Pago, etc.: `Invoice` = documento periódico de cobro; "installment"/cuotas = financiación en el medio de pago, no el documento en sí — ver decisión 65). No hay colisión real en la base de datos: el `Invoice` viejo se dropea en `V22` antes de que `V23` cree la tabla `invoice` nueva, con un esquema completamente distinto.

- **`Invoice`/`Payment`/`PaymentStanding` ya existen** (`entity/Invoice.java`, `entity/Payment.java`, `entity/PaymentStanding.java`, `service/InvoiceService.java`, `service/PaymentService.java`, `controller/InvoiceController.java`, `controller/MeInvoiceController.java`) — implementados y mergeados como Fase 4 (ver [[Spec - Procesos administrativos y financieros]], decisiones 1-4 y 17). **El dueño del producto confirmó que no se está usando y que no está bien diseñado para lo que hace falta ahora — se elimina por completo** (entidades, tablas, controllers, services, DTOs, excepciones y tests asociados), no se extiende ni se migra dato alguno. El resto de esa spec vieja (`GraduationRequest`, `DirectorApprovalRequest`, `TermEnrollmentOverride`, constancias en PDF) **no se toca** — son features independientes, ya en uso, sin relación con facturación.
- **`Course.java`** (`entity/Course.java`) ya tiene `price` (`BigDecimal`) y `durationMonths` (`Integer`) — se reutilizan tal cual para derivar el plan de cuotas de un curso corto.
- **`Program.java`** (`entity/Program.java`) ya tiene `price` y `totalYears`, pero no tiene ningún campo de cuotas/matrículas por año — se agrega la plantilla anual (`ProgramYearBillingTemplate`) como entidad nueva, sin tocar `Program`.
- **`Term.java`** (`entity/Term.java`) ya tiene `startDate`/`endDate` reales (año calendario) — se reutiliza como el año al que se asocia cada `ProgramYearBillingTemplate`, sin agregarle nada.
- **`CourseEnrollment.java`** y **`ProgramEnrollment.java`** son entidades hermanas sin superclase común, ambas con `@ManyToOne Student` y su propio enum de estado académico (`EnrollmentStatus`, `ProgramEnrollmentStatus`). Ninguna de las dos sabe hoy nada de facturación.
- **`ProgramEnrollmentService.darDeBaja(Long id)`** (`service/ProgramEnrollmentService.java:103-113`) ya valida `ENROLLED`/`PAUSED` y setea `WITHDRAWN`, lanzando `CannotWithdrawException` si no corresponde. **Se reutiliza tal cual** para la baja automática por falta de pago — no se duplica la lógica de transición.
- **`CourseEnrollmentService.darDeBaja(Long id)`** (`service/CourseEnrollmentService.java:184-208`) ídem para `Course`, con cascada a `CourseSubjectSectionEnrollment`. Se reutiliza igual.
- **`CurrentPersonService.resolveCurrentPerson()`** (`service/CurrentPersonService.java`) es el mecanismo ya establecido para resolver quién registra un pago/beca desde el JWT — se reutiliza sin cambios.
- **Última migración**: `V21__billing_certificates_graduation.sql`. Esta spec agrega `V22` (elimina lo viejo de facturación) y `V23` (crea todo lo nuevo) — separadas para que el DROP quede auditable como su propio paso.
- **Mockup de pantalla ya aprobado** ([[Administrativo · Facturación]], `estado: mockup aprobado, sin implementar`) muestra una grilla con columnas Alumno/Concepto/Monto/Saldo/Vence/Estado, una fila por concepto ("Cuota 3", "Matrícula") — coincide exactamente con el modelo de `Invoice` a grano fino de esta spec (una fila = una `Invoice`). El mockup no necesita cambios de diseño, solo pasa a alimentarse de datos generados automáticamente en vez de cargados a mano.
- **Convención de métodos en español** (`darDeBaja`, `registrarPago`, `calcularDeuda`, `crear`, `listarPorAlumno`) ya establecida en todos los services de facturación/inscripciones existentes — se mantiene esa convención en los services nuevos para consistencia dentro del mismo módulo, aunque nombres de clase/columna siguen en inglés como el resto del proyecto.

## Decisiones tomadas

[[#Índice|↑ Volver al índice]]

1. 🔷 **[MIGRADO → Fase 6.0]** — ver [[Fase 6.0 - Baja del sistema viejo]]. **Se elimina por completo `Invoice`/`Payment`/`PaymentStanding` y todo lo que los usa** — confirmado explícitamente por el dueño del producto ("no lo estamos usando y no está bien diseñado"). No se migra dato porque no hay dato real cargado en uso. `GraduationRequest.verificarDeuda` (que llama a `InvoiceService.calcularDeuda`) se re-cablea contra el nuevo modelo (ver "Impacto en código existente" más abajo) en vez de quedar roto.
2. 🔷 **[MIGRADO → Fase 6.1]** **`Invoice` reemplaza a `Invoice` como concepto central, pero a grano fino siempre: una fila = un concepto de facturación puntual (un mes de cursada o una matrícula), nunca varios meses agrupados en una sola fila.** Necesario para que el estado "al día" y el reporte mensual sean exactos sin importar cómo el alumno combinó sus pagos (matrícula + 5 meses de una vs. mes a mes) — si una fila agrupara varios meses, un pago parcial de ese bloque no podría reflejar "marzo sí, abril no" con precisión.
3. 🔷 **[MIGRADO → Fase 6.2]** **Un pago puede saldar varias `Invoice` a la vez, mediante una tabla de asociación `PaymentAllocation` (`payment_id`, `invoice_id`, `amount_applied`)** — patrón contable estándar para "un pago cubre varios comprobantes", no inventado para este proyecto. Resuelve, sin necesitar `Invoice` de grano grueso, el caso "alumno paga matrícula + 5 cuotas en un solo pago": se generan las 6 `Invoice` reales, 1 `Payment` por el total, 6 `PaymentAllocation` que reparten ese pago — cada `Invoice` pasa a `PAID` individualmente en cuanto sus allocations cubren su `getAmountDue()`.
4. 🔷 **[MIGRADO → Fase 6.1]** **El "plan de pago" no es una propiedad fija del curso/carrera, es una elección con vigencia temporal (`PaymentPlanSelection`) sobre cuántos meses se agrupan en un solo pago (`UPFRONT`) vs. generar de a un mes por vez (`MONTHLY`).** Para `CourseEnrollment` esta elección es única e inmutable desde el alta (decisión de negocio: un curso corto no cambia de forma de pago a mitad de camino). Para `ProgramEnrollment` puede haber varias `PaymentPlanSelection` sucesivas en el tiempo (`effectiveFrom`/`effectiveTo`), permitiendo que un alumno pague el primer semestre `UPFRONT` y el segundo `MONTHLY` sin tocar nada de lo ya generado. Se descartó modelar cadencias intermedias (`QUARTERLY`/`SEMESTERLY`) como valores de enum separados: en ningún caso de uso pedido existe una cadencia fija de "cada 3 meses" independiente del contexto — lo que varía es el tamaño del bloque que cubre `UPFRONT` (la duración total del curso, o el tramo hasta la próxima matrícula de la carrera, o el año completo de una suscripción), no la cadencia en sí. Dos valores (`UPFRONT`/`MONTHLY`) alcanzan y evitan un enum que crecería sin necesidad real.
5. 🔷 **[MIGRADO → Fase 6.1]** **El precio se versiona en el tiempo (`PriceRevision`) en vez de ser un valor único que se pisa.** Cuando se genera una `Invoice` nueva, se resuelve el precio vigente a esa fecha (`effectiveFrom` más reciente ≤ hoy) y se copia como `baseAmount` — snapshot inmutable. Un ajuste de precio por inflación afecta solo a las cuotas que se generen después, nunca a las ya generadas. `Course.price`/`Program.price` quedan como el precio "de catálogo" mostrado en las pantallas de alta/edición existentes (`ProgramService.editar`/`CourseService.editar`, ya implementado, fuera de alcance de esta spec tocarlos) — `PriceRevision` es la fuente de verdad para lo que efectivamente se factura, y se sincroniza con esos campos vía un hook simple en esos services (ver "Impacto en código existente").
6. 🔷 **[MIGRADO → Fase 6.2]** **El recargo por mora, el período de gracia y los plazos de suspensión/baja son una política editable con historial (`CollectionsPolicy`), mismo mecanismo que `PriceRevision`.** Es el tercer caso en este dominio de "un valor que cambia en el tiempo y no debe afectar retroactivamente lo ya aplicado" (precio, plan de pago, política de cobranza) — se nombra explícitamente como un idioma de diseño consistente, no tres soluciones distintas por casualidad. El recargo es un % simple aplicado una sola vez al entrar en mora, sin componer (decisión explícita del dueño del producto: "recargo porcentual por ahora").
7. 🔷 **[MIGRADO → Fases 6.1/6.4]** **`InvoiceAdjustment` unifica beca, descuento manual y recargo como un solo concepto con signo según tipo** (`SCHOLARSHIP`/`DISCOUNT` restan, `SURCHARGE` suma). Una beca ("de todo el año") vive en una entidad separada `Scholarship` con vigencia propia, y es el generador de cuotas el que, al crear cada `Invoice` nueva, la consulta y le agrega automáticamente el `InvoiceAdjustment` correspondiente; un descuento puntual lo carga un Administrativo a mano directo sobre una `Invoice` ya generada. Mismo objeto de salida, dos caminos de entrada — evita duplicar el cálculo de "cuánto se debe realmente" en dos lugares.
8. 🔷 **[MIGRADO → Fase 6.1]** **`Invoice.getAmountDue()` nunca puede ser negativo** — si la suma de `InvoiceAdjustment` (crédito) supera `baseAmount`, se trunca en cero. Evita que una combinación de beca + descuento deje una cuota "en rojo" sin sentido de negocio.
9. 🔷 **[MIGRADO → Fase 6.10]** **La suscripción y el plan de cuotas de un curso conviven como formas de venta paralelas del mismo `Course`**, no se modelan como conceptos excluyentes: `Invoice` tiene una tercera FK opcional (`subscription_id`), exactamente una de las tres (`course_enrollment_id`/`program_enrollment_id`/`subscription_id`) no nula. Qué cursos desbloquea una suscripción es un problema de catálogo/acceso (`SubscriptionTier.unlockedCourses`), no de facturación — se modela el catálogo pero no se cablea ningún control de acceso real (fuera de alcance, spec funcional).
10. 🔷 **[MIGRADO → Fase 6.3]** **`BillableEnrollment`, una interfaz Java pura (no mapeada por Hibernate)**, implementada por `CourseEnrollment`, `ProgramEnrollment` y `Subscription`, con `getStudent()` y `getBillingStanding()`/`setBillingStanding(...)`. Permite que `InvoiceGenerationService`, `InvoiceOverdueSweepService` y `EnrollmentBillingComplianceSweepService` traten los tres tipos de forma polimórfica sin un `if/else` por tipo ni forzar una superclase JPA que hoy no existe entre esas tres entidades.
11. 🔷 **[MIGRADO → Fase 6.3]** **El estado financiero de un enrollment (`EnrollmentBillingStanding`) es un campo persistido separado del estado académico existente** (`EnrollmentStatus`/`ProgramEnrollmentStatus`), no un valor calculado on-demand como el viejo `PaymentStanding`. A diferencia de "¿tiene deuda?" (que sí se puede recalcular al vuelo sin costo), acá hace falta persistir el estado porque las transiciones dependen de *cuánto tiempo* lleva impaga la cuota más vieja — recalcularlo on-demand en cada consulta sería repetir ese cómputo constantemente; se mantiene actualizado por un sweep diario (`EnrollmentBillingComplianceSweepService`). Valores: `UP_TO_DATE | OVERDUE | SUSPENDED | WITHDRAWN_FOR_NONPAYMENT`. Se nombra distinto del viejo `PaymentStanding` (que se elimina) para no arrastrar su semántica ni sus valores en español.
12. 🔷 **[MIGRADO → Fase 6.3]** **La suspensión y la baja por falta de pago se calculan sobre la antigüedad de la `Invoice` impaga más vieja de cada enrollment, no sobre un contador aparte.** `OVERDUE` cuando pasa el `gracePeriodDays` de la `CollectionsPolicy` vigente; `SUSPENDED` cuando pasa `suspensionAfterDays` desde el `dueDate` original; `WITHDRAWN_FOR_NONPAYMENT` cuando pasa `withdrawalAfterDays`, momento en el que se llama a `ProgramEnrollmentService.darDeBaja`/`CourseEnrollmentService.darDeBaja` (contexto verificado, punto 6-7) para disparar la baja real — no se duplica esa lógica de transición académica.
13. 🔷 **[MIGRADO → Fase 6.8]** **`FiscalInvoice` se asocia 1:1 con `Invoice` (no con `Payment`)**, se emite cuando esa `Invoice` puntual llega a `PAID`, sin importar si el pago que la saldó fue individual o agrupado con otras. Deja resuelta la pregunta abierta de "¿un comprobante por cuota o agrupado?" a nivel de dominio: si el contable confirma que ARCA permite agrupar, es un detalle del adapter de integración (agrupar varias `FiscalInvoice` en un único envío a WSFE), no un cambio de modelo.
14. 🔷 **[MIGRADO → Fase 6.8]** **La integración con ARCA se modela como un Adapter (`ArcaInvoiceEmitter`, interfaz + implementación stub que no llama a ningún servicio externo todavía)**, reaccionando a un Domain Event `InvoicePaidEvent` — nunca como parte de la transacción que registra el pago. Si ARCA está caído (o, en esta fase, no está conectado en absoluto), el cobro se registra igual y la `FiscalInvoice` queda en `EMISSION_PENDING`, reintentable, sin bloquear al Administrativo.
15. 🔷 **[MIGRADO → todas las fases]** **`amount`/`baseAmount`/montos usan `BigDecimal`**, nunca `Double` — mismo criterio ya aplicado en la spec vieja (decisión 16 de [[Spec - Procesos administrativos y financieros]]) y en `Course.price`/`Program.price`.
16. 🔷 **[MIGRADO → todas las fases]** **Solo Administrativo y Director operan sobre planes, pagos, becas y política de cobranza. El Alumno es autoservicio de lectura sobre lo propio y puede registrar su propio pago (Mercado Pago o, con revisión posterior del Administrativo, transferencia declarada).** Mismo criterio de la spec vieja (decisión 14).
17. 🔷 **[MIGRADO → Fase 6.1]** **`ProgramYearBillingTemplate.enrollmentFeeDueDates` se modela como una tabla hija (`program_year_billing_template_fee_date`), no como una columna serializada**, para poder filtrarla por fecha directamente en SQL al prorratear el ingreso a mitad de año (contexto: decisión 4 del flujo funcional 4).
18. 🔷 **[MIGRADO → Fase 6.1]** **El alcance de un bloque `UPFRONT` (`scopeMonths`) es una elección explícita del actor al momento de seleccionar el plan, no un valor que el sistema infiere solo.** Pedido nuevo: "un alumno paga 1 cuota anual y el siguiente año paga en cuotas" no encaja si el sistema asume siempre "hasta la próxima matrícula" (semestral) como único tamaño posible de bloque — generalizarlo a un `scopeMonths` explícito, validado contra lo que queda del `Term`, cubre semestre, año completo, o cualquier tramo intermedio con la misma mecánica.
19. 🔷 **[MIGRADO → Fase 6.1]** **La ventana de pago adelantado con descuento (`upfrontWindowEnabled`/`Start`/`End`) vive en `PaymentPlanOption`, no en una entidad de configuración aparte.** Como cada opción ya está asociada a un `Program` (y, a través de la plantilla anual, a un `Term`), el Director la prende/apaga y le define fechas por carrera y por año sin necesitar una tabla nueva ni una relación adicional.
20. 🔷 **[MIGRADO → Fase 6.1]** **Se agrega un `UNIQUE` de base de datos `(billable, fee_type, period)` sobre `invoice`**, además de la idempotencia a nivel de service. Pedido explícito: "si paga el plan semestral no tenemos que generar cuotas de más, cómo lo vamos a validar" — la respuesta es que la garantía tiene que vivir en el dato, no solo confiar en que la lógica del generador nunca tenga un bug o corra dos veces en paralelo.
21. 🔷 **[MIGRADO → Fase 6.1]** **Beca y descuento se modelan con un Value Object propio (`MonetaryAdjustmentValue`, sealed interface `FixedAmount`/`PercentageAmount`)** en vez de dos columnas nullable con un `CHECK`. Pedido explícito: "tenemos que tener value objects que no permitan mezclar eso" — con el Value Object, es estructuralmente imposible construir un ajuste con ambas formas a la vez o con ninguna, en vez de ser solo una restricción de base de datos que se podría rodear con un `UPDATE` directo.
22. 🔷 **[MIGRADO → Fase 6.4]** **Generalizada por pedido posterior del dueño del producto (ver decisión 62): ningún alumno con deuda pendiente — en cualquiera de sus enrollments, no solo el que se está reincorporando — puede darse de alta en nada nuevo hasta resolverla (pagarla o que el Director la condone explícitamente), vía `StudentDebtResolutionService`.** Nace como el caso de reincorporación tras una baja por falta de pago, pero terminó siendo una regla más amplia — ver decisión 62 para el alcance final y por qué se generalizó.
23. 🔷 **[MIGRADO → Fases 6.8/6.9]** **No se usa un patrón SAGA para el flujo de cobranza.** El flujo central (pago, allocation, estado de cuota) es una única transacción ACID sobre la misma base — no hay nada que compensar entre pasos porque no hay pasos separados en sistemas distintos. Donde sí hay consistencia eventual real (ARCA, Mercado Pago) se resuelve con el patrón Outbox + reintento ya elegido en el proyecto para notificaciones, no con un SAGA nuevo — ver "Consistencia y manejo de fallos".
24. 🔷 **[MIGRADO → Fase 6.2]** **Mercado Pago introduce un tercer estado de `Payment` (`PENDING_GATEWAY_CONFIRMATION`)** porque, a diferencia de efectivo/transferencia/tarjeta (que el Administrativo confirma en el momento), la confirmación real llega después, por webhook — modelarlo con solo `CONFIRMED`/`REJECTED` obligaría a fingir una confirmación síncrona que todavía no ocurrió.

### Decisiones de la auditoría externa (2026-09-03)

> 🔷 **[MIGRADO, decisión por decisión]** — 25, 26 → [[Fase 6.6 - Notas de crédito]]. 27, 28, 29 → [[Fase 6.7 - Conceptos ad-hoc]]. 30, 31 → [[Fase 6.1 - Núcleo de facturación]]. 32 → [[Fase 6.4 - Becas, descuentos y deuda global]]. 33 → [[Fase 6.3 - Mora, suspensión y baja automática]] (queda como punto de extensión sin resolver, tal cual está escrita acá — no es una feature completa en ninguna fase). 34 → [[Fase 6.2 - Pagos y allocations]]. 35 → [[Fase 6.9 - Mercado Pago]]. 36, 37 → [[Fase 6.8 - Facturación electrónica ARCA]]. 38, 39 → [[Fase 6.9 - Mercado Pago]].

25. **Baja voluntaria con `PaymentPlanSelection(UPFRONT)` ya cobrada: no se cancela ninguna `Invoice` `PAID`, se emite un `CreditNote`.** Hallazgo real de la auditoría: si un alumno pagó 10 meses de una y se da de baja en el mes 3, las `Invoice` 4-10 ya están `PAID` — cancelarlas violaría la inmutabilidad del pago (el dinero ya se cobró de verdad, no se puede "des-cobrar" cambiando un status). Se introduce `CreditNote` (nota de crédito, no reembolso en efectivo — eso sigue fuera de alcance, pregunta abierta 5) que referencia las `Invoice` `PAID` no consumidas como su origen, sin tocarlas. Las `Invoice` `PENDING` (no vencidas, no pagadas) siguen cancelándose como ya estaba diseñado — ahí no hay nada que proteger.
26. **El crédito se consume igual que un pago, con un método de pago nuevo (`PaymentMethod.CREDIT_BALANCE`)**, no con un mecanismo paralelo. Reutiliza `PaymentService.registrarPago`/`PaymentAllocation` tal cual — la única diferencia es que la "plata" sale de un `CreditNote` con saldo disponible en vez de un cobro real, y se valida contra ese saldo en vez de pedir un monto real. Evita construir un segundo camino de "aplicar saldo contra una cuota" que duplicaría lógica ya resuelta.
27. **Se agregan 4 `FeeType` nuevos para conceptos no atados a la plantilla anual ni a la duración del curso**: `EXAM_RIGHT` (derecho de examen), `RETAKEN_SUBJECT_FEE` (recursado de una materia puntual), `DEGREE_ISSUANCE` (emisión de título/diploma), `ADMINISTRATIVE_FEE` (trámites administrativos varios). Hallazgo real: una institución educativa real cobra estos conceptos de forma puntual y esporádica, no mensual — forzarlos dentro de `TUITION`/`ENROLLMENT_FEE` rompería la semántica de "una cuota por mes de cursada".
28. **Se agrega un camino de alta ad-hoc de `Invoice`** (`InvoiceFactory.crearAdHoc`, sin pasar por `InvoiceGenerationService`) para que el Administrativo pueda cobrar los 4 conceptos de arriba cuando corresponda (rinde un examen, recursa una materia, pide el título), con monto y fecha de vencimiento cargados a mano — no tienen un `PriceRevision` mensual que resolver, el monto lo define el Administrativo en el momento.
29. **El unique constraint `uk_invoice_billable_period` se acota con un índice parcial** (`WHERE fee_type IN ('TUITION','ENROLLMENT_FEE','SUBSCRIPTION_FEE')`) — **desviación puntual de la solución literal de la auditoría**, que no distinguía esto: los conceptos ad-hoc del punto 27 pueden repetirse varias veces en el mismo mes para el mismo alumno (dos exámenes en el mismo mes, por ejemplo), así que la regla "un concepto por mes" solo tiene sentido para los tres `FeeType` recurrentes de la plantilla, no para los ad-hoc.
30. **Precedencia explícita de ajustes en `Invoice`**: `SCHOLARSHIP`/`DISCOUNT` siguen resolviéndose cada uno contra `baseAmount` de forma independiente (no dependen de qué otros ajustes existan, ver Value Object del punto 7 de la ronda anterior) — pero `SURCHARGE` se resuelve contra `getAmountDue()` calculado **antes** de agregar el propio recargo (es decir, sobre lo que el alumno efectivamente debe en ese momento, no sobre el precio de lista). Hallazgo real de la auditoría: con la fórmula anterior, una beca del 90% no reducía el recargo por mora, porque el recargo se calculaba sobre el precio completo — un alumno becado terminaba pagando un recargo desproporcionado a lo que realmente debía.
31. **`Invoice.aplicarAjuste(...)` transiciona automáticamente a `WAIVED` si el resultado de `getAmountDue()` da cero**, sin importar si el ajuste que lo dejó en cero fue el que la generó (beca al nacer) o uno cargado después (beca o descuento otorgado sobre una cuota ya `PENDING`). Antes solo cubría el caso de nacimiento — hallazgo real: una beca del 100% otorgada después de que la cuota ya existe dejaba la cuota en `PENDING` con saldo cero, técnicamente "pagable" pero sin nada que pagar, y expuesta a que el sweep de mora la tocara igual si por algún error de fecha seguía viva. Con la transición automática, una vez `WAIVED` el sweep ya no la toca (solo procesa `PENDING`).
32. **Se aclara, no se "corrige": una `Scholarship` de monto fijo no se ajusta cuando el precio sube por un `PriceRevision` nuevo — eso es la definición de "monto fijo", no un bug.** La auditoría lo señaló como riesgo de "pérdida de efectividad silenciosa"; se documenta como comportamiento esperado y se deja constancia explícita acá para que nadie lo "arregle" después sin querer: si la institución quiere que una beca acompañe los aumentos de precio, tiene que otorgarla como `PercentageAmount`, no como `FixedAmount` — son dos herramientas distintas a propósito, no una con un defecto.
33. **La ambigüedad "un alumno suspendido sigue yendo a clase pero su plan de cuotas queda con un hueco en esos meses" queda como pregunta abierta con un punto de extensión definido, no como una feature nueva completa en esta fase** — **desviación de la propuesta de la auditoría** (que proponía diseñar ya un mecanismo de refinanciación o distinguir suspensión "pedagógica" de "administrativa"): es una decisión de política institucional real (¿se cobra igual el mes que estuvo suspendido si siguió cursando? ¿se lo perdona? ¿se refinancia prorrateado en los meses siguientes?) que no está confirmada con el dueño del producto — diseñar la solución completa sin esa confirmación sería asumir una regla de negocio no pedida. El punto de extensión: cuando `EnrollmentBillingComplianceSweepService` levanta una suspensión (`SUSPENDED -> UP_TO_DATE`), se publica un `SuspensionLiftedEvent(enrollment, mesesSuspendidoDesde, mesesSuspendidoHasta)` — hoy sin ningún listener — para que la resolución que se decida (perdonar, refinanciar, cobrar retroactivo) se pueda enchufar ahí sin tocar el sweep.
34. **Concurrencia real en `PaymentService.registrarPago`: se reemplaza la confianza exclusiva en `@Version` por un bloqueo pesimista explícito sobre la `Invoice`** (`SELECT ... FOR UPDATE`, vía `InvoiceRepository.findByIdForUpdate`) al leer el saldo antes de validar y aplicar un pago — **mismo patrón que ya usa el proyecto** en `CourseSubjectSectionRepository.findByIdForUpdate` (chequeo de cupo de comisión). Hallazgo real: `@Version` protege bien el caso de dos pagos que cubren el saldo *completo* en paralelo (ya cubierto en el test 18), pero no protege dos pagos *parciales* simultáneos que individualmente no superan el saldo pero sumados sí — sin el lock, ambas transacciones pueden leer el mismo saldo pendiente "viejo" y las dos pasar la validación antes de que ninguna haya confirmado.
35. **Se agrega `IncomingWebhookLog`** para manejar notificaciones de Mercado Pago que llegan fuera de orden (ej. un rechazo que llega después de una aprobación, por un problema de red). No alcanza con el índice único de `external_reference` (eso solo evita duplicados exactos) — cada evento entrante se registra con el timestamp que le asigna la pasarela, y un evento solo se aplica si es más nuevo que el último ya procesado para esa referencia; uno más viejo que llega tarde se descarta explícitamente (`IGNORED_OUT_OF_ORDER`), nunca revierte un estado más reciente.
36. **`FiscalInvoice` se enriquece con `retryCount`/`lastErrorMessage`/`nextRetryAt` en vez de crear una entidad `FiscalOutbox` separada** — **desviación puntual de la auditoría**, que proponía una tabla `fiscal_outbox` aparte: como `FiscalInvoice` ya es 1:1 con `Invoice` (decisión 13 de la ronda anterior), una tabla `fiscal_outbox` también 1:1 con `Invoice` sería la misma relación duplicada en dos tablas — se agregan los campos de reintento directo a `FiscalInvoice`, que ya cumple el rol de "outbox fiscal" por diseño.
37. **Jerarquía de excepciones `ArcaIntegrationException`**: `ArcaNetworkException` (reintentable — timeout, servicio caído) vs. `ArcaFiscalValidationException` (no reintentable — CUIT inválido, dato rechazado por ARCA) más un valor nuevo `FiscalInvoiceStatus.VALIDATION_FAILED` — distingue "hay que reintentar solo" de "hay que avisarle a un humano", que la auditoría señaló correctamente como ausente.
38. **Mercado Pago: el `Payment.amount` registrado es siempre el monto neto esperado por la institución (la suma de lo que las `PaymentAllocation` van a cubrir), nunca el monto bruto que Mercado Pago le cobra al alumno cuando financia con interés.** El interés que Mercado Pago le cobra al alumno por fraccionar es un acuerdo entre el alumno y Mercado Pago — a la institución le llega (y se registra) el valor de la cuota, ni un peso más.
39. **La preferencia de pago de Mercado Pago se crea con una fecha de expiración igual al vencimiento vigente de la `Invoice` (incluida la ventana de gracia), y se regenera si expira** — evita que un alumno pague, con un link viejo, el monto original de una cuota que mientras tanto ya entró en mora y debería incluir el recargo.

### Decisiones de la segunda auditoría externa (2026-09-03, ronda 2)

> 🔷 **[MIGRADO, decisión por decisión]** — 40, 41, 42, 45 → [[Fase 6.3 - Mora, suspensión y baja automática]]. 43 → [[Fase 6.4 - Becas, descuentos y deuda global]]. 44 → **no migrada a ninguna fase, a propósito** — queda como pregunta abierta de política institucional (refinanciación de deuda), sin feature diseñada completa; ver pregunta abierta 8 de la spec funcional. 46, 47 → [[Fase 6.11 - Productos, cobro manual y observabilidad]]. 48 → [[Fase 6.1 - Núcleo de facturación]] (reafirma el modelo aditivo ya elegido). 49 → [[Fase 6.7 - Conceptos ad-hoc]] (reafirma el índice parcial ya elegido).

40. **El recargo por mora se resuelve contra `getSaldoPendiente()` (saldo neto después de pagos parciales ya aplicados), no contra `getAmountDue()`** — corrección sobre la decisión 30 de la ronda anterior, que restaba los ajustes previos pero no los pagos parciales. Un alumno que pagó $4.000 de una cuota de $10.000 el mismo día del vencimiento y entra en mora al día siguiente debe recibir el recargo sobre los $6.000 que efectivamente sigue debiendo, no sobre los $10.000 originales.
41. **La matrícula (`ENROLLMENT_FEE`) impaga y vencida bloquea la generación de `TUITION` del mismo período, reutilizando el mecanismo de `SUSPENDED` que ya existía — no se agrega un estado nuevo.** Hallazgo real: si la matrícula nunca se cobra, las cuotas mensuales seguirían generándose igual y acumulando deuda sobre algo que ni siquiera está confirmado. Se resuelve así: como `EnrollmentBillingComplianceSweepService` ya calcula el `billingStanding` a partir de la `Invoice` impaga más vieja (que en el mes de ingreso casi siempre es la matrícula, por nacer primero), una matrícula que pasa a `OVERDUE` empuja al enrollment hacia `SUSPENDED` en el plazo normal (`suspensionAfterDays`) igual que cualquier otra mora — y `InvoiceGenerationService` ya deja de generar en ese estado (decisión de la ronda 1). No hace falta una regla especial "matrícula bloquea cuotas": es un caso particular de la regla general "mora vieja sin pagar suspende, suspendido no genera más", que ya estaba diseñada — se documenta explícito para que quede claro que no es un vacío, es la misma regla aplicándose.
42. **`gracePeriodDays` son siempre días corridos (no hábiles), y si el día en que vencería la gracia cae sábado, domingo o feriado, la mora se aplica igual ese mismo día — no se difiere al primer día hábil.** Se evaluó la propuesta de diferir a favor del alumno (como hacen bancos/juzgados), pero se descarta por ahora: implementarla exige un calendario de feriados argentino real (que no existe en el proyecto y agregar uno es una dependencia nueva no pedida), y diferir solo por fin de semana sin feriados sería una regla a medias, más confusa que no tener ninguna. Se documenta como decisión explícita de "no por ahora", no como olvido — ver pregunta abierta 7 de la spec funcional si se quiere reconsiderar con un calendario de feriados real.
43. **Una `Scholarship` con `validFrom` retroactivo (otorgada en mayo pero válida desde marzo) aplica el ajuste a las `Invoice` `PENDING`/`OVERDUE` del rango con efecto inmediato, y genera un `CreditNote` por la diferencia de las que ya están `PAID`** — mismo mecanismo de saldo a favor que la baja voluntaria (decisión 25), aplicado a un disparador distinto (beneficio retroactivo en vez de baja). Reutiliza `CreditNote`/`CreditApplication` tal cual, no se inventa un segundo tipo de crédito.
44. **La refinanciación de deuda vencida en varias micro-cuotas nuevas queda fuera de esta fase, como pregunta abierta con extensión del modelo ya prevista, no como una feature diseñada completa.** Es una decisión de política institucional real (¿cuántas cuotas admite un plan de refinanciación? ¿lleva interés propio, distinto del recargo por mora normal? ¿quién lo autoriza?) que no está confirmada. El modelo ya tiene las piezas para soportarlo el día que se confirme: refinanciar una deuda vieja sería, conceptualmente, cancelar las `Invoice` `OVERDUE` originales (con auditoría de motivo, igual que cualquier `CANCELLED`) y generar `Invoice` ad-hoc nuevas por los montos pactados — no hace falta una entidad nueva, solo la regla de negocio que hoy no está definida.
45. **Los dos sweeps diarios (`InvoiceOverdueSweepService`, `EnrollmentBillingComplianceSweepService`) procesan en chunks paginados, cada fila en su propia transacción — nunca una transacción gigante para todo el lote.** Ya era así por diseño desde la ronda anterior (evita que un crash a mitad de la corrida deje una fila a medio transicionar, ver brainstorming original) — se refuerza explícito acá porque además resuelve el problema de escala que señaló esta auditoría (bloquear la tabla `invoice` entera por minutos con miles de alumnos, o un `OutOfMemoryError` por cargar todo el lote en memoria a la vez). Paginado con `Pageable` de tamaño fijo (ej. 200 filas), no con un `findAll()` completo.
46. **Se agrega `BatchExecutionLog`** — auditoría de cada corrida de los tres jobs programados (`InvoiceOverdueSweepService`, `EnrollmentBillingComplianceSweepService`, `ArcaSyncJob`, `MercadoPagoReconciliationJob`): cuántos registros procesó, cuántos fallaron, cuánto tardó, y el detalle de errores — para que Soporte pueda confirmar "corrió bien anoche" sin tener que grep-ear logs de texto plano.
47. **Se documentan nombres de métricas Micrometer recomendadas** (`billing_invoices_generated_total`, `billing_payments_processed_amount`, `billing_overdue_accounts_count`, `billing_arca_errors_total`) en la sección Observabilidad — el proyecto **ya tiene `spring-boot-starter-actuator`** en `pom.xml` (verificado), que trae Micrometer incluido, así que no es una dependencia nueva, solo instrumentación sobre algo que ya está.
48. **No se adopta la precedencia secuencial/multiplicativa de ajustes que propuso esta auditoría** (beca aplicada primero, descuento calculado sobre el remanente después de la beca) — **desviación explícita**, mantiene la decisión 30 original: cada `SCHOLARSHIP`/`DISCOUNT` se resuelve independientemente contra `baseAmount`, sumados. Motivo: el modelo secuencial hace que el valor de un mismo descuento cambie según en qué orden se cargó respecto a otros ajustes — mucho menos auditable ("¿por qué esta beca del 20% terminó valiendo $1.600 en vez de $2.000?") sin resolver ningún problema real que el modelo aditivo no resuelva ya. Se mantiene la decisión ya tomada en vez de adoptarla solo porque una segunda auditoría la sugirió.
49. **No se adopta el DDL literal del `uk_invoice_billable_period` propuesto por esta auditoría** — **desviación explícita**: esa versión no incluye la cláusula `WHERE fee_type IN (...)` que restringe el índice a los `FeeType` recurrentes (decisión 29, necesaria desde que se agregaron los `FeeType` ad-hoc en la ronda anterior de auditoría) — adoptarla tal cual reintroduciría el bug que la decisión 29 ya había resuelto (dos exámenes del mismo alumno en el mismo mes chocarían contra el unique). Se mantiene la versión con índice parcial.

### Decisiones de la tercera auditoría externa (2026-09-03, ronda 3 — "Gap Analysis")

Esta ronda llegó como una tabla de hallazgos con severidad. Se resume igual, con la resolución de cada uno — adoptado, adaptado, rechazado, o dejado como pregunta abierta — y el motivo en una línea. El detalle largo de cada decisión no trivial va debajo de la tabla.

> 🔷 **[MIGRADO, decisión por decisión]** — 50 → [[Fase 6.3 - Mora, suspensión y baja automática]] (keyset pagination). 51 → [[Fase 6.9 - Mercado Pago]] (`providerEventId`). 52 → [[Fase 6.11 - Productos, cobro manual y observabilidad]] (`BillingDailySnapshot`). 53 → [[Fase 6.7 - Conceptos ad-hoc]] (`subject`/`examBoardRegistration`). 54 → [[Fase 6.6 - Notas de crédito]] (fórmula por `YearMonth`). 55 → [[Fase 6.4 - Becas, descuentos y deuda global]] (cambio de plan con deuda existente). 56 → [[Fase 6.4 - Becas, descuentos y deuda global]] (beca retroactiva no recalcula recargo). 57 → [[Fase 6.2 - Pagos y allocations]] (lock pesimista extendido) y [[Fase 6.6 - Notas de crédito]] (mismo lock en `CreditNote`). 58 → [[Fase 6.1 - Núcleo de facturación]] (`MonetaryAdjustmentValue`, ARS/scale/redondeo). 59 → cada máquina de estados ya migrada en su fase (6.1 `Invoice`, 6.2 `Payment`, 6.8 `FiscalInvoice`) — es una mejora de documentación, no una feature nueva. 60, 61, 62 (T10 multi-nodo, SLO) → [[Fase 6.11 - Productos, cobro manual y observabilidad]], sección Observabilidad. 63 → checklist de producción en [[Fase 6.8 - Facturación electrónica ARCA]]. F01 (`Promotion`) → [[Fase 6.5 - Promociones]]. T03 (`FinancialAuditEvent`, rechazado) → no se migra a ninguna fase, es un rechazo documentado, no una feature.

| # | Hallazgo de la auditoría | Severidad reportada | Resolución | Ver |
|---|---|---|---|---|
| 50 | Scheduler pagina con `OFFSET` sobre un dataset que él mismo muta (`PENDING→OVERDUE`) — puede saltear filas sin error | **Crítica** | **Adoptado — bug real, confirmado y corregido.** Keyset pagination (`id > :lastId`) en `InvoiceOverdueSweepService`. | "Servicios de dominio" |
| 51 | `IncomingWebhookLog` dedupe por `externalReference` (identifica el `Payment`), no por evento — dos eventos distintos del mismo pago no se distinguían | Alta | **Adoptado.** Se agrega `providerEventId` + `provider`, unique por par. | Sección 13.b |
| 52 | No hay snapshot diario del estado del negocio, solo log de que un job corrió | Alta | **Adoptado.** `BillingDailySnapshot`, append-only por fecha cerrada. | Sección 13.d |
| 53 | Conceptos ad-hoc académicos (examen, recursada) sin vínculo estructurado a la materia/mesa de examen | Media | **Adoptado.** `Invoice.subject`/`examBoardRegistration` opcionales. | "Alta ad-hoc de conceptos puntuales" |
| 54 | Fórmula de "meses consumidos" de un `CreditNote` por baja de un `UPFRONT` no estaba precisa (día vs. mes) | Alta | **Adoptado, corregido.** Ver decisión 54 abajo — comparación por `YearMonth`, no por fecha exacta, sin prorrateo de mes parcial. | Debajo |
| 55 | Cambio de plan de pago con deuda vencida existente (`OVERDUE → UPFRONT`) no estaba precisado | Media | **Adoptado, aclarado.** Ver decisión 55 abajo — no se bloquea, son conceptos independientes. | Debajo |
| 56 | Beca retroactiva sobre una cuota `OVERDUE` que ya tiene `SURCHARGE` aplicado — ¿se recalcula el recargo? | Alta | **Adoptado, regla explícita.** Ver decisión 56 abajo — no se recalcula, coherente con "nunca retroactivo". | Debajo |
| 57 | Conceder dos ajustes o consumir un `CreditNote` desde dos requests concurrentes puede duplicar el efecto | Alta | **Adoptado.** Mismo lock pesimista (`findByIdForUpdate`) ya usado para pagos, extendido a estos dos casos. | Debajo |
| 58 | `BigDecimal` sin moneda/escala/redondeo declarados explícitos | Media | **Adoptado.** ARS única moneda, `scale=2`, `RoundingMode.HALF_UP`. | Debajo |
| 59 | Transiciones de estado (`Invoice`/`Payment`/`FiscalInvoice`) documentadas en prosa, no como tabla formal | Media | **Adoptado — mejora de documentación.** Ver tablas de transición al final del documento. | Al final |
| 60 | `IncomingWebhookLog.rawPayload` sin política de retención/masking de PII | Media | **Adoptado, nota breve.** Ver Observabilidad. | Observabilidad |
| 61 | Multi-nodo: los jobs `@Scheduled` no tienen lock distribuido documentado | Media | **Adoptado, nota breve** (no se implementa — es una decisión de despliegue, no de modelo). Ver Observabilidad. | Observabilidad |
| 62 | Sin SLO/umbrales de alerta sobre las métricas ya definidas | Alta | **Adoptado, nota breve.** Ver Observabilidad. | Observabilidad |
| 63 | ARCA: el stub no habilita ir a producción fiscal real | Crítica (esperada) | **Ya era una pregunta abierta explícita** (decisión 14, pregunta 1) — se formaliza como checklist de salida. | Alcance explícito |
| **F01** | **Agregar una entidad `Promotion`** (vigencia, alcance, prioridad, stackability) distinta de `Scholarship`/`Discount` | Alta | **Adoptado — el dueño del producto lo confirmó como requisito real** (campañas del Director con ventana de alta acotada, ej. "1 semana", que otorgan beneficios sobre las primeras N cuotas o la matrícula de quien se inscribió en esa ventana). Ver "Promociones", sección 12.c — reemplaza el rechazo original, que asumía sin confirmar que nadie lo iba a pedir. | Sección 12.c |
| **T03** | **Agregar un ledger genérico `FinancialAuditEvent`** append-only para toda operación monetaria | Crítica | **Rechazado — ver justificación abajo.** | Debajo |
| — | Refund real (devolución de dinero) | Alta | **Ya era pregunta abierta** (funcional, pregunta 5) — se enriquece con los campos que haría falta definir el día que se confirme, sin implementarlo. | Spec funcional |
| — | Suspensión "mes hueco", refinanciación, 30/60 días | Alta/Crítica si aplica | **Ya eran preguntas abiertas** (funcional, preguntas 6, 8, 4) — reforzadas como gate explícito antes de implementar (ver Verificación). | Spec funcional |

**Sobre `Promotion` (F01) — por qué se revirtió el rechazo original.** La primera vez que apareció este hallazgo, lo rechacé asumiendo que era una inquietud especulativa de la auditoría y no un requisito real — esa asunción era incorrecta: el dueño del producto confirmó el caso de uso concreto (el Director abre una campaña de alta acotada en el tiempo, ej. "1 semana", y los alumnos que se inscriben en esa ventana se llevan beneficios sobre sus primeras cuotas o su matrícula, sin importar cuándo se generen esas cuotas después). Eso es un concepto de negocio genuinamente distinto de `Scholarship` (que es un beneficio otorgado *después* de la inscripción, sobre un alumno puntual) — `Promotion` es una **oferta pública con ventana de elegibilidad**, evaluada automáticamente al momento de matricularse, no otorgada a mano caso por caso. Se modela como entidad nueva — ver "Promociones", sección 12.c, con el detalle completo de cómo se aplica sobre cuotas que todavía no existen.

**Rechazo 2 — no se agrega `FinancialAuditEvent` como ledger genérico.** El problema de fondo que señala ("el estado financiero tiene que poder reconstruirse, no solo observarse") ya está resuelto, solo que distribuido en objetos de dominio reales en vez de centralizado en una tabla de eventos genérica: `Payment`/`PaymentAllocation` nunca se editan (solo nacen), `InvoiceAdjustment` es una lista que solo crece (nunca se borra ni se pisa un ajuste viejo), `CreditNote`/`CreditApplication` son igual de append-only, y `getAmountDue()`/`getSaldoPendiente()` siempre se derivan de esa historia, nunca se guardan como un valor mutable aparte. La vista 360° (`GET /students/{id}/billing-overview`) ya es la reconstrucción completa que un ledger centralizado ofrecería, armada a partir de esos objetos de dominio reales — que además tienen tipo, no son un `operation: string` genérico. Agregar una tabla `FinancialAuditEvent` en paralelo sería duplicar exactamente esa información en una forma menos tipada, contra el criterio explícito del proyecto de modelar con objetos de dominio reales en vez de estructuras genéricas tipo "event log".

**Decisión 54 — fórmula de "meses consumidos" para `CreditNote` (F09).** Se precisa `EnrollmentWithdrawalCreditService.generarCréditoPorBajaAnticipada`: la comparación es por **mes calendario** (`YearMonth`), no por fecha exacta — el mes en el que se procesa la baja se considera **consumido en su totalidad** (el alumno cursó al menos una parte, no se prorratea por día), y solo los meses **estrictamente posteriores** (`period > YearMonth.from(fechaDeBaja)`) que ya estén `PAID` generan crédito. Se descarta el prorrateo por día porque nadie lo pidió y agrega una complejidad de cálculo (¿día calendario? ¿día hábil?) que no resuelve un problema real — la institución ya factura por mes completo en todo el resto del sistema.

**Decisión 55 — cambio de plan de pago con deuda existente (F10).** Elegir una `PaymentPlanSelection` nueva (ej. pasar de `MONTHLY` a `UPFRONT`) **no exige saldar la deuda `OVERDUE` existente primero** — son dos preguntas independientes: "¿cómo pago de acá en adelante?" vs. "¿estoy al día?". La nueva selección solo gobierna meses futuros (`effectiveFrom` nunca es retroactivo), así que no hay ambigüedad ni duplicación real con lo ya vencido. Lo que sí se agrega: la respuesta de `POST .../payment-plan` incluye el `billingStanding` actual del enrollment, para que la pantalla del Administrativo pueda mostrar una advertencia visual ("este alumno tiene deuda vencida") sin que el backend le impida elegir el plan nuevo.

**Decisión 56 — beca retroactiva sobre una cuota `OVERDUE` con recargo ya aplicado.** No se recalcula ni se revierte el `InvoiceAdjustment(SURCHARGE)` ya aplicado — es coherente con "nunca se recalcula retroactivamente lo ya generado" (regla de negocio ya establecida, no una excepción nueva). La beca se agrega como un `InvoiceAdjustment(SCHOLARSHIP)` más, con su propio `resolvedBase` snapshot; `getAmountDue()` neto refleja la suma de todo (base − beca + recargo viejo), que puede dar un resultado más bajo que si el recargo se hubiera calculado con la beca ya aplicada desde el principio — eso es aceptable y esperado: el recargo fue correcto en el momento en que se generó, con la información que existía en ese momento.

**Decisión 57 — lock pesimista extendido a otorgar ajustes y a consumir `CreditNote`.** `Invoice.aplicarAjuste(...)` y `CreditNoteRepository` (al consumir) se envuelven en el mismo `findByIdForUpdate` que ya usa `PaymentService.registrarPago` (decisión 34) — dos Administrativos otorgando un descuento a la misma cuota, o dos consumos concurrentes del mismo `CreditNote`, tienen el mismo riesgo de carrera que dos pagos parciales simultáneos, y se resuelven con la misma herramienta ya elegida, no una nueva.

**Decisión 58 — moneda y redondeo declarados explícitos.** El sistema factura únicamente en **ARS** por ahora (no hay ningún caso de uso de multi-moneda pedido) — se documenta explícito para que nadie agregue un campo `currency` especulativo. Todo `BigDecimal` de dinero usa `scale = 2` y `RoundingMode.HALF_UP` en cualquier operación que pueda generar decimales adicionales (`PercentageAmount.resolve`, prorrateos) — sin esto, dos cálculos matemáticamente equivalentes podían dar centavos de diferencia según el orden de las operaciones de punto flotante decimal.

## Patrones de implementación

[[#Índice|↑ Volver al índice]]

> 🔷 **[MIGRADO → Fases 6.0-6.11]** — cada documento de fase tiene su propio
> callout "**Patrón de diseño usado**" citando el patrón exacto que aplica
> esa fase (no un solo lugar centralizado): Value Object con vigencia
> temporal → 6.1 (`PriceRevision`), 6.2 (`CollectionsPolicy`). Value Object
> polimórfico → 6.1 (`MonetaryAdjustmentValue`), 6.4 (`Scholarship` lo
> reutiliza), 6.5 (`PromotionBenefit` lo reutiliza), 6.11 (`ProductRef`,
> variante de identidad compuesta). Aggregate Root → 6.1 (`Invoice`).
> Domain Service → 6.1/6.3 (sweeps), 6.4 (`StudentDebtResolutionService`),
> 6.6 (`EnrollmentWithdrawalCreditService`). Factory → 6.1 (`InvoiceFactory.crear`),
> 6.7 (`InvoiceFactory.crearAdHoc`, mismo Factory). Domain Event → 6.1/6.2
> (`InvoiceGeneratedEvent`/`InvoicePaidEvent`), 6.8 (`ArcaInvoiceEmitter`
> como listener). Adapter → 6.8 (`ArcaInvoiceEmitter`). Interfaz de dominio
> pura → 6.3 (`BillableEnrollment`), 6.10 (tercer implementador). Outbox +
> reintento → 6.8 (`FiscalInvoice`), 6.9 (`Payment PENDING_GATEWAY_CONFIRMATION`).
> Specification (evaluado y descartado) → 6.1. Fase 6.0 no aplica ningún
> patrón nuevo (es limpieza de código).

- **Value Object con vigencia temporal**, aplicado 3 veces (`PriceRevision`, `PaymentPlanSelection`, `CollectionsPolicy`) — resuelve el mismo problema de fondo ("este valor cambia, pero lo ya generado con el valor viejo no debe recalcularse") sin tres mecanismos distintos.
- **Value Object polimórfico (`MonetaryAdjustmentValue`, sealed interface `FixedAmount`/`PercentageAmount`)**: resuelve "porcentaje o monto fijo, nunca los dos" haciéndolo estructuralmente imposible de mezclar (cada variante se valida y se resuelve sola contra una base), en vez de dos columnas nullable con una restricción externa — usado por `InvoiceAdjustment`, `Scholarship` y `PaymentPlanOption.upfrontDiscount`.
- **Aggregate Root**: `Invoice` es la raíz; `InvoiceAdjustment` y `PaymentAllocation` (del lado de la cuota) son hijos que solo se modifican a través de métodos de `Invoice` (`registrarPago(...)`, `aplicarAjuste(...)`), nunca seteando `status` desde afuera.
- **Domain Service**: `InvoiceGenerationService`, `InvoiceOverdueSweepService`, `EnrollmentBillingComplianceSweepService`, `ProgramEnrollmentBillingScheduler` — cada uno coordina varias entidades para una regla que no pertenece a una sola.
- **Factory**: `InvoiceFactory` construye una `Invoice` respetando sus invariantes de nacimiento (resolver `PriceRevision` vigente, aplicar `Scholarship` activa) — la construcción no es solo "setear campos".
- **Domain Event**: `InvoiceGeneratedEvent`, `InvoicePaidEvent` — desacoplan la generación/cobro de sus efectos secundarios (emisión fiscal, futura notificación) sin que esos services conozcan a sus consumidores.
- **Adapter**: `ArcaInvoiceEmitter` traduce el dominio de cobranzas al formato que exige ARCA — mantiene el dominio ignorante de los detalles de WSFE/RG 5824.
- **Interfaz de dominio pura (no un patrón GoF/DDD con nombre propio, pero vale aclarar la elección)**: `BillableEnrollment` — resuelve el problema de tratar tres entidades sin superclase común de forma polimórfica, sin forzar herencia JPA que no existía y que sería un cambio mucho más invasivo sobre `CourseEnrollment`/`ProgramEnrollment` ya en producción.
- **Specification**: se evaluó para "qué ítems de la plantilla anual le corresponden a un alumno según su fecha de ingreso" pero se resuelve con un filtro simple en `ProgramEnrollmentBillingScheduler` — no se declara una clase `Specification` separada porque no hay un segundo lugar del sistema que reutilice esa regla todavía (agregar el patrón ahí sería complejidad sin un problema real de reuso hoy).

## Diseño técnico

[[#Índice|↑ Volver al índice]]

### Diagrama de entidades

> 🔷 **[MIGRADO → Plan de implementación]** — este diagrama y el pipeline de cálculo de abajo ya están en [[Plan de implementación - Facturación y cobranzas]], sección "Diagramas de referencia (cross-fase)" — son transversales a varias fases, no de una sola.

```mermaid
erDiagram
    BillableEnrollment ||--o{ Invoice : "genera"
    CourseEnrollment ..|> BillableEnrollment : implementa
    ProgramEnrollment ..|> BillableEnrollment : implementa
    Subscription ..|> BillableEnrollment : implementa

    Invoice ||--o{ InvoiceAdjustment : "tiene"
    Invoice ||--o{ PaymentAllocation : "recibe"
    Invoice ||--o| FiscalInvoice : "emite"
    Invoice }o--o| Subject : "referencia (ad-hoc)"
    Invoice }o--o| ExamBoardRegistration : "referencia (ad-hoc)"

    Payment ||--o{ PaymentAllocation : "reparte"
    Payment ||--o{ CreditApplication : "consume crédito vía"

    CreditNote ||--o{ CreditApplication : "se aplica en"
    CreditNote }o--o{ Invoice : "origen (sourceInvoices)"

    PaymentPlanOption ||--o{ PaymentPlanSelection : "catálogo de"
    BillableEnrollment ||--o{ PaymentPlanSelection : "elige"

    Program ||--o{ ProgramYearBillingTemplate : "define por año"
    ProgramYearBillingTemplate ||--o{ ProgramYearBillingTemplateFeeDate : "matrículas"

    Course ||--o{ PriceRevision : "historial de precio"
    Program ||--o{ PriceRevision : "historial de precio"
    SubscriptionTier ||--o{ PriceRevision : "historial de precio"

    SubscriptionTier ||--o{ Subscription : "vende"
    SubscriptionTier }o--o{ Course : "unlockedCourses"

    Student ||--o{ CreditNote : "titular de"
    Student ||--o{ Scholarship : "beneficiario de (vía enrollment)"

    Promotion ||--o{ PromotionBenefit : "define"
    Promotion ||--o{ PromotionRedemption : "califica a"
    PaymentPlanSelection ||--o| PromotionRedemption : "califica (solo la 1ra selección del enrollment)"
    PaymentPlanSelection ||--o{ Invoice : "genera bajo"
    PromotionBenefit ||--o{ InvoiceAdjustment : "referencia (para contar cuántas ya se aplicaron)"
```

*Fuera del diagrama por no tener FK directa a las entidades de arriba (documentadas igual en sus propias secciones más abajo): `CollectionsPolicy` (config global versionada, resuelta por fecha), `IncomingWebhookLog` (log de eventos de Mercado Pago), `BatchExecutionLog` y `BillingDailySnapshot` (observabilidad).*

### Pipeline de cálculo del importe (referencia rápida — detalle completo en `Invoice`, sección 6, y decisiones 30/40)

```mermaid
flowchart LR
    A["baseAmount\n(PriceRevision vigente)"] --> B["− SCHOLARSHIP\n(sobre baseAmount)"]
    B --> B2["− PROMOTION\n(sobre baseAmount, si califica)"]
    B2 --> C["− DISCOUNT manual\n(sobre baseAmount)"]
    C --> D["max(resultado, 0)\n= getAmountDue()"]
    D --> E["− PaymentAllocation\nconfirmadas"]
    E --> F["= getSaldoPendiente()"]
    F -->|"vence la gracia"| G["+ SURCHARGE\n(sobre getSaldoPendiente(), una sola vez)"]
    G --> H["nuevo getAmountDue()\nincluye el recargo"]
```

SCHOLARSHIP, PROMOTION y DISCOUNT son **aditivos e independientes entre sí** (cada uno se resuelve contra `baseAmount`, no contra el resultado del anterior — decisión 48, rechaza el modelo secuencial/multiplicativo de la tercera auditoría). SURCHARGE es el único paso que depende de un cálculo previo (`getSaldoPendiente()` en el momento de entrar en mora), y se aplica una sola vez.

> 🔷 **[MIGRADO → Fase 6.2]** — ver [[Fase 6.2 - Pagos y allocations]], sección "Transparencia de precio".

### Transparencia de precio para Administrativo/Director — decisión 61

**Pedido explícito**: todo lo que rodea la construcción de un precio tiene que ser explicable de forma intuitiva — poder discriminar, para una cuota puntual, exactamente cómo se llegó al monto final. No es un cálculo nuevo: es un DTO de presentación que ordena y le pone nombre humano-legible a datos que ya existen (`baseAmount`, cada `InvoiceAdjustment` con su `type`/`value`/`reason`/`appliedBy`, cada `PaymentAllocation`).

```
GET /invoices/{id}/price-breakdown          -> 200  ADMINISTRATIVO|DIRECTOR
GET /me/invoices/{id}/price-breakdown        -> 200  autoservicio alumno (lo propio)
```

```java
public record PriceBreakdownResponse(
        Long invoiceId, String feeType, String period, String priceRevisionDescription, BigDecimal baseAmount,
        List<PriceBreakdownLineResponse> adjustments,   // en el orden del pipeline de arriba: SCHOLARSHIP, PROMOTION, DISCOUNT, SURCHARGE
        BigDecimal amountDue, List<PriceBreakdownPaymentResponse> paymentsApplied, BigDecimal saldoPendiente, String status) {}
public record PriceBreakdownLineResponse(
        String type, BigDecimal amount, String humanLabel,   // ej. "Beca Juan Pérez — 30%", "Promoción: Semana del alumno", "Recargo automático"
        String source, LocalDateTime appliedAt) {}            // source: "Scholarship #42" / "Promotion #7 vía plan #12" / "Administrativo: Ana Gómez" / "Sistema (mora automática)"
public record PriceBreakdownPaymentResponse(Long paymentId, BigDecimal amount, String method, LocalDateTime paidAt) {}
```

`humanLabel`/`source` se arman en el service (no en el frontend) — cada `InvoiceAdjustment` ya sabe su `type`; el service resuelve el nombre según el tipo: `SCHOLARSHIP` → nombre y motivo de la `Scholarship`; `PROMOTION` → `Promotion.description` + qué `PaymentPlanSelection` la habilitó (para que se entienda por qué una cuota de un plan cambiado ya no la tiene, ver decisión 60); `DISCOUNT`/`WAIVE_DEBT` → quién lo cargó y por qué (`appliedBy`/`reason`, siempre presentes — decisión de auditoría sobre inmutabilidad/trazabilidad); `SURCHARGE` → "Sistema (mora automática)", sin `appliedBy` humano porque lo aplica el sweep.

### 1. Enums nuevos (`entity/`)

```java
public enum FeeType {
    TUITION, ENROLLMENT_FEE, SUBSCRIPTION_FEE,   // recurrentes, generados por InvoiceGenerationService
    EXAM_RIGHT, RETAKEN_SUBJECT_FEE, DEGREE_ISSUANCE, ADMINISTRATIVE_FEE   // ad-hoc (decisión 27), catálogo abierto a más
}
public enum PaymentPlanCadence { UPFRONT, MONTHLY }
public enum InvoiceStatus { PENDING, OVERDUE, PAID, WAIVED, CANCELLED }
public enum InvoiceAdjustmentType { SCHOLARSHIP, DISCOUNT, SURCHARGE, WAIVE_DEBT, PROMOTION }   // WAIVE_DEBT: condonación total auditada; PROMOTION: beneficio auto-aplicado por PromotionRedemption (decisión 59), nunca se confunde con un DISCOUNT manual
public enum PaymentMethod { CASH, TRANSFER, CARD, MERCADO_PAGO, CREDIT_BALANCE }   // CREDIT_BALANCE consume un CreditNote, decisión 26
public enum PaymentStatus { PENDING_GATEWAY_CONFIRMATION, CONFIRMED, REJECTED }   // el primero solo se usa para pagos iniciados por Mercado Pago, ver "Servicios de dominio"
public enum EnrollmentBillingStanding { UP_TO_DATE, OVERDUE, SUSPENDED, WITHDRAWN_FOR_NONPAYMENT }
public enum FiscalInvoiceStatus { EMISSION_PENDING, EMITTED, FAILED, VALIDATION_FAILED }   // VALIDATION_FAILED no se reintenta solo (decisión 37)
public enum SubscriptionStatus { ACTIVE, CANCELLED }
public enum CreditNoteStatus { AVAILABLE, PARTIALLY_CONSUMED, CONSUMED }
public enum WebhookProcessingStatus { PENDING, PROCESSED, IGNORED_OUT_OF_ORDER, FAILED }
public enum BatchStatus { SUCCESS, PARTIAL_FAILURE, FAILED }
public enum PromotionStatus { ACTIVE, CLOSED }
public enum CreditNoteReasonType { EARLY_WITHDRAWAL_UPFRONT_UNUSED, RETROACTIVE_SCHOLARSHIP, ADMINISTRATIVE_CORRECTION, OTHER }   // decisión 68 — discriminador tipado, no solo el texto libre de reason
```

Reemplazan por completo a `InvoiceStatus`/`PaymentStanding` (`entity/InvoiceStatus.java`, `entity/PaymentStanding.java`), que se eliminan. `PaymentMethod` ya existe (`entity/PaymentMethod.java`, valores `CASH,TRANSFER,CARD,OTHER`) — se reemplaza su contenido por el de arriba (se quita `OTHER` sin uso real, se agrega `MERCADO_PAGO`); si algo referenciaba `OTHER`, el grep de "Impacto en código existente" lo va a encontrar.

> 🔷 **[MIGRADO → Fase 6.1]** — secciones 2-8 (`PriceRevision` hasta `InvoiceAdjustment`) ya están en [[Fase 6.1 - Núcleo de facturación]].

### 2. `PriceRevision` (tabla `price_revision`)

```java
@Entity @Table(name = "price_revision")
public class PriceRevision {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    @ManyToOne @JoinColumn(name = "course_id") private Course course;               // exactamente una de las tres
    @ManyToOne @JoinColumn(name = "program_id") private Program program;
    @ManyToOne @JoinColumn(name = "subscription_tier_id") private SubscriptionTier subscriptionTier;
    @Enumerated(EnumType.STRING) @Column(name = "fee_type", nullable = false) private FeeType feeType;
    @Column(name = "description", nullable = false, length = 200) private String description;   // pedido explícito: "cada plan de precio debe tener alguna descripción" — ej. "Ajuste inflacionario agosto 2026"
    @Column(name = "monthly_amount", nullable = false) private BigDecimal monthlyAmount;
    @Column(name = "effective_from", nullable = false) private LocalDate effectiveFrom;
    @ManyToOne @JoinColumn(name = "created_by_id", nullable = false) private Person createdBy;
    @Column(name = "created_at", nullable = false) private LocalDateTime createdAt;
}
```

Resolución del precio vigente: `findTopByCourseIdAndFeeTypeAndEffectiveFromLessThanEqualOrderByEffectiveFromDesc` (análogo para `program`/`subscriptionTier`) — un solo query, sin cargar todo el historial.

### 3. `ProgramYearBillingTemplate` + fecha de matrícula (tablas `program_year_billing_template`, `program_year_billing_template_fee_date`)

```java
@Entity @Table(name = "program_year_billing_template")
public class ProgramYearBillingTemplate {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    @ManyToOne(optional = false) @JoinColumn(name = "program_id", nullable = false) private Program program;
    @ManyToOne(optional = false) @JoinColumn(name = "term_id", nullable = false) private Term term;
    @Column(name = "tuition_invoices_count", nullable = false) private Integer tuitionInvoicesCount; // ej. 10
    @ManyToOne(optional = false) @JoinColumn(name = "created_by_id", nullable = false) private Person createdBy;   // decisión 67
    @CreatedDate @Column(name = "created_at", nullable = false, updatable = false) private LocalDateTime createdAt;   // decisión 67
    @OneToMany(mappedBy = "template", cascade = CascadeType.ALL, orphanRemoval = true)
    private List<ProgramYearBillingTemplateFeeDate> enrollmentFeeDueDates;
}

@Entity @Table(name = "program_year_billing_template_fee_date")
public class ProgramYearBillingTemplateFeeDate {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    @ManyToOne(optional = false) @JoinColumn(name = "template_id", nullable = false) private ProgramYearBillingTemplate template;
    @Column(name = "due_date", nullable = false) private LocalDate dueDate;   // ej. 1-mar, 1-ago
}
```

Unique constraint `(program_id, term_id)` — una sola plantilla por carrera y año.

### 4. `PaymentPlanOption` (catálogo, tabla `payment_plan_option`)

```java
@Entity @Table(name = "payment_plan_option")
public class PaymentPlanOption {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    @ManyToOne @JoinColumn(name = "course_id") private Course course;                         // exactamente una de las tres
    @ManyToOne @JoinColumn(name = "program_id") private Program program;
    @ManyToOne @JoinColumn(name = "subscription_tier_id") private SubscriptionTier subscriptionTier;
    @Column(name = "description", nullable = false, length = 200) private String description;  // ej. "Pago semestral con descuento", visible al alumno al elegir
    @Enumerated(EnumType.STRING) @Column(name = "cadence", nullable = false) private PaymentPlanCadence cadence;
    @Column(name = "upfront_discount", columnDefinition = "jsonb") private MonetaryAdjustmentValue upfrontDiscount; // ver Value Object más abajo — nullable, solo tiene sentido si cadence = UPFRONT

    // Decisión nueva: la ventana de pago adelantado con descuento es un beneficio que el
    // Director puede prender/apagar por carrera y por año (Term), no una propiedad fija del
    // curso/carrera para siempre.
    @Column(name = "upfront_window_enabled", nullable = false) private boolean upfrontWindowEnabled;
    @Column(name = "upfront_window_start") private LocalDate upfrontWindowStart;   // nullable si upfrontWindowEnabled = false
    @Column(name = "upfront_window_end") private LocalDate upfrontWindowEnd;

    @ManyToOne(optional = false) @JoinColumn(name = "created_by_id", nullable = false) private Person createdBy;   // decisión 67
    @CreatedDate @Column(name = "created_at", nullable = false, updatable = false) private LocalDateTime createdAt;   // decisión 67
    @LastModifiedDate @Column(name = "updated_at", nullable = false) private LocalDateTime updatedAt;   // decisión 67 — se actualiza cuando el Director prende/apaga upfrontWindowEnabled
}
```

**Sobre la ventana de pago adelantado** (pedido nuevo: "fecha mínima y máxima para que el alumno pueda pagar el semestre/año adelantado, apagable por el Director, por carrera o por año"): se resuelve con `upfrontWindowEnabled`/`upfrontWindowStart`/`upfrontWindowEnd` en la `PaymentPlanOption` de cadencia `UPFRONT` — como cada `PaymentPlanOption` ya está asociada a un `Program` (y a través de `ProgramYearBillingTemplate` a un `Term` concreto), definirla ahí da control por carrera y por año sin entidad nueva. Si `upfrontWindowEnabled = false`, esa opción no aparece como elegible en `POST /program-enrollments/{id}/payment-plan` (`UpfrontWindowClosedException`, 409) aunque exista en el catálogo — el Director la apaga sin borrar la configuración de descuento, para poder reactivarla el año siguiente. Si está habilitada, la selección solo se acepta con `LocalDate.now()` entre `upfrontWindowStart` y `upfrontWindowEnd` inclusive.

**Sobre el alcance del bloque `UPFRONT`** (pedido nuevo: "un alumno paga 1 cuota anual y el año siguiente paga en cuotas" — mi diseño anterior limitaba el bloque `UPFRONT` a "hasta la próxima matrícula", es decir, siempre semestral; eso no alcanza para pagar el año completo de una vez): se generaliza — `PaymentPlanSelection.scopeMonths` (nuevo campo, `Integer`, ver punto 5) define explícitamente cuántos meses cubre ese bloque, elegido por el actor (Alumno/Administrativo) al momento de seleccionar el plan, validado contra lo que efectivamente queda del año según `ProgramYearBillingTemplate` (no puede pedir más meses de los que quedan, ni cruzar a un `Term` distinto). Pagar "el semestre" es `scopeMonths` = meses hasta la próxima matrícula; pagar "el año completo" es `scopeMonths` = todos los meses que restan del `Term`. Ambos son la misma mecánica con distinto valor, no dos casos especiales.

### 5. `PaymentPlanSelection` (tabla `payment_plan_selection`)

```java
@Entity @Table(name = "payment_plan_selection")
public class PaymentPlanSelection {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    @ManyToOne @JoinColumn(name = "course_enrollment_id") private CourseEnrollment courseEnrollment;     // exactamente una de las tres
    @ManyToOne @JoinColumn(name = "program_enrollment_id") private ProgramEnrollment programEnrollment;
    @ManyToOne @JoinColumn(name = "subscription_id") private Subscription subscription;
    @ManyToOne(optional = false) @JoinColumn(name = "payment_plan_option_id", nullable = false) private PaymentPlanOption paymentPlanOption;
    @Column(name = "effective_from", nullable = false) private YearMonth effectiveFrom;
    @Column(name = "effective_to") private YearMonth effectiveTo;   // null = vigente hasta que otra selección la reemplace
    @Column(name = "scope_months") private Integer scopeMonths;   // solo si paymentPlanOption.cadence = UPFRONT — cuántos meses cubre este bloque (semestre, año, o los que resten)
    // Decisión 67: quién eligió el plan (Alumno o Administrativo en su nombre) y cuándo — dato crítico,
    // es lo que decide si una Promotion califica (decisión 60, la ventana se evalúa contra la fecha
    // de matriculación, pero la elegibilidad de ESTA selección puntual depende de que sea la primera).
    @ManyToOne(optional = false) @JoinColumn(name = "created_by_id", nullable = false) private Person createdBy;
    @CreatedDate @Column(name = "created_at", nullable = false, updatable = false) private LocalDateTime createdAt;
}
```

Validación de `scopeMonths` (en el service de alta, no en la DB): no puede exceder los meses que quedan entre `effectiveFrom` y el fin del `Term` vigente según `ProgramYearBillingTemplate` — se rechaza con `InvalidPaymentPlanScopeException` (400) si lo excede, evitando que alguien "adelante" facturación de un año que todavía ni existe como plantilla.

Invariante de negocio (validado en el service, no en la DB): para `CourseEnrollment` solo puede existir una `PaymentPlanSelection` en toda la vida del enrollment — el service de alta rechaza una segunda con una excepción de dominio (`CoursePaymentPlanAlreadySetException`). Para `ProgramEnrollment` se permiten varias, pero nunca solapadas en el tiempo (constraint de aplicación: al insertar una nueva, se cierra la anterior seteando su `effectiveTo`).

### 6. `Invoice` — Aggregate Root (tabla `invoice`)

```java
@Entity @Table(name = "invoice")
public class Invoice {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    @Version private Long version;
    @ManyToOne @JoinColumn(name = "course_enrollment_id") private CourseEnrollment courseEnrollment;   // exactamente una de las tres
    @ManyToOne @JoinColumn(name = "program_enrollment_id") private ProgramEnrollment programEnrollment;
    @ManyToOne @JoinColumn(name = "subscription_id") private Subscription subscription;
    // Bajo qué PaymentPlanSelection nació — nullable porque las ad-hoc (EXAM_RIGHT, etc.) no pasan por
    // ningún plan. Necesario para que una Promotion atada a una selección puntual (decisión 60) sepa
    // exactamente qué cuotas cuentan para su cupo, y para que el price-breakdown (decisión 61) explique
    // "esta cuota nació bajo el plan X".
    @ManyToOne @JoinColumn(name = "payment_plan_selection_id") private PaymentPlanSelection paymentPlanSelection;
    @Enumerated(EnumType.STRING) @Column(name = "fee_type", nullable = false) private FeeType feeType;
    @Column(name = "period", nullable = false) private YearMonth period;         // a qué mes corresponde
    @Column(name = "due_date", nullable = false) private LocalDate dueDate;
    @Column(name = "base_amount", nullable = false) private BigDecimal baseAmount;   // snapshot del PriceRevision al generarse
    @Enumerated(EnumType.STRING) @Column(name = "status", nullable = false) private InvoiceStatus status;
    @CreatedDate @Column(name = "created_at", nullable = false, updatable = false) private LocalDateTime createdAt;
    @LastModifiedDate @Column(name = "updated_at", nullable = false) private LocalDateTime updatedAt;   // decisión 67 — el status cambia varias veces en su vida (PENDING→OVERDUE→PAID)
    // Auditoría de la cancelación (recomendación de la auditoría externa — hoy no existía ningún rastro
    // de quién canceló una cuota ni por qué, ej. al dar de baja voluntaria).
    @ManyToOne @JoinColumn(name = "cancelled_by_id") private Person cancelledBy;
    @Column(name = "cancelled_reason", length = 500) private String cancelledReason;
    @Column(name = "cancelled_at") private LocalDateTime cancelledAt;
    // Contexto académico opcional, solo relevante para ad-hoc EXAM_RIGHT/RETAKEN_SUBJECT_FEE (decisión 53).
    @ManyToOne @JoinColumn(name = "subject_id") private Subject subject;
    @ManyToOne @JoinColumn(name = "exam_board_registration_id") private ExamBoardRegistration examBoardRegistration;

    @OneToMany(mappedBy = "invoice", cascade = CascadeType.ALL, orphanRemoval = true)
    private List<InvoiceAdjustment> adjustments;
    @OneToMany(mappedBy = "invoice", cascade = CascadeType.ALL, orphanRemoval = true)
    private List<PaymentAllocation> allocations;

    // Método propio del agregado — nunca se calcula afuera ni se persiste como columna aparte.
    public BigDecimal getAmountDue() {
        BigDecimal neto = baseAmount.add(adjustments.stream().map(InvoiceAdjustment::signedAmount)
                .reduce(BigDecimal.ZERO, BigDecimal::add));
        return neto.max(BigDecimal.ZERO);   // decisión 8: nunca negativo
    }

    public BigDecimal getSaldoPendiente() {
        BigDecimal aplicado = allocations.stream().map(PaymentAllocation::getAmountApplied)
                .reduce(BigDecimal.ZERO, BigDecimal::add);
        return getAmountDue().subtract(aplicado);
    }

    // Decisión 30 (auditoría externa, ronda 1): SCHOLARSHIP/DISCOUNT se resuelven contra baseAmount
    // (orden-independientes entre sí). Decisión 40 (auditoría, ronda 2 — corrige la ronda anterior):
    // SURCHARGE se resuelve contra getSaldoPendiente() calculado ANTES de agregarlo, no contra
    // getAmountDue() — un pago PARCIAL ya hecho antes de entrar en mora también tiene que descontarse de
    // la base del recargo. Con getAmountDue() (sin restar allocations), un alumno que debía $10.000, pagó
    // $4.000 el mismo día del vencimiento y recién después entró en mora, hubiera recibido el recargo
    // sobre los $10.000 originales en vez de sobre los $6.000 que efectivamente seguía debiendo.
    // Decisión 31: cualquier ajuste que deje getSaldoPendiente() en cero transiciona a WAIVED solo.
    public void aplicarAjuste(InvoiceAdjustmentType type, MonetaryAdjustmentValue value, String reason, Person appliedBy) {
        aplicarAjuste(type, value, reason, appliedBy, null);
    }

    public void aplicarAjuste(InvoiceAdjustmentType type, MonetaryAdjustmentValue value, String reason, Person appliedBy, PromotionBenefit promotionBenefit) {
        BigDecimal base = (type == InvoiceAdjustmentType.SURCHARGE) ? getSaldoPendiente() : this.baseAmount;
        adjustments.add(new InvoiceAdjustment(this, type, value, base, reason, appliedBy, LocalDateTime.now(), promotionBenefit));
        if (getSaldoPendiente().compareTo(BigDecimal.ZERO) == 0 && status == InvoiceStatus.PENDING) {
            status = InvoiceStatus.WAIVED;
        }
    }
}
```

Constraint de integridad (migración): `CHECK` de exactamente una de las tres FKs no nula, análogo en `PaymentPlanOption` y `PaymentPlanSelection` (course/program/subscriptionTier o course_enrollment/program_enrollment/subscription según corresponda).

**Validación de no-duplicación entre `UPFRONT` y `MONTHLY`** (pedido explícito: "si paga el plan semestral no tenemos que generar 5 cuotas [de más], si paga el anual no tenemos que generar 10 invoices [de más] — cómo lo vamos a validar, lo tenemos que definir"): no alcanza con que `InvoiceGenerationService` chequee "ya existe" solo del lado que está generando en ese momento — se agrega un **unique constraint a nivel de base de datos**: `(course_enrollment_id, program_enrollment_id, subscription_id, fee_type, period)` no puede repetirse. Como exactamente una de las tres FKs es no nula (constraint de arriba), esto equivale a "un mismo billable no puede tener dos `Invoice` `TUITION` para el mismo mes" — sin importar si una se intentó crear por el camino `UPFRONT` (bloque de 5 o 10 meses de una) y la otra por el camino `MONTHLY` (mes a mes) en una corrida posterior del sweep. Es la misma garantía que ya usa el proyecto para otros casos de "esto no se puede duplicar" (índice único parcial de `GraduationRequest`, ver [[Spec - Procesos administrativos y financieros]]): la regla vive en el dato, no solo en el service, que puede tener bugs o correr en paralelo. `InvoiceGenerationService`, en cualquiera de las dos ramas, envuelve el `save` en el mismo patrón `try/saveAndFlush/catch DataIntegrityViolationException` ya usado en `ProgramSubjectService`/`ExamBoardRegistrationService` — si el constraint salta (carrera entre dos corridas del sweep, o un mes que un bloque `UPFRONT` ya cubrió), no se lanza una excepción al usuario: se lo trata como no-op idempotente, exactamente el comportamiento esperado.

### 7. `MonetaryAdjustmentValue` — Value Object para "monto fijo o porcentaje, nunca los dos"

Pedido explícito: "la beca y los descuentos pueden ser porcentual o fijo, y tenemos que tener value objects que no permitan mezclar eso". Antes lo resolvía con dos columnas nullable + un `if` en `signedAmount()` — funcionalmente correcto (el `CHECK` de la migración ya impedía cargar los dos), pero no es un Value Object real: la regla "sos uno de los dos, nunca ambos, y sabés resolverte solo contra una base" quedaba repartida entre la entidad y la migración. Se modela como una jerarquía sellada, embebida (no una tabla propia — es un valor, no una entidad con identidad):

```java
public sealed interface MonetaryAdjustmentValue permits FixedAmount, PercentageAmount {
    BigDecimal resolve(BigDecimal baseAmount);   // cada implementación sabe resolverse sola, nadie más pregunta "¿sos porcentaje o monto?"

    record FixedAmount(BigDecimal amount) implements MonetaryAdjustmentValue {
        public FixedAmount {
            if (amount == null || amount.signum() < 0) throw new IllegalArgumentException("amount debe ser positivo");
        }
        public BigDecimal resolve(BigDecimal baseAmount) { return amount; }
    }

    record PercentageAmount(BigDecimal percentage) implements MonetaryAdjustmentValue {
        public PercentageAmount {
            if (percentage == null || percentage.signum() < 0 || percentage.compareTo(BigDecimal.ONE) > 0)
                throw new IllegalArgumentException("percentage debe estar entre 0 y 1");
        }
        public BigDecimal resolve(BigDecimal baseAmount) { return baseAmount.multiply(percentage).setScale(2, RoundingMode.HALF_UP); }   // decisión 58 — ARS, scale 2, HALF_UP siempre
    }
}
```

Persistencia: `@Convert` con un `AttributeConverter<MonetaryAdjustmentValue, String>` propio (serializa a JSON `{"type":"FIXED","amount":500}` / `{"type":"PERCENTAGE","percentage":0.30}` en una sola columna `jsonb`) — evita las dos columnas nullable + `CHECK` de la versión anterior, y hace estructuralmente imposible construir un valor mixto o vacío (el constructor de cada `record` valida solo, y no existe un tercer constructor que acepte ambos). Reemplaza `amount`/`percentage` en `InvoiceAdjustment`, `Scholarship` y `PaymentPlanOption.upfrontDiscount` (ya reflejado en el punto 4).

### 8. `InvoiceAdjustment` (tabla `invoice_adjustment`)

```java
@Entity @Table(name = "invoice_adjustment")
public class InvoiceAdjustment {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    @ManyToOne(optional = false) @JoinColumn(name = "invoice_id", nullable = false) private Invoice invoice;
    @Enumerated(EnumType.STRING) @Column(name = "type", nullable = false) private InvoiceAdjustmentType type;
    @Convert(converter = MonetaryAdjustmentValueConverter.class)
    @Column(name = "value", nullable = false, columnDefinition = "jsonb") private MonetaryAdjustmentValue value;
    // Snapshot de la base contra la que se resolvió value en el momento de aplicarse (decisión 30): para
    // SCHOLARSHIP/DISCOUNT es invoice.baseAmount; para SURCHARGE es invoice.getAmountDue() calculado
    // ANTES de este ajuste. Se guarda, no se recalcula después, para que un ajuste ya aplicado nunca cambie
    // de valor si baseAmount u otros ajustes cambian más adelante (inmutabilidad del historial).
    @Column(name = "resolved_base", nullable = false) private BigDecimal resolvedBase;
    @Column(name = "reason", length = 500, nullable = false) private String reason;
    @ManyToOne @JoinColumn(name = "applied_by_id") private Person appliedBy;   // null = aplicado por el sistema (ej. SURCHARGE del sweep, o PROMOTION auto-aplicada)
    // Solo se completa cuando type = PROMOTION — permite contar "cuántas veces ya se aplicó este benefit a
    // este billable" sin un contador mutable aparte (decisión 59, ver InvoiceFactory).
    @ManyToOne @JoinColumn(name = "promotion_benefit_id") private PromotionBenefit promotionBenefit;
    @Column(name = "applied_at", nullable = false) private LocalDateTime appliedAt;

    public BigDecimal signedAmount() {
        BigDecimal magnitud = value.resolve(resolvedBase);
        return type == InvoiceAdjustmentType.SURCHARGE ? magnitud : magnitud.negate();
    }
}
```

### 9. `Payment` + `PaymentAllocation` (tablas `payment`, `payment_allocation`)

> 🔷 **[MIGRADO → Fase 6.2]** — secciones 9-10 (`Payment`/`PaymentAllocation`, `CollectionsPolicy`) ya están en [[Fase 6.2 - Pagos y allocations]].

```java
@Entity @Table(name = "payment")
public class Payment {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    @Version private Long version;
    @Column(name = "amount", nullable = false) private BigDecimal amount;
    @Enumerated(EnumType.STRING) @Column(name = "method", nullable = false) private PaymentMethod method;
    @ManyToOne(optional = false) @JoinColumn(name = "registered_by_id", nullable = false) private Person registeredBy;
    @Column(name = "paid_at", nullable = false) private LocalDateTime paidAt;
    @Enumerated(EnumType.STRING) @Column(name = "status", nullable = false) private PaymentStatus status;
    @Column(name = "rejection_reason", length = 500) private String rejectionReason;
    @Column(name = "external_reference") private String externalReference;   // id de transacción de Mercado Pago
    @Column(name = "card_installments") private Integer cardInstallments;   // decisión 66 — informativo, nunca dispara lógica de facturación
    @Column(name = "notes", length = 500) private String notes;
    // Decisión 67: paidAt sigue siendo "cuándo se completó el pago" (puede ser horas después de creado,
    // si es Mercado Pago esperando webhook) — createdAt/updatedAt son el rastro genérico de auditoría.
    @CreatedDate @Column(name = "created_at", nullable = false, updatable = false) private LocalDateTime createdAt;
    @LastModifiedDate @Column(name = "updated_at", nullable = false) private LocalDateTime updatedAt;

    @OneToMany(mappedBy = "payment", cascade = CascadeType.ALL, orphanRemoval = true)
    private List<PaymentAllocation> allocations;
}

@Entity @Table(name = "payment_allocation")
public class PaymentAllocation {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    @ManyToOne(optional = false) @JoinColumn(name = "payment_id", nullable = false) private Payment payment;
    @ManyToOne(optional = false) @JoinColumn(name = "invoice_id", nullable = false) private Invoice invoice;
    @Column(name = "amount_applied", nullable = false) private BigDecimal amountApplied;
    @CreatedDate @Column(name = "created_at", nullable = false, updatable = false) private LocalDateTime createdAt;   // decisión 67 — append-only, sin updatedAt
}
```

Unique `(payment_id, invoice_id)` — un pago no puede tener dos allocations contra la misma cuota (se corrige editando el monto, no duplicando la fila).

### 10. `CollectionsPolicy` (tabla `collections_policy`)

```java
@Entity @Table(name = "collections_policy")
public class CollectionsPolicy {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    @Column(name = "grace_period_days", nullable = false) private Integer gracePeriodDays;        // default 10
    @Column(name = "surcharge_percentage", nullable = false) private BigDecimal surchargePercentage;
    @Column(name = "suspension_after_days", nullable = false) private Integer suspensionAfterDays; // ej. 30 desde el vencimiento
    @Column(name = "withdrawal_after_days", nullable = false) private Integer withdrawalAfterDays;  // ej. 60
    @Column(name = "effective_from", nullable = false) private LocalDate effectiveFrom;   // desde cuándo RIGE — puede ser una fecha futura
    @ManyToOne(optional = false) @JoinColumn(name = "created_by_id", nullable = false) private Person createdBy;
    @CreatedDate @Column(name = "created_at", nullable = false, updatable = false) private LocalDateTime createdAt;   // decisión 67 — cuándo se CARGÓ, distinto de effectiveFrom
}
```

Resolución de vigente: misma query pattern que `PriceRevision` (`findTopByEffectiveFromLessThanEqualOrderByEffectiveFromDesc`).

> 🔷 **[MIGRADO → Fase 6.3]** — ver [[Fase 6.3 - Mora, suspensión y baja automática]].

### 11. `EnrollmentBillingStanding` — columna agregada, no tabla nueva

Se agrega la columna `billing_standing varchar(30) not null default 'UP_TO_DATE'` a `course_enrollment`, `program_enrollment` y a la tabla nueva `subscription` — no se crea una entidad aparte, es un campo más de cada una de las tres, mantenido por `EnrollmentBillingComplianceSweepService`. Se agrega también `billing_standing_updated_at timestamp(6)` a las tres (decisión 67) — sin esto, un cambio de `UP_TO_DATE` a `SUSPENDED` no dejaba ningún rastro de cuándo pasó, solo el valor actual.

> 🔷 **[MIGRADO → Fase 6.4]** — ver [[Fase 6.4 - Becas, descuentos y deuda global]].

### 12. `Scholarship` (tabla `scholarship`)

```java
@Entity @Table(name = "scholarship")
public class Scholarship {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    @ManyToOne @JoinColumn(name = "course_enrollment_id") private CourseEnrollment courseEnrollment;   // exactamente una de las tres
    @ManyToOne @JoinColumn(name = "program_enrollment_id") private ProgramEnrollment programEnrollment;
    @ManyToOne @JoinColumn(name = "subscription_id") private Subscription subscription;
    @Convert(converter = MonetaryAdjustmentValueConverter.class)
    @Column(name = "value", nullable = false, columnDefinition = "jsonb") private MonetaryAdjustmentValue value;   // ver punto 7 — mismo Value Object que InvoiceAdjustment
    @Column(name = "reason", length = 500, nullable = false) private String reason;
    @Column(name = "valid_from", nullable = false) private LocalDate validFrom;
    @Column(name = "valid_until") private LocalDate validUntil;      // null = sin vencimiento
    @ManyToOne(optional = false) @JoinColumn(name = "granted_by_id", nullable = false) private Person grantedBy;
    @CreatedDate @Column(name = "granted_at", nullable = false, updatable = false) private LocalDateTime grantedAt;   // decisión 67 — cuándo se otorgó de verdad, distinto de validFrom (que puede ser retroactivo)
}
```

> 🔷 **[MIGRADO → Fase 6.6]** — ver [[Fase 6.6 - Notas de crédito]].

### 12.b `CreditNote` + `CreditApplication` (tablas `credit_note`, `credit_application`) — auditoría, decisiones 25-26

```java
@Entity @Table(name = "credit_note")
public class CreditNote {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    @ManyToOne(optional = false) @JoinColumn(name = "student_id", nullable = false) private Student student;   // no atado a un enrollment puntual — se puede usar en un ciclo/carrera futura
    @Column(name = "amount", nullable = false) private BigDecimal amount;         // monto original de la nota
    // Decisión 68 (research sobre partners-subscription-api de Mercado Libre): el motivo no es solo texto
    // libre para humanos — es un discriminador tipado que puede gobernar efectos automáticos futuros. Ej.:
    // un reembolso real que se implemente más adelante (pregunta abierta 5 de la spec funcional) puede
    // necesitar tratamiento distinto según sea ADMINISTRATIVE_CORRECTION (error nuestro, se corrige solo)
    // vs. EARLY_WITHDRAWAL_UPFRONT_UNUSED (crédito real que el alumno se ganó, no un error a revertir).
    @Enumerated(EnumType.STRING) @Column(name = "reason_type", nullable = false) private CreditNoteReasonType reasonType;
    @Column(name = "reason", length = 500, nullable = false) private String reason;   // detalle humano, sigue existiendo — reasonType no lo reemplaza, lo complementa
    @Enumerated(EnumType.STRING) @Column(name = "status", nullable = false) private CreditNoteStatus status;
    @ManyToOne(optional = false) @JoinColumn(name = "created_by_id", nullable = false) private Person createdBy;
    @CreatedDate @Column(name = "created_at", nullable = false, updatable = false) private LocalDateTime createdAt;
    @LastModifiedDate @Column(name = "updated_at", nullable = false) private LocalDateTime updatedAt;   // decisión 67 — el status cambia (AVAILABLE→PARTIALLY_CONSUMED→CONSUMED)

    // Las Invoice PAID que generaron este crédito (ej. las cuotas 4-10 de un UPFRONT con baja en el mes 3)
    // — solo trazabilidad, esas Invoice NUNCA se modifican (decisión 25, inmutabilidad del pago).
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
    @CreatedDate @Column(name = "created_at", nullable = false, updatable = false) private LocalDateTime createdAt;   // decisión 67 — append-only, sin updatedAt
}
```

Mismo patrón exacto que `PaymentAllocation` (decisión 3), aplicado a una fuente de "plata" distinta (un crédito interno en vez de un cobro real) — reutiliza la misma forma en vez de inventar una tercera.

> 🔷 **[MIGRADO → Fase 6.5]** — ver [[Fase 6.5 - Promociones]].

### 12.c Promociones (`Promotion`, `PromotionBenefit`, `PromotionRedemption`) — decisión 59, atadura al plan decisión 60

**El problema que resuelve, en una línea**: el Director quiere poder decir "durante esta semana, quien se inscriba a esta carrera se lleva 10% de descuento en sus primeras 3 cuotas y 50% en la matrícula" — una oferta pública con **ventana de elegibilidad** (cuándo hay que inscribirse para calificar), cuyo **beneficio se extiende en el tiempo** sobre cuotas que ni siquiera existen todavía cuando la promoción se cierra.

**Por qué no es lo mismo que `Scholarship`**: una `Scholarship` la otorga el Administrativo a mano, alumno por alumno, después de que ya está inscripto — es reactiva. Una `Promotion` es una regla pública que el sistema evalúa **solo** — un alumno nunca "recibe" una promoción a mano, se la auto-aplica si su fecha de inscripción cae dentro de la ventana — la diferencia de fondo entre "beneficio otorgado" y "oferta a la que calificás sola".

**Decisión 60 — el beneficio queda atado al `PaymentPlanSelection`, no al enrollment.** Confirmado explícitamente con el dueño del producto: si el alumno cambia su forma de pago (ej. de `MONTHLY` a `UPFRONT`) después de haber calificado para una promoción, **pierde lo que le quedaba del beneficio** — la promoción es una condición del plan de pago con el que se inscribió, no un beneficio portable del alumno. Esto cambia la relación de `PromotionRedemption`: en vez de colgar del enrollment entero, cuelga de **una `PaymentPlanSelection` puntual** (la primera que tuvo ese enrollment) — y cada `Invoice` necesita saber bajo qué `PaymentPlanSelection` nació, para poder cortar el beneficio en el momento exacto en que empieza una selección nueva.

```java
@Entity @Table(name = "promotion")
public class Promotion {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    @Column(name = "description", nullable = false, length = 200) private String description;   // ej. "Semana del estudiante 2026" — igual que PriceRevision/PaymentPlanOption, toda config tiene descripción
    @ManyToOne @JoinColumn(name = "course_id") private Course course;              // exactamente una de las tres — mismo alcance que PaymentPlanOption
    @ManyToOne @JoinColumn(name = "program_id") private Program program;
    @ManyToOne @JoinColumn(name = "subscription_tier_id") private SubscriptionTier subscriptionTier;
    @Column(name = "eligibility_valid_from", nullable = false) private LocalDate eligibilityValidFrom;   // la "ventana de 1 semana": desde
    @Column(name = "eligibility_valid_to", nullable = false) private LocalDate eligibilityValidTo;       // hasta
    @Enumerated(EnumType.STRING) @Column(name = "status", nullable = false) private PromotionStatus status;   // ACTIVE|CLOSED — el Director puede cerrarla antes de eligibilityValidTo
    @ManyToOne(optional = false) @JoinColumn(name = "created_by_id", nullable = false) private Person createdBy;
    @CreatedDate @Column(name = "created_at", nullable = false, updatable = false) private LocalDateTime createdAt;   // decisión 67
    // Decisión 67 — cerrar una promoción antes de tiempo (POST /promotions/{id}/close) es una decisión del
    // Director con impacto real (corta la elegibilidad para todos los que se inscriban después) y no tenía
    // NINGÚN rastro de quién ni cuándo — el caso más claro de "algo excepcional sin auditar" del pedido.
    @ManyToOne @JoinColumn(name = "closed_by_id") private Person closedBy;   // null mientras status = ACTIVE
    @Column(name = "closed_at") private LocalDateTime closedAt;

    @OneToMany(mappedBy = "promotion", cascade = CascadeType.ALL, orphanRemoval = true)
    private List<PromotionBenefit> benefits;
}

@Entity @Table(name = "promotion_benefit")
public class PromotionBenefit {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    @ManyToOne(optional = false) @JoinColumn(name = "promotion_id", nullable = false) private Promotion promotion;
    @Enumerated(EnumType.STRING) @Column(name = "fee_type", nullable = false) private FeeType feeType;   // a qué tipo de cuota aplica: TUITION, ENROLLMENT_FEE, ...
    @Convert(converter = MonetaryAdjustmentValueConverter.class)
    @Column(name = "value", nullable = false, columnDefinition = "jsonb") private MonetaryAdjustmentValue value;   // mismo VO de siempre — 10%, o un monto fijo
    @Column(name = "invoice_scope_count") private Integer invoiceScopeCount;   // "las primeras 3 cuotas" = 3; null = todas las que se generen de ese feeType bajo el mismo plan, sin límite
}

@Entity @Table(name = "promotion_redemption")
public class PromotionRedemption {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    @ManyToOne(optional = false) @JoinColumn(name = "promotion_id", nullable = false) private Promotion promotion;
    // Decisión 60: UNA PaymentPlanSelection puntual, no el enrollment — si esa selección se cierra
    // (el alumno cambia de plan), la promoción no se traslada a la selección nueva.
    @OneToOne(optional = false) @JoinColumn(name = "payment_plan_selection_id", nullable = false, unique = true) private PaymentPlanSelection paymentPlanSelection;
    @Column(name = "redeemed_at", nullable = false) private LocalDateTime redeemedAt;   // = fecha de matriculación (no la fecha de la selección — ver más abajo)
}
```

**Dónde y cuándo se decide "este alumno califica"** — se evalúa contra la **fecha de matriculación** (`enrollmentDate`, ya congelada en el enrollment), pero el `PromotionRedemption` recién puede crearse cuando existe una `PaymentPlanSelection` real a la cual atarlo. Como la primera `PaymentPlanSelection` de un enrollment se crea en un paso separado (`POST .../payment-plan`, elegido por el Alumno/Administrativo después de matricularse — ver "Elección del plan de pago" en la spec funcional), el chequeo va ahí, no en `matricular`:

```
función seleccionarPlanDePago(billable: BillableEnrollment, request: SelectPaymentPlanRequest):   // PaymentPlanSelectionService, hook nuevo
    esLaPrimeraSelecciónDeEsteEnrollment := paymentPlanSelectionRepository.findByBillable(billable).isEmpty()
    selección := ... (alta normal de PaymentPlanSelection, sin cambios en esa parte)

    si esLaPrimeraSelecciónDeEsteEnrollment:   // decisión 60 — solo la primera selección puede calificar, nunca una posterior
        promoción := promotionRepository.findActiveByScopeAndDateInWindow(course/program, fechaElegibilidad = billable.enrollmentDate)
        si promoción existe:
            // Solo la primera promoción vigente que matchea — no se combinan dos promociones entre sí en esta fase.
            promotionRedemptionRepository.save(new PromotionRedemption(promoción, selección, redeemedAt = now()))
    devolver selección
```

**Cómo se aplica sobre cuotas que todavía no existen — la pregunta central que hiciste.** No se aplica nada en el momento de elegir el plan más allá de crear el `PromotionRedemption` (que es solo "esta selección de plan calificó", no todavía un descuento). El descuento real nace recién cuando `InvoiceFactory` genera cada `Invoice` bajo esa selección — exactamente el mismo momento en que ya se consulta si hay una `Scholarship` activa:

```
función crear(billable: BillableEnrollment, selección: PaymentPlanSelection, feeType, period: YearMonth, dueDate):   // InvoiceFactory, versión final
    precio := priceRevisionRepository.resolverVigente(billable, feeType, period)
    invoice := new Invoice(billable, selección, feeType, period, dueDate, baseAmount = precio, status = PENDING)   // invoice.paymentPlanSelection = selección, decisión 60

    becaActiva := scholarshipRepository.buscarVigente(billable, period)
    si becaActiva existe:
        invoice.aplicarAjuste(SCHOLARSHIP, becaActiva.value, becaActiva.reason, appliedBy = null)

    redemption := promotionRedemptionRepository.findByPaymentPlanSelection(selección)   // ver decisión 60 — atado a ESTA selección, no al billable
    si redemption existe:
        para cada benefit en redemption.promotion.benefits donde benefit.feeType == feeType:
            // El conteo se acota a Invoice de la MISMA selección — si el alumno vuelve a este plan
            // después de haber pasado por otro, esa selección nueva es una fila distinta sin redemption,
            // así que este conteo nunca "revive" un beneficio ya cortado.
            yaAplicadas := invoiceRepository.countByPaymentPlanSelectionAndFeeTypeAndPromotionBenefit(selección, feeType, benefit)
            si benefit.invoiceScopeCount == null O yaAplicadas < benefit.invoiceScopeCount:
                invoice.aplicarAjuste(PROMOTION, benefit.value, "Promoción: " + redemption.promotion.description, appliedBy = null, promotionBenefit = benefit)

    intentar: devolver invoiceRepository.saveAndFlush(invoice)
    capturar DataIntegrityViolationException: devolver null
```

**Por qué el conteo de "cuántas ya se aplicó" se calcula, no se guarda como un contador mutable**: mismo criterio que `getSaldoPendiente()` o `getAmountDue()` en toda esta spec — un contador aparte se puede desincronizar de la realidad (¿qué pasa si una de esas 3 `Invoice` se cancela después? ¿el contador baja solo?). Contar cuántas `InvoiceAdjustment(PROMOTION)` referenciando ese `benefit`, dentro de la misma `PaymentPlanSelection`, existen ya es siempre la verdad, sin mantenimiento.

**El resultado que pediste — "el alumno tiene que poder tener los 3 descuentos en sus cuotas, y luego el monto total"**: cada una de las primeras 3 `Invoice TUITION` de ese alumno (mientras siga bajo la misma selección de plan) nace con su propio `InvoiceAdjustment(PROMOTION, 10%)` — tres filas independientes, cada una en su propia cuota — y la `Invoice ENROLLMENT_FEE` correspondiente nace con su `InvoiceAdjustment(PROMOTION, 50%)`. El "monto total" no es un cálculo nuevo: `getAmountDue()` de cada cuota ya suma todos sus ajustes (igual que con becas, descuentos o recargos) — una `Promotion` no le agrega ninguna regla nueva al motor de cálculo, solo un origen más para el mismo tipo de fila que ya existía.

Se agrega `InvoiceAdjustmentType.PROMOTION` (ver enums) para que quede trazable de dónde vino cada descuento en la vista 360° — nunca se confunde con un `DISCOUNT` manual del Administrativo o una `SCHOLARSHIP` otorgada a mano.

**Desglose para Administrativo/Director**: `GET /invoices/{id}/price-breakdown` (decisión 61, ver "Diseño técnico → Transparencia de precio") — cada `InvoiceAdjustment(PROMOTION)` en el desglose muestra el nombre de la promoción (`Promotion.description`) y a qué `PaymentPlanSelection` está atado, para que quede visualmente claro por qué una cuota tiene el descuento y otra (de un plan cambiado) no.

### Decisiones agregadas después de cerrar `Promotion` (62-64) — deuda global, desglose de un pago agrupado, beneficio perdido

> 🔷 **[MIGRADO → Fase 6.4]** — ver [[Fase 6.4 - Becas, descuentos y deuda global]]. (Decisiones 63-64 de este bloque se migran en fases 6.11 y 6.5 respectivamente.)

**Decisión 62 — deuda global bloquea cualquier alta nueva, no solo la reincorporación a la misma carrera.** Generaliza la decisión 22: un alumno con **cualquier** `Invoice` `OVERDUE` en **cualquiera** de sus enrollments (activos o dados de baja) no puede matricularse en nada nuevo — otra carrera, otro curso, lo que sea — hasta que esa deuda se pague o el Director la condone. `EnrollmentReinstatementService` se renombra conceptualmente a **`StudentDebtResolutionService`** (mismo mecanismo `SALDAR`/`CONDONAR`, decisión 22 original, ahora operando sobre **todas** las `Invoice` `OVERDUE` del alumno, no solo las del enrollment que se está reincorporando):

```
función verificarSinDeuda(studentId):   // hook al inicio de ProgramEnrollmentService.matricular y CourseEnrollmentService.matricular, para TODA alta, no solo reincorporaciones
    tieneDeuda := invoiceRepository.existsByStudentAndStatus(studentId, OVERDUE)   // en cualquier enrollment del alumno, pasado o presente
    si tieneDeuda: lanzar StudentInDebtException(studentId)
```

`OutstandingDebtBlocksReenrollmentException` se reemplaza por `StudentInDebtException` (409) — mismo HTTP, alcance más amplio. El bloqueo dispara en `OVERDUE`, no en `PENDING` (una cuota recién generada, todavía dentro del período de gracia, no es "no estar al día" — bloquear ahí sería más estricto de lo que se pidió). **Pregunta abierta**: ¿el umbral correcto es `OVERDUE` (cualquier mora, por chica que sea) o recién `SUSPENDED` (mora sostenida)? Se implementa con `OVERDUE` por ser la lectura literal de "no está al día", pero es un umbral discutible — ver spec funcional, pregunta abierta nueva.

**Decisión 63 — desglose de un pago que cubrió varias cuotas a la vez, no solo cuota por cuota.** Pedido explícito: "si hizo un pago semestral con descuento porque tenía 3 cuotas con descuento, tengo que poder ver que las primeras 3 tenían 10% y las otras 3 no." El `price-breakdown` (decisión 61) ya resuelve esto para **una** cuota — se agrega el mismo desglose a nivel de **un `Payment`** agrupado, listando cada `Invoice` que cubrió con su propio detalle:

```
GET /payments/{id}/breakdown          -> 200  ADMINISTRATIVO|DIRECTOR
GET /me/payments/{id}/breakdown       -> 200  autoservicio alumno
```
```java
public record PaymentBreakdownResponse(
        Long paymentId, BigDecimal totalAmount, String method, LocalDateTime paidAt,
        List<PaymentBreakdownInvoiceResponse> invoices) {}   // una fila por cada Invoice que este Payment ayudó a saldar
public record PaymentBreakdownInvoiceResponse(
        Long invoiceId, String period, BigDecimal baseAmount, BigDecimal totalAdjustments,
        BigDecimal netAmount, BigDecimal amountAppliedByThisPayment, List<PriceBreakdownLineResponse> adjustments) {}
```
No es un cálculo nuevo: recorre las `PaymentAllocation` de ese `Payment` y arma, para cada `Invoice` referenciada, el mismo desglose de ajustes que ya usa `price-breakdown`. Con esto, un pago semestral de 6 cuotas se ve como 6 filas — 3 con la línea "Promoción: -10%" y 3 sin ella — en vez de un solo número agregado sin explicación.

> 🔷 **[MIGRADO → Fase 6.5]** — ver [[Fase 6.5 - Promociones]].

**Decisión 64 — visibilidad de "beneficio perdido" cuando un cambio de plan corta una promoción a mitad de camino.** Pedido explícito: si un alumno cambia de plan y pierde cuotas de descuento sin usar, eso tiene que quedar visible en algún lado, no perderse silenciosamente. Como `PromotionRedemption` queda atado a una `PaymentPlanSelection` que se cierra (`effectiveTo` dejó de ser `null`) cuando el alumno cambia de plan, se puede calcular exactamente cuánto le quedó sin usar:

```
función calcularBeneficioPerdido(redemption: PromotionRedemption):
    si redemption.paymentPlanSelection.effectiveTo == null: devolver null   // la selección sigue abierta, no se "perdió" nada todavía
    para cada benefit en redemption.promotion.benefits:
        usadas := invoiceRepository.countByPaymentPlanSelectionAndFeeTypeAndAdjustmentsPromotionBenefit(redemption.paymentPlanSelection, benefit.feeType, benefit)
        si benefit.invoiceScopeCount != null Y usadas < benefit.invoiceScopeCount:
            devolver { benefit, usadas, restantes = benefit.invoiceScopeCount - usadas, cortadoEl = redemption.paymentPlanSelection.effectiveTo }
```
Expuesto en la vista 360° del alumno (`GET /students/{id}/billing-overview`, se agrega una sección `lostPromotionBenefits`) y en un reporte agregado: `GET /reports/billing/promotions/lost-benefits` (`ADMINISTRATIVO|DIRECTOR`) — lista todos los casos donde un cambio de plan cortó una promoción con cupo sin usar, para que el Administrativo pueda verlo de un vistazo sin tener que reconstruirlo a mano cuota por cuota.

### Decisión 65 — `Installment` se renombra a `Invoice`

Pedido explícito del dueño del producto: el nombre `Installment` chocaba con la convención real del rubro (Stripe, Recurly, Chargebee, la propia API de Mercado Pago) donde **`Invoice` es el documento periódico de cobro** y **"installment"/cuotas es un detalle de financiación de un pago puntual** (ej. pagar una tarjeta en 3, 6 o 12 cuotas), no el objeto de facturación en sí. La razón original para evitar `Invoice` (reservarlo para el comprobante fiscal) ya no aplicaba — ese comprobante se terminó llamando `FiscalInvoice`, no `Invoice` a secas, así que el nombre estaba libre. Se renombra `Installment` → `Invoice` en todo el documento (entidad, servicios, endpoints, tests, migración, diagramas) — cambio mecánico, sin ningún cambio de diseño o comportamiento.

### Decisión 66 — cuotas de tarjeta (Mercado Pago) como dato informativo, sin modelo nuevo

Pedido: poder ofrecer suscripciones anual/mensual "como todos los proveedores", para reducir churn con un compromiso de pago más largo. **No hace falta ningún objeto nuevo para esto**: cuando un comprador financia un pago con tarjeta en cuotas, Mercado Pago le liquida al comercio el monto completo de una sola vez — el financiamiento en cuotas ocurre entre el banco emisor y el comprador, es invisible para nuestro dominio. Una suscripción `UPFRONT` anual pagada con tarjeta en 12 cuotas genera, para nosotros, exactamente lo mismo que una pagada de contado: un `Payment` por el total y las 12 `Invoice` de `SUBSCRIPTION_FEE` naciendo `PAID` de una — el mecanismo ya existía (mismo que "pagar el año de una carrera adelantado"). La reducción de churn real viene de cobrar el año completo por adelantado, no de cuántas cuotas de tarjeta eligió el comprador.

Se agrega un campo puramente informativo, `Payment.cardInstallments` (ver sección 9) — sirve para que Soporte pueda responder "¿en cuántas cuotas pagó?" sin tener que consultarle a Mercado Pago; no participa en ningún cálculo de `Invoice`, `getSaldoPendiente()` ni ninguna regla de negocio.

### Decisión 67 — timestamps y auditoría de acciones excepcionales en todas las entidades

Pedido explícito: "agregá timestamps a todos esos objetos, fechas de creación y actualización para todo; si se agrega un descuento o algo excepcional tiene que tener nombre de qué rol lo permitió con id, fecha, todo — hacé un repaso de todos los lugares que falte." Repaso completo de las ~20 entidades de esta spec, con dos reglas separadas:

**Regla 1 — `createdAt`/`updatedAt` vía Spring Data JPA Auditing** (`@CreatedDate`/`@LastModifiedDate`, `@EntityListeners(AuditingEntityListener.class)`), no a mano en cada service:
- **Entidades mutables** (su `status` u otro campo cambia después de creadas): llevan `createdAt` **y** `updatedAt`.
- **Entidades append-only por diseño** (nunca se actualizan, se crea una fila nueva en su lugar — `InvoiceAdjustment`, `PaymentAllocation`, `CreditApplication`, `PromotionRedemption`, `IncomingWebhookLog`, `BatchExecutionLog`, `BillingDailySnapshot`, `PriceRevision`, `CollectionsPolicy`): llevan **solo `createdAt`** — agregar `updatedAt` ahí sería mentir sobre la naturaleza inmutable del objeto, que es justamente la garantía que sostiene todo el criterio de auditoría financiera de esta spec (decisión 25 y siguientes).

**Regla 2 — actor con nombre de dominio, no un `createdBy` genérico**: cuando una acción es una decisión humana con peso (otorgar una beca, condonar deuda, cerrar una promoción, cancelar una cuota, rechazar un pago), el campo que guarda quién la hizo tiene nombre propio de esa acción (`grantedBy`, `cancelledBy`, `closedBy`, `appliedBy`), no un genérico `createdBy` que no dice nada del motivo — mismo criterio que ya se usaba en `InvoiceAdjustment.appliedBy`/`reason` desde la primera ronda, ahora aplicado de forma consistente a todo lo que faltaba.

**Tabla de gaps encontrados y corregidos** (entidades ya alineadas — `Invoice.cancelledBy/cancelledAt`, `InvoiceAdjustment.appliedBy/appliedAt`, `PriceRevision.createdBy/createdAt`, `CreditNote.createdBy/createdAt` — no se repiten, ya estaban bien):

| Entidad | Gap encontrado | Campos agregados |
|---|---|---|
| `ProgramYearBillingTemplate` | Sin ningún rastro de quién la cargó ni cuándo | `createdBy`, `createdAt` |
| `PaymentPlanOption` | Config mutable (`upfrontWindowEnabled` se prende/apaga) sin auditoría | `createdBy`, `createdAt`, `updatedAt` |
| `PaymentPlanSelection` | Sin quién eligió el plan ni cuándo — dato crítico, es lo que decide si una `Promotion` califica (decisión 60) | `createdBy`, `createdAt` |
| `Invoice` | Tenía `createdAt` y auditoría de cancelación, pero no `updatedAt` — el `status` cambia varias veces en su vida (`PENDING→OVERDUE→PAID`) sin dejar rastro de cuándo fue el último cambio | `updatedAt` |
| `Payment` | `paidAt` mezclaba "cuándo se creó" con "cuándo se completó" — un pago de Mercado Pago puede crearse en `PENDING_GATEWAY_CONFIRMATION` y confirmarse horas después | `createdAt` (distinto de `paidAt`), `updatedAt` |
| `PaymentAllocation` | Sin ningún timestamp | `createdAt` |
| `CollectionsPolicy` | `effectiveFrom` (cuándo rige) se confundía con "cuándo se cargó" — se puede cargar hoy una política que empieza a regir el mes que viene | `createdAt` (distinto de `effectiveFrom`) |
| `Scholarship` | Tenía `grantedBy` pero no `grantedAt` — no había forma de saber cuándo se otorgó, solo desde cuándo *rige* (`validFrom`, que puede ser retroactivo) | `grantedAt` |
| `CreditNote` | Tenía `createdAt` pero no `updatedAt` — el `status` cambia (`AVAILABLE→PARTIALLY_CONSUMED→CONSUMED`) sin rastro del último cambio | `updatedAt` |
| `CreditApplication` | Sin ningún timestamp | `createdAt` |
| `Promotion` | Cerrar una promoción antes de tiempo (decisión 59) es una acción del Director con peso real, y no tenía **ningún** rastro de quién ni cuándo — el caso más claro de "algo excepcional sin auditar" que señaló el pedido | `createdAt`, `closedBy`, `closedAt` |
| `FiscalInvoice` | `issuedAt` solo se completa al emitirse — no había registro de cuándo nació en `EMISSION_PENDING`, ni de la última actualización entre reintentos | `createdAt`, `updatedAt` |
| `SubscriptionTier` | **Sin ningún timestamp ni actor** — ni quién la creó, ni cuándo, ni cuándo se le agregó/sacó un curso desbloqueado | `createdBy`, `createdAt`, `updatedAt` |
| `Subscription` | Sin `createdAt`/`updatedAt`; cancelar una suscripción no dejaba rastro de quién ni cuándo | `createdAt`, `updatedAt`, `cancelledBy`, `cancelledAt` |
| `CourseEnrollment`/`ProgramEnrollment` (columna agregada por esta spec) | `billing_standing` (decisión 11) se actualiza sola por el sweep, sin ningún rastro de cuándo cambió por última vez | `billing_standing_updated_at` |

Los detalles exactos de cada campo están en la definición de cada entidad más abajo — esta tabla es el resumen de auditoría, no reemplaza al código de cada sección.

### Decisiones 68-69 — research sobre un sistema real de suscripciones (Mercado Libre, `partners-subscription-api`)

Por pedido del dueño del producto, se investigó cómo resuelve un motor de suscripciones real y en producción (ajeno a este proyecto) varios de estos mismos problemas, a modo de benchmark — sin copiar código, solo patrones. Dos hallazgos se adoptaron:

**Decisión 68 — `CreditNote.reasonType`, un discriminador tipado además del texto libre `reason`.** Ese sistema no modela el reembolso como entidad separada — lo resuelve con un `refundReason` que decide si el evento dispara cancelación de la suscripción o se ignora (ej. un refund por "cobro duplicado" no debe cancelar nada, uno real sí). Nuestro `CreditNote` ya tenía `reason` como texto libre — se le agrega `reasonType` (`EARLY_WITHDRAWAL_UPFRONT_UNUSED`, `RETROACTIVE_SCHOLARSHIP`, `ADMINISTRATIVE_CORRECTION`, `OTHER`) para que, el día que se implemente un reembolso real (pregunta abierta 5 de la spec funcional), el sistema ya tenga cómo distinguir "esto es un error nuestro que se corrige solo" de "esto es un beneficio real que el alumno se ganó" sin tener que parsear texto libre. Se agrega también el único camino manual que faltaba: `POST /students/{id}/credit-notes` (`ADMINISTRATIVO|DIRECTOR`) para cargar una corrección administrativa (`ADMINISTRATIVE_CORRECTION`) — los otros dos `reasonType` siguen naciendo automáticos desde sus services (decisiones 25 y 43), nunca a mano.

**Decisión 69 — métricas de "intento vs. éxito" por rama de transición, además de los contadores globales que ya existían.** Ese sistema mide cada rama crítica como un par (`...AttemptMetric` / `...AttemptSuccessfulMetric`), lo que permite ver tasas de éxito por transición sin tener que armar la cuenta a mano desde logs — por ejemplo, detectar que "el sweep intentó suspender 50 enrollments pero solo 40 tuvieron éxito" es una señal real de degradación que un contador global (`billing_overdue_accounts_count`) no captura. Se agregan pares de métricas para las transiciones con más riesgo de fallo silencioso: `billing_suspension_attempt_total`/`billing_suspension_success_total` y `billing_withdrawal_attempt_total`/`billing_withdrawal_success_total` (ambas en `EnrollmentBillingComplianceSweepService`), y una métrica nueva para "esto se ignoró a propósito, no es un error": `billing_webhook_ignored_total` (tag `reason` = `OUT_OF_ORDER`|`DUPLICATE`), para poder distinguir de un vistazo un bug real de un comportamiento esperado del sistema.

**Se deja como pregunta abierta, no se adopta todavía**: un `AuditService` centralizado y genérico (auditoría de "qué hizo la Persona X en todo el sistema", cruzando entidades) — el patrón que se había rechazado explícitamente en la decisión "Rechazo 2" de la tercera auditoría (`FinancialAuditEvent`). El rechazo sigue siendo válido para reconstruir el estado financiero (ya lo resuelven las entidades append-only), pero no cubre bien una consulta transversal por persona/actor, que con los campos `appliedBy`/`grantedBy`/`cancelledBy`/`closedBy` desparramados en varias tablas es más trabajosa de responder. Ver pregunta abierta 10 de la spec funcional — no se implementa sin que el dueño del producto confirme que ese caso de uso (auditoría transversal por persona) es un requisito real, no solo "podría servir".

### Decisiones 70-75 — planificación de fases, cierre antes de migrar a specs por feature

Surgieron al planificar cómo dividir esta spec en fases de implementación ejecutables. Se documentan acá, en la spec de origen, antes de migrar el contenido a los documentos por feature — así ninguna fase nueva parte de una versión vieja del diseño.

> 🔷 **[MIGRADO parcial → Fases 6.8, 6.9]** — la parte `billing.arca.enabled` de la decisión 70 va en [[Fase 6.8 - Facturación electrónica ARCA]]; la parte `billing.mercadopago.enabled` va en [[Fase 6.9 - Mercado Pago]].

**Decisión 70 — toggles operativos para ARCA y Mercado Pago.** Pedido explícito: el sistema se va a empezar a usar sin tener ninguna de las dos integraciones activas todavía (cobro 100% manual: efectivo, transferencia, tarjeta física). Se agregan dos flags de configuración (`application.properties`, ambos `false` por default):
- `billing.arca.enabled` — si es `false`, `ArcaSyncJob` no corre en absoluto (ni siquiera intenta, no genera ruido de reintentos fallidos contra un cliente que no existe todavía). Las `FiscalInvoice` quedan en `EMISSION_PENDING` indefinidamente, sin efecto sobre el resto del sistema — un `Invoice PAID` sigue `PAID` sin importar este flag.
- `billing.mercadopago.enabled` — si es `false`, `PaymentMethod.MERCADO_PAGO` no se ofrece en el checkout y `MercadoPagoReconciliationJob` no corre.

Prender cada uno más adelante es cambiar un valor de configuración, no tocar código ni redeployar con cambios de esquema.

> 🔷 **[MIGRADO → Fase 6.11]** — decisiones 71 y 72 ambas.

**Decisión 71 — `Invoice` autodescriptiva: `studentId`/`studentDni`/`productRef` en `InvoiceResponse`.** Hoy una `Invoice` se entiende solo en el contexto del endpoint que la devolvió (`GET /course-enrollments/{id}/invoices` ya implica "esto es del curso X"). Eso se rompe en cualquier vista plana — conciliar contra la planilla del posnet, un reporte cruzando carreras y cursos, un listado global. Se agrega a `InvoiceResponse`:
```java
public record InvoiceResponse(
        /* campos existentes */
        Long studentId, String studentDni, ProductRef productRef) {}
public record ProductRef(String type, Long catalogId, Long enrollmentId) {}   // type: COURSE|PROGRAM|SUBSCRIPTION_TIER — el ID compuesto que evita ambigüedad entre "Course #7" y "Program #7"
```
No es un dato nuevo — es resolver la cadena `Invoice → enrollment → Student → Person.dni` que ya existe (garantizada por el `CHECK` de exactamente una FK no nula) y ponerla en la respuesta en vez de dejarla implícita.

**Decisión 72 — `GET /students/{id}/products`, el "menú" de productos de un alumno.** Formaliza `BillableEnrollment` como concepto de primera clase en la API, no solo a nivel de dominio. Devuelve, por alumno, una fila por cada carrera/curso/suscripción que tiene, con su plan de pago vigente y su condición — antes de entrar al detalle cuota por cuota de uno en particular:
```java
public record StudentProductsResponse(List<ProductResponse> products) {}
public record ProductResponse(
        ProductRef productRef, String name, String billingStanding,
        PaymentPlanSummary currentPaymentPlan, Integer pendingInvoicesCount, BigDecimal pendingAmount) {}
public record PaymentPlanSummary(Long optionId, String description, String cadence) {}
```
`name` se resuelve del catálogo real (`Course.name`/`Program.name`/`SubscriptionTier.name`). Este endpoint es el punto de entrada del flujo de cobro manual completo: buscar alumno → ver sus productos y cuánto debe cada uno → elegir cuál → recién ahí pedir el detalle completo de cuotas (`GET /course-enrollments/{id}/invoices` o análogo) → `POST /payments`.

> 🔷 **[MIGRADO → Fase 6.8]**

**Decisión 73 — receptor fiscal snapshoteado en `FiscalInvoice`.** ARCA exige identificar al receptor (DNI o CUIT según el tipo de comprobante — el campo exacto queda pendiente del mismo checklist contable ya documentado, decisión de la sección "Alcance explícito") por cada comprobante. Se agrega:
```java
// En FiscalInvoice (sección 13):
@Column(name = "receptor_identifier") private String receptorIdentifier;   // snapshot al emitir — nunca se recalcula si el DNI de la Person cambia después
@Column(name = "receptor_identifier_type", length = 10) private String receptorIdentifierType;   // "DNI"|"CUIT", a confirmar con el contable
```
Se guarda como snapshot, no se resuelve on-demand desde `Person` — mismo criterio que el resto de esta spec (nunca se recalcula retroactivamente un documento ya emitido).

> ⚪ **No se migra a ninguna fase de esta spec** — dependencia externa (Fase 2, Gestión de personas). Queda documentada acá como referencia para quien implemente esa fase.

**Decisión 74 — número de matrícula: fuera de esta spec, dependencia externa precisa.** Pedido explícito de poder identificar a un alumno por un número de matrícula, más allá del DNI. Es un campo de `Student` (Gestión de personas, Fase 2 — ya implementada), no de Facturación — se documenta acá la especificación exacta para no tener que re-derivarla después, pero **no se construye en esta spec**:
- `Student.enrollmentNumber` (`Long`, `unique`, generado automático vía secuencia de Postgres al crear el `Student` — nunca a mano, nunca puede chocar). Inmutable una vez asignado. El formato de exhibición (con ceros a la izquierda, con año, etc.) es una decisión de frontend, no del dato guardado.
- `GET /students` (hoy en `StudentSpecifications` solo filtra por `status`/`onboardingStatus`) gana un filtro exacto por `enrollmentNumber`, y opcionalmente un `search` de texto libre contra `dni`/`name`/`lastname` para cuando el Administrativo no tiene el número a mano.

**Decisión 75 — plan de implementación en fases, migrado a documentos por feature.** El contenido de esta spec (técnica y funcional) se reorganiza en documentos nuevos, uno por fase de implementación (`Fase 6.0` a `Fase 6.11`, ver [[Plan de implementación - Facturación y cobranzas]]), ordenados por dependencia real en vez de por orden cronológico de aparición — para que cada fase tenga un contexto acotado y no dependa de conocer el documento completo. Las decisiones transversales que tocan muchas entidades a la vez (67 — timestamps, 69 — métricas) quedan en su propia fase final (`6.11`) en vez de repartidas entre las fases de dominio, para no romper el contexto acotado de cada una. **Esta spec (funcional y técnica) sigue siendo la fuente de verdad del diseño y del porqué de cada decisión** — los documentos de fase son una vista de ejecución sobre ella, no la reemplazan.

> 🔷 **[MIGRADO → Fase 6.8]** — ver [[Fase 6.8 - Facturación electrónica ARCA]]. (Decisión 74, matrícula, es dependencia externa fuera de esta spec — no se migra a ninguna fase de Facturación.)

### 13. `FiscalInvoice` (tabla `fiscal_invoice`)

```java
@Entity @Table(name = "fiscal_invoice")
public class FiscalInvoice {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    @OneToOne(optional = false) @JoinColumn(name = "invoice_id", nullable = false, unique = true) private Invoice invoice;
    @Enumerated(EnumType.STRING) @Column(name = "status", nullable = false) private FiscalInvoiceStatus status;
    @Column(name = "invoice_type", length = 5) private String invoiceType;    // "A"|"B"|"C", null mientras EMISSION_PENDING
    @Column(name = "cae") private String cae;
    @Column(name = "number") private String number;
    @Column(name = "issued_at") private LocalDateTime issuedAt;
    @Column(name = "copy_storage_ref") private String copyStorageRef;
    // Campos de reintento (decisión 36 — reemplaza la FiscalOutbox separada propuesta por la auditoría).
    @Column(name = "retry_count", nullable = false) private int retryCount;
    @Column(name = "last_error_message", length = 1000) private String lastErrorMessage;
    @Column(name = "next_retry_at") private LocalDateTime nextRetryAt;
    @Column(name = "receptor_identifier") private String receptorIdentifier;   // decisión 73 — snapshot, DNI o CUIT según se confirme
    @Column(name = "receptor_identifier_type", length = 10) private String receptorIdentifierType;   // "DNI"|"CUIT"
    @CreatedDate @Column(name = "created_at", nullable = false, updatable = false) private LocalDateTime createdAt;   // decisión 67 — cuándo nació en EMISSION_PENDING, distinto de issuedAt
    @LastModifiedDate @Column(name = "updated_at", nullable = false) private LocalDateTime updatedAt;   // decisión 67 — cada reintento la toca
}
```

> 🔷 **[MIGRADO → Fase 6.9]** — ver [[Fase 6.9 - Mercado Pago]].

### 13.b `IncomingWebhookLog` (tabla `incoming_webhook_log`) — auditoría, decisión 35

```java
@Entity @Table(name = "incoming_webhook_log")
public class IncomingWebhookLog {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    // Decisión 51 (auditoría ronda 3): el ID del EVENTO puntual que asigna el proveedor — distinto de
    // externalReference, que identifica al Payment. Mercado Pago puede mandar varios eventos con IDs propios
    // ("created", "approved", "refunded"...) para el mismo Payment; sin este campo, dos eventos DISTINTOS con
    // el mismo externalReference no se podían distinguir a nivel de idempotencia de EVENTO, solo de Payment.
    @Column(name = "provider_event_id", nullable = false) private String providerEventId;
    @Column(name = "provider", nullable = false, length = 30) private String provider;   // "MERCADO_PAGO" — catálogo abierto a futuros gateways
    @Column(name = "external_reference", nullable = false) private String externalReference;
    @Column(name = "gateway_event_type", nullable = false) private String gatewayEventType;   // "payment.approved", "payment.rejected", etc.
    @Column(name = "gateway_timestamp", nullable = false) private LocalDateTime gatewayTimestamp;   // el que asigna Mercado Pago al evento, no el de recepción
    @Column(name = "received_at", nullable = false) private LocalDateTime receivedAt;
    @Enumerated(EnumType.STRING) @Column(name = "status", nullable = false) private WebhookProcessingStatus status;
    @Column(name = "raw_payload", columnDefinition = "jsonb") private String rawPayload;   // diagnóstico manual — ver nota de retención/masking en Observabilidad
}
```
Unique constraint `(provider, provider_event_id)` — reemplaza la deduplicación que antes dependía solo de `external_reference` + `gateway_timestamp`.

Regla de procesamiento: un evento entrante solo se aplica (`PROCESSED`) si `gatewayTimestamp` es más nuevo que el último evento `PROCESSED` para esa `externalReference`; si es más viejo, se guarda igual (para auditoría) pero con `status=IGNORED_OUT_OF_ORDER` y no toca ningún `Payment`/`Invoice`. Un duplicado exacto (mismo `externalReference` + mismo `gatewayEventType` + mismo `gatewayTimestamp`) también se ignora — no alcanza con el índice único de `payment.external_reference` porque ese protege solo la fila de `Payment`, no la secuencia de eventos que le llegan.

> 🔷 **[MIGRADO → Fase 6.11]** — ver [[Fase 6.11 - Productos, cobro manual y observabilidad]].

### 13.c `BatchExecutionLog` (tabla `batch_execution_log`) — auditoría, decisión 46

```java
@Entity @Table(name = "batch_execution_log")
public class BatchExecutionLog {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    @Column(name = "job_name", nullable = false, length = 100) private String jobName;   // "InvoiceOverdueSweepService", "ArcaSyncJob", etc.
    @Column(name = "execution_date", nullable = false) private LocalDateTime executionDate;
    @Column(name = "records_processed", nullable = false) private Integer recordsProcessed;
    @Column(name = "records_failed", nullable = false) private Integer recordsFailed;
    @Column(name = "candidates_found", nullable = false) private Integer candidatesFound;   // decisión 50 — métrica de cobertura: procesados+fallidos debe dar igual a candidatesFound
    @Column(name = "execution_time_ms", nullable = false) private Long executionTimeMs;
    @Enumerated(EnumType.STRING) @Column(name = "status", nullable = false, length = 30) private BatchStatus status;
    @Column(name = "error_details", columnDefinition = "jsonb") private String errorDetails;   // lista de {registroId, mensaje} de las filas que fallaron dentro de un PARTIAL_FAILURE
}
```

Se escribe una fila por corrida de cada uno de los 4 jobs programados (`InvoiceOverdueSweepService`, `EnrollmentBillingComplianceSweepService`, `ArcaSyncJob`, `MercadoPagoReconciliationJob`) — `status=PARTIAL_FAILURE` cuando algunas filas del chunk fallaron pero otras se procesaron bien (dado que cada fila es su propia transacción, decisión 45, un fallo puntual no aborta el resto del lote).

> 🔷 **[MIGRADO → Fase 6.11]**

### 13.d `BillingDailySnapshot` (tabla `billing_daily_snapshot`) — auditoría, decisión 52

```java
@Entity @Table(name = "billing_daily_snapshot")
public class BillingDailySnapshot {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    @Column(name = "snapshot_date", nullable = false, unique = true) private LocalDate snapshotDate;   // una institución por ahora — sin institution_id (ver decisión 52)
    @Column(name = "active_enrollments", nullable = false) private Integer activeEnrollments;
    @Column(name = "pending_invoices", nullable = false) private Integer pendingInvoices;
    @Column(name = "overdue_invoices", nullable = false) private Integer overdueInvoices;
    @Column(name = "suspended_enrollments", nullable = false) private Integer suspendedEnrollments;
    @Column(name = "confirmed_payments_amount", nullable = false) private BigDecimal confirmedPaymentsAmount;
    @Column(name = "rejected_payments_amount", nullable = false) private BigDecimal rejectedPaymentsAmount;
    @Column(name = "pending_gateway_count", nullable = false) private Integer pendingGatewayCount;
    @Column(name = "fiscal_pending_count", nullable = false) private Integer fiscalPendingCount;
    @Column(name = "projected_receivable_amount", nullable = false) private BigDecimal projectedReceivableAmount;
    @Column(name = "generated_invoices_count", nullable = false) private Integer generatedInvoicesCount;
    @Column(name = "batch_failures_count", nullable = false) private Integer batchFailuresCount;
    @Column(name = "computed_at", nullable = false) private LocalDateTime computedAt;
}
```

Calculado por un job propio (`BillingDailySnapshotJob`, `@Scheduled` al final del día, después de que corrieron los sweeps) — **append-only para fechas ya cerradas**: si el job se re-ejecuta para una fecha pasada (ej. reproceso manual), no pisa la fila existente, crea una nueva marcada como recálculo (o se rechaza, a definir en implementación) — la fila de una fecha cerrada nunca se edita en el lugar.

> 🔷 **[MIGRADO → Fase 6.10]** — ver [[Fase 6.10 - Suscripciones]].

### 14. `SubscriptionTier` + `Subscription` (tablas `subscription_tier`, `subscription_tier_unlocked_course`, `subscription`)

```java
@Entity @Table(name = "subscription_tier")
public class SubscriptionTier {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    @Column(name = "name", nullable = false, unique = true) private String name;   // "Standard", "Premium" — string libre, catálogo abierto sin migración por cada tier nuevo
    @ManyToMany
    @JoinTable(name = "subscription_tier_unlocked_course",
        joinColumns = @JoinColumn(name = "subscription_tier_id"), inverseJoinColumns = @JoinColumn(name = "course_id"))
    private Set<Course> unlockedCourses;
    // Decisión 67 — no tenía NINGÚN timestamp ni actor: ni quién la creó, ni cuándo, ni cuándo se le
    // agregó/sacó un curso desbloqueado.
    @ManyToOne(optional = false) @JoinColumn(name = "created_by_id", nullable = false) private Person createdBy;
    @CreatedDate @Column(name = "created_at", nullable = false, updatable = false) private LocalDateTime createdAt;
    @LastModifiedDate @Column(name = "updated_at", nullable = false) private LocalDateTime updatedAt;
}

@Entity @Table(name = "subscription")
public class Subscription {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    @Version private Long version;
    @ManyToOne(optional = false) @JoinColumn(name = "student_id", nullable = false) private Student student;
    @ManyToOne(optional = false) @JoinColumn(name = "subscription_tier_id", nullable = false) private SubscriptionTier subscriptionTier;
    @Enumerated(EnumType.STRING) @Column(name = "status", nullable = false) private SubscriptionStatus status;
    @Column(name = "billing_standing", nullable = false) private String billingStanding;  // ver punto 10 — mismo tipo EnrollmentBillingStanding
    @Column(name = "billing_standing_updated_at") private LocalDateTime billingStandingUpdatedAt;   // decisión 67 — el sweep lo actualiza solo, sin rastro de cuándo hasta ahora
    @Column(name = "start_date", nullable = false) private LocalDate startDate;
    @CreatedDate @Column(name = "created_at", nullable = false, updatable = false) private LocalDateTime createdAt;
    @LastModifiedDate @Column(name = "updated_at", nullable = false) private LocalDateTime updatedAt;
    // Decisión 67 — cancelar una suscripción (manual, por el Administrativo, o automática por el sweep de
    // deuda) no dejaba rastro de quién ni cuándo. null si fue automática (el sweep no es una Person).
    @ManyToOne @JoinColumn(name = "cancelled_by_id") private Person cancelledBy;
    @Column(name = "cancelled_at") private LocalDateTime cancelledAt;
}
```

### 15. `BillableEnrollment` (interfaz Java pura, `entity/BillableEnrollment.java`, no anotada con `@Entity`)

> 🔷 **[MIGRADO → Fase 6.3]** — ver [[Fase 6.3 - Mora, suspensión y baja automática]].

```java
public interface BillableEnrollment {
    Student getStudent();
    EnrollmentBillingStanding getBillingStanding();
    void setBillingStanding(EnrollmentBillingStanding standing);
}
```

`CourseEnrollment`, `ProgramEnrollment` y `Subscription` la implementan (agregar `implements BillableEnrollment` a las tres, sin cambiar su mapeo JPA).

### 16. Servicios de dominio (`service/`)

> 🔷 **[MIGRADO parcial → Fase 6.1]** — `InvoiceFactory` (versión sin beca), `InvoiceGenerationService` (versión sin chequeo de billingStanding) y `ProgramEnrollmentBillingScheduler` ya están en [[Fase 6.1 - Núcleo de facturación]]. Las versiones completas de acá abajo (con beca/PromotionRedemption/billingStanding) son las que se completan en fases 6.3-6.5 — este documento sigue siendo la referencia para esas versiones finales. El resto de los servicios de esta sección (`InvoiceOverdueSweepService`, `EnrollmentBillingComplianceSweepService`, `PaymentService`, `MercadoPago*`, `ScholarshipService`, `Arca*`) se migran en sus fases correspondientes.

**`InvoiceFactory`** — construye una `Invoice` nueva:
```
función crear(billable: BillableEnrollment, feeType, period: YearMonth, dueDate):
    precio := priceRevisionRepository.resolverVigente(billable, feeType, period)
    invoice := new Invoice(billable, feeType, period, dueDate, baseAmount = precio, status = PENDING)
    becaActiva := scholarshipRepository.buscarVigente(billable, period)
    si becaActiva existe:
        invoice.aplicarAjuste(SCHOLARSHIP, becaActiva.value, becaActiva.reason, appliedBy = null)
    intentar: devolver invoiceRepository.saveAndFlush(invoice)
    capturar DataIntegrityViolationException (viola el unique de billable+feeType+period, punto 6):
        devolver null   // ya existe, no-op idempotente — quien llama no publica InvoiceGeneratedEvent para este caso
```

**`InvoiceGenerationService`** (invocado por `@Scheduled` mensual + a demanda desde `ProgramEnrollmentBillingScheduler` en el alta):
```
función generarProximaCuota(billable: BillableEnrollment, hoy: YearMonth):
    // Gap corregido: un billable SUSPENDED o WITHDRAWN_FOR_NONPAYMENT no debe seguir
    // acumulando deuda nueva — "no debe seguir generando invoices" (pedido explícito).
    // Un CourseEnrollment/ProgramEnrollment WITHDRAWN ya queda afuera del universo que
    // recorre el scheduler (solo se itera sobre ENROLLED/PAUSED), pero SUSPENDED sigue
    // ENROLLED académicamente — hace falta este chequeo explícito, no alcanza con el
    // estado académico.
    si billable.billingStanding in (SUSPENDED, WITHDRAWN_FOR_NONPAYMENT):
        no generar nada, salir
    selección := paymentPlanSelectionRepository.vigenteEn(billable, hoy)
    si selección no existe: lanzar NoActivePaymentPlanException (no debería pasar si el alta inicializó bien)
    si selección.cadence == MONTHLY:
        invoiceFactory.crear(billable, selección, TUITION, hoy, dueDate = primerDíaDe(hoy))   // ya es idempotente (ver Factory)
    si selección.cadence == UPFRONT:
        si hoy == selección.effectiveFrom (primer mes del bloque):
            finDelBloque := selección.effectiveFrom + selección.scopeMonths - 1   // scopeMonths lo fija el actor al elegir el plan (punto 4), no un cálculo implícito
            para cada mes en [selección.effectiveFrom .. finDelBloque]:
                invoiceFactory.crear(billable, selección, TUITION, mes, dueDate = primerDíaDe(selección.effectiveFrom))
    publicar InvoiceGeneratedEvent por cada Invoice efectivamente creada (no por los no-op idempotentes)
```

**`ProgramEnrollmentBillingScheduler`** (invocado una vez al matricular, en `ProgramEnrollmentService.matricular`):
```
función inicializarFacturación(enrollment: ProgramEnrollment):
    template := programYearBillingTemplateRepository.buscar(enrollment.program, term del año de ingreso)
    feeDatesAplicables := template.enrollmentFeeDueDates.filter(fecha -> fecha >= enrollment.enrollmentDate)
    mesesAplicables := desde mes(enrollment.enrollmentDate) hasta fin del term
    // no genera nada todavía — solo dimensiona el primer PaymentPlanSelection según lo que elija el alumno/administrativo al matricularse
```

> 🔷 **[MIGRADO → Fase 6.3]** — `InvoiceOverdueSweepService`, `EnrollmentBillingComplianceSweepService`, y el completado del chequeo de `billingStanding` en `InvoiceGenerationService` ya están en [[Fase 6.3 - Mora, suspensión y baja automática]].

**`InvoiceOverdueSweepService`** (`@Scheduled(cron = "0 0 3 * * *")`, **cada `Invoice` se procesa en su propia transacción, en páginas por keyset (decisión 50, corrige un bug real de la ronda anterior)**):

> **Corrección crítica (auditoría, ronda 3, hallazgo T01):** la versión anterior de este pseudocódigo paginaba con `Pageable(página, 200)` — paginación por `OFFSET` — sobre una consulta que filtra `WHERE status = PENDING`, mientras la misma corrida va mutando ese status a `OVERDUE`. Con 400 cuotas `PENDING`: la página 0 (`OFFSET 0 LIMIT 200`) toma las primeras 200 y las pasa a `OVERDUE`; la página 1 (`OFFSET 200 LIMIT 200`) se ejecuta contra un conjunto que **ya solo tiene 200 filas `PENDING`** (las otras 200 dejaron de matchear el filtro) — el `OFFSET 200` se queda sin nada que devolver, y las 200 cuotas restantes **nunca se procesan, sin ningún error visible**. Se reemplaza por **keyset pagination** (paginar por `id > :lastId`, no por número de página), que no depende de cuántas filas siguen matcheando el filtro.

```
función correr():
    inicio := System.currentTimeMillis(); procesados := 0; fallidos := 0; candidatos := 0; errores := []
    política := collectionsPolicyRepository.resolverVigente(hoy)   // resuelta una sola vez para toda la corrida
    lastId := 0
    mientras verdadero:
        lote := invoiceRepository.findByStatusAndDueDateBeforeAndIdGreaterThanOrderByIdAsc(
            PENDING, hoy - política.gracePeriodDays, lastId, Pageable(size = 200))   // WHERE status='PENDING' AND due_date < :cutoff AND id > :lastId ORDER BY id LIMIT 200
        si lote está vacío: salir del bucle
        candidatos += lote.size()
        para cada invoice en lote:
            intentar: procesarUna(invoice, política); procesados++   // @Transactional por fila
            capturar Exception e: fallidos++; errores.add({invoice.id, e.mensaje})   // una fila que falla no aborta el resto del lote
        lastId := lote.último().id   // avanza el cursor por id real, no por "página número N" — inmune a que el propio lote haya sacado filas del filtro
    batchExecutionLogRepository.save(new BatchExecutionLog("InvoiceOverdueSweepService", now(), procesados, fallidos, candidatos,
        System.currentTimeMillis() - inicio, fallidos == 0 ? SUCCESS : (procesados > 0 ? PARTIAL_FAILURE : FAILED), errores))
        // candidatos se agrega a BatchExecutionLog (decisión 50) — "0 errores" no prueba "100% procesado" si nadie
        // compara candidatos vs. procesados+fallidos; con keyset esto siempre da igual, pero queda como métrica de
        // cobertura verificable en vez de una promesa implícita del código.

función procesarUna(invoice, política):
    invoice.status = OVERDUE
    invoice.aplicarAjuste(SURCHARGE, new PercentageAmount(política.surchargePercentage), "Mora automática", appliedBy = null)
    invoiceRepository.save(invoice)
```

**`EnrollmentBillingComplianceSweepService`** (`@Scheduled`, corre después del anterior):
Mismo patrón de fila-propia-transacción + `BatchExecutionLog` que `InvoiceOverdueSweepService`. **La paginación acá sí puede ser por `OFFSET` normal** (`Pageable(página, 200)`) — a diferencia del sweep anterior, este job filtra por `status` **académico** (`ENROLLED`/`PAUSED`/`ACTIVE` de `CourseEnrollment`/`ProgramEnrollment`/`Subscription`) y solo modifica `billingStanding`, un campo distinto del que usa el `WHERE` — no hay mutación del filtro de la propia consulta a mitad de la corrida, así que no aplica el bug T01 acá. Se deja esta aclaración explícita para que nadie "corrija" esto a keyset pagination sin necesidad, ni al revés, para que nadie asuma que el fix de arriba no hacía falta acá tampoco:
```
función correr():
    política := collectionsPolicyRepository.resolverVigente(hoy)
    para cada billable activo (CourseEnrollment ENROLLED, ProgramEnrollment ENROLLED/PAUSED, Subscription ACTIVE):   // paginado, ver arriba
        estandingAnterior := billable.billingStanding
        impagaMásVieja := invoiceRepository.buscarImpagaMásVieja(billable)   // status PENDING u OVERDUE
        si impagaMásVieja no existe:
            billable.billingStanding = UP_TO_DATE
        si no:
            díasVencida := hoy - impagaMásVieja.dueDate
            si díasVencida > política.withdrawalAfterDays:
                metrics.increment("billing_withdrawal_attempt_total")   // decisión 69
                billable.billingStanding = WITHDRAWN_FOR_NONPAYMENT
                si billable instanceof ProgramEnrollment: programEnrollmentService.darDeBaja(billable.id)
                si billable instanceof CourseEnrollment: courseEnrollmentService.darDeBaja(billable.id)
                si billable instanceof Subscription: billable.status = CANCELLED
                metrics.increment("billing_withdrawal_success_total")   // solo si lo de arriba no lanzó excepción
            si no, si díasVencida > política.suspensionAfterDays:
                metrics.increment("billing_suspension_attempt_total")   // decisión 69
                billable.billingStanding = SUSPENDED
                metrics.increment("billing_suspension_success_total")
            si no, si díasVencida > política.gracePeriodDays:
                billable.billingStanding = OVERDUE
            si no:
                billable.billingStanding = UP_TO_DATE  // vencida pero todavía en gracia
        // Decisión 33 (auditoría): punto de extensión para la política institucional todavía sin
        // confirmar sobre "qué pasa con los meses suspendido si el alumno siguió cursando" — hoy
        // sin ningún listener, no cambia el comportamiento actual (no se genera nada retroactivo).
        si estandingAnterior == SUSPENDED y billable.billingStanding == UP_TO_DATE:
            publicar SuspensionLiftedEvent(billable, mesesSuspendidoDesde = impagaMásVieja.period, mesesSuspendidoHasta = hoy)
```

> 🔷 **[MIGRADO → Fase 6.2]** — `PaymentService.registrarPago` (versión base, sin CREDIT_BALANCE real) ya está en [[Fase 6.2 - Pagos y allocations]]. El consumo de `CreditNote` (línea `CREDIT_BALANCE`) se completa en Fase 6.6.

**`PaymentService`** (`@Transactional`):
```
función registrarPago(request: RegistrarPagoRequest con lista de {invoiceId, montoAplicado}, method, status, rejectionReason?, externalReference?):
    si status == REJECTED:
        payment := new Payment(amount = suma de montos, method, status = REJECTED, rejectionReason, registeredBy = actual)
        guardar sin crear ninguna PaymentAllocation, sin tocar ninguna Invoice  // decisión funcional: pago rechazado no afecta saldo
        devolver payment
    // Decisión 34 (auditoría): lock pesimista, no solo @Version — mismo patrón que
    // CourseSubjectSectionRepository.findByIdForUpdate. Sin esto, dos pagos PARCIALES concurrentes
    // podrían leer el mismo saldo "viejo" y las dos pasar la validación antes de que ninguna commitee.
    para cada {invoiceId, montoAplicado} de la request, en un orden estable (ej. por id ascendente, para evitar deadlocks entre dos requests que lockean el mismo par de invoices en orden distinto):
        invoice := invoiceRepository.findByIdForUpdate(invoiceId)   // SELECT ... FOR UPDATE
        si invoice.status in (CANCELLED, WAIVED): lanzar InvoiceNotPayableException
        si method == CREDIT_BALANCE: creditNote := creditNoteRepository.findByIdForUpdate(...); validar montoAplicado contra creditNote.getRemainingAmount() (decisión 57 — mismo lock pesimista, evita que dos consumos concurrentes dejen el crédito en negativo lógico)
        si montoAplicado > invoice.getSaldoPendiente(): lanzar PaymentExceedsInvoiceBalanceException
    payment := new Payment(amount = suma, method, status = CONFIRMED, registeredBy = actual, externalReference)
    para cada {invoiceId, montoAplicado}:
        crear PaymentAllocation(payment, invoice, montoAplicado)
        si method == CREDIT_BALANCE: crear CreditApplication(creditNote, invoice, payment, montoAplicado)   // decisión 26
        si invoice.getSaldoPendiente() == 0: invoice.status = PAID; publicar InvoicePaidEvent(invoice)
    devolver payment
```

**Mercado Pago es asincrónico — no encaja en el flujo síncrono de arriba tal cual.** Cuando el medio es `MERCADO_PAGO` e inicia el propio Alumno desde el checkout, la confirmación real no llega en la misma request HTTP que crea el intento de pago: llega después, por webhook. Se agrega un tercer valor a `PaymentStatus`: `PENDING_GATEWAY_CONFIRMATION`. El `Payment` nace en ese estado al iniciar el checkout (sin `PaymentAllocation` todavía, sin afectar ninguna `Invoice`); un endpoint de webhook (`POST /webhooks/mercado-pago`, sin autenticación de rol — validado por firma de Mercado Pago, no por JWT) lo transiciona a `CONFIRMED` (recién ahí se crean las `PaymentAllocation` y se recalcula el estado de la `Invoice`, mismo bloque que el flujo síncrono) o a `REJECTED`.

> 🔷 **[MIGRADO → Fase 6.9]** — `MercadoPagoWebhookService`, `MercadoPagoCheckoutService`, `MercadoPagoReconciliationJob` (+ toggle) ya están en [[Fase 6.9 - Mercado Pago]].

**`MercadoPagoWebhookService`** (decisión 35, corrige el manejo de eventos fuera de orden que la auditoría señaló):
```
función procesarWebhook(payload):
    log := new IncomingWebhookLog(externalReference, gatewayEventType, gatewayTimestamp, receivedAt = now(), status = PENDING, rawPayload)
    intentar: incomingWebhookLogRepository.saveAndFlush(log)
    capturar DataIntegrityViolationException:
        metrics.increment("billing_webhook_ignored_total", tag: reason=DUPLICATE)   // decisión 69
        salir   // duplicado exacto, no-op
    último := incomingWebhookLogRepository.findLastProcessedByExternalReference(externalReference)
    si último existe y último.gatewayTimestamp >= log.gatewayTimestamp:
        metrics.increment("billing_webhook_ignored_total", tag: reason=OUT_OF_ORDER)   // decisión 69
        log.status = IGNORED_OUT_OF_ORDER; guardar; salir   // nunca revierte un estado más reciente
    payment := paymentRepository.findByExternalReference(externalReference)
    si evento == APPROVED: paymentService.confirmarPagoDeGateway(payment, montoNetoEsperado = suma de allocations previstas)   // decisión 38, nunca el bruto del gateway
    si evento == REJECTED: payment.status = REJECTED
    log.status = PROCESSED; guardar
```

**`MercadoPagoCheckoutService`** (decisión 39):
```
función crearPreferencia(invoice):
    expiración := min(invoice.dueDate + política.gracePeriodDays, límiteMáximoDeMercadoPago)
    preferencia := mercadoPagoClient.crear(monto = invoice.getSaldoPendiente(), expirationDateTo = expiración, externalReference = uuid nuevo)
    devolver preferencia.checkoutUrl
    // Si el alumno vuelve a esta pantalla después de que la preferencia expiró (ej. la cuota ya entró en
    // mora), se regenera una preferencia nueva con el monto actualizado (incluyendo el recargo) — nunca se
    // reutiliza el link viejo con el monto desactualizado.
```

Dos casos borde reales de todo esto:
- **Webhook duplicado** (Mercado Pago puede reintentar la notificación): se deduplica por `externalReference` a nivel de `Payment` — unique constraint en `payment.external_reference` cuando no es nulo — y ahora también a nivel de evento crudo en `incoming_webhook_log`, que trata un duplicado exacto como no-op idempotente, no como error.
- **Webhook que nunca llega** (el alumno cierra el navegador, un problema de red): un `Payment PENDING_GATEWAY_CONFIRMATION` de más de 30 minutos (`MercadoPagoReconciliationJob`, `@Scheduled(fixedDelay = ...)`, corre cada pocos minutos) es tomado por un job de reconciliación que consulta el estado real contra la API de Mercado Pago por `externalReference` y lo resuelve (`CONFIRMED`/`REJECTED`) — no se lo deja colgado para siempre. 30 minutos y no horas: un checkout de Mercado Pago se resuelve en minutos en el 99% de los casos reales, no tiene sentido dejar a un alumno con la cuota "pendiente" media jornada por un webhook que se perdió. Este job es justamente el patrón de reintento/reconciliación que reemplaza a un SAGA acá (ver "Consistencia y manejo de fallos" más abajo).

> 🔷 **[MIGRADO → Fase 6.4]** — ver [[Fase 6.4 - Becas, descuentos y deuda global]].

**`EnrollmentReinstatementService`** — pedido nuevo: "si un usuario con deuda se quiere dar de alta, cómo saldamos la deuda pendiente". Cuando un alumno con `billingStanding = WITHDRAWN_FOR_NONPAYMENT` quiere volver a cursar la misma carrera/curso, no alcanza con matricularlo de nuevo (`ProgramEnrollmentService.matricular`/`CourseEnrollmentService.matricular` ya lo permiten, porque el enrollment viejo quedó `WITHDRAWN` y no cuenta como "activo" — ver `AlreadyEnrolledInProgramException`/`AlreadyEnrolledInCourseException`) — la deuda vieja queda colgada en un enrollment que ya no es el vigente y se perdería de vista. Se resuelve así, sin tocar el flujo de matriculación existente:
```
función reincorporar(studentId, programId o courseId, decisión: SALDAR | CONDONAR):
    enrollmentViejo := buscar el último enrollment WITHDRAWN_FOR_NONPAYMENT de ese student+program/course
    deudaVieja := invoiceRepository.findByBillableAndStatusIn(enrollmentViejo, [PENDING, OVERDUE])
    si decisión == SALDAR:
        exigir que se registre un pago (o varios) que cubra el saldo total de deudaVieja ANTES de permitir la nueva matriculación
        (mismo PaymentService.registrarPago de siempre, contra las Invoice del enrollment viejo — no se "resetean", se pagan como corresponde)
    si decisión == CONDONAR:
        para cada Invoice de deudaVieja: aplicar InvoiceAdjustment(WAIVE_DEBT, saldoPendienteActual, "Condonado en reincorporación", appliedBy = actual); status = WAIVED   // WAIVE_DEBT (decisión 49), no DISCOUNT — se distingue una condonación total auditada de un descuento parcial
        (decisión explícita del Administrativo/Director, queda auditado quién condonó y por qué — nunca automático)
    recién con deudaVieja en PAID o WAIVED para todas: permitir programEnrollmentService.matricular / courseEnrollmentService.matricular (sin cambios en esos métodos)
```
Si se intenta matricular de nuevo sin pasar por este service (ej. llamando directo al endpoint de matriculación existente) mientras el alumno tiene `Invoice OVERDUE` en cualquiera de sus enrollments: `StudentInDebtException` (409, decisión 62 — generaliza lo que originalmente era `OutstandingDebtBlocksReenrollmentException`, acotado solo al mismo programa/curso) — se agrega esta validación al inicio de `ProgramEnrollmentService.matricular`/`CourseEnrollmentService.matricular`, para toda alta nueva, no solo reincorporaciones.

**Nota sobre reincorporación y becas** (decisión del brainstorming, reforzada por la auditoría): `reincorporar` **no** copia ninguna `Scholarship` del enrollment viejo al nuevo — una beca vive atada al enrollment sobre el que se otorgó, y el enrollment nuevo de la reincorporación es una fila distinta. Si corresponde mantener el beneficio, se otorga una `Scholarship` nueva explícita.

> 🔷 **[MIGRADO → Fase 6.6]** — `EnrollmentWithdrawalCreditService`, y el completado de las ramas `CREDIT_BALANCE`/`otorgarBeca PAID` de fases 6.2/6.4, ya están en [[Fase 6.6 - Notas de crédito]].

**`EnrollmentWithdrawalCreditService`** (decisiones 25-26, auditoría) — se invoca desde `ProgramEnrollmentService.darDeBaja`/`CourseEnrollmentService.darDeBaja` cuando la baja es voluntaria (no por falta de pago, ese caso ya termina en `WITHDRAWN_FOR_NONPAYMENT` sin generar crédito — el alumno no pagó, no hay nada que devolverle):
```
función generarCréditoPorBajaAnticipada(enrollment: BillableEnrollment):
    invoicesPagadasNoConsumidas := invoiceRepository.findByBillableAndStatusAndPeriodAfter(enrollment, PAID, hoy)
    si invoicesPagadasNoConsumidas está vacío: no hacer nada, no se genera crédito
    monto := suma de invoicesPagadasNoConsumidas.getAmountDue()
    creditNote := new CreditNote(student = enrollment.getStudent(), amount = monto, reasonType = EARLY_WITHDRAWAL_UPFRONT_UNUSED,
        reason = "Baja anticipada de " + enrollment, status = AVAILABLE, sourceInvoices = invoicesPagadasNoConsumidas, createdBy = actual)
    creditNoteRepository.save(creditNote)
    // Las invoicesPagadasNoConsumidas NO se tocan — siguen PAID para siempre (decisión 25, inmutabilidad)
    // Las Invoice PENDING (no vencidas, no pagadas) del mismo enrollment sí se cancelan, como ya estaba diseñado:
    para cada Invoice PENDING del enrollment: status = CANCELLED, cancelledBy = actual, cancelledReason = "Baja voluntaria", cancelledAt = now()
```

> 🔷 **[MIGRADO → Fase 6.4]** — `ScholarshipService.otorgarBeca` y `EnrollmentReinstatementService`/`StudentDebtResolutionService` (más abajo) ya están en [[Fase 6.4 - Becas, descuentos y deuda global]] (la rama que crea `CreditNote` depende de Fase 6.6).

**`ScholarshipService.otorgarBeca`** (decisión 43, auditoría — beca con `validFrom` retroactivo):
```
función otorgarBeca(billable: BillableEnrollment, request: CreateScholarshipRequest):
    scholarship := new Scholarship(billable, request.value, request.reason, request.validFrom, request.validUntil, grantedBy = actual)
    scholarshipRepository.save(scholarship)
    // Reusa exactamente el mecanismo de crédito de EnrollmentWithdrawalCreditService — mismo problema
    // de fondo ("hay que compensar algo sobre invoices que no se pueden tocar si ya están PAID").
    invoicesEnRango := invoiceRepository.findByBillableAndPeriodBetween(billable, request.validFrom, request.validUntil ?? hoy)
    para cada invoice en invoicesEnRango:
        si invoice.status in (PENDING, OVERDUE):
            invoice.aplicarAjuste(SCHOLARSHIP, request.value, request.reason, appliedBy = actual)   // efecto inmediato, como cualquier ajuste nuevo
        si invoice.status == PAID:
            diferenciaCobradaDeMás := request.value.resolve(invoice.baseAmount)
            si diferenciaCobradaDeMás > 0:
                creditNote := new CreditNote(billable.getStudent(), diferenciaCobradaDeMás, reasonType = RETROACTIVE_SCHOLARSHIP,
                    reason = "Beca retroactiva sobre " + invoice, status = AVAILABLE, sourceInvoices = [invoice], createdBy = actual)
                creditNoteRepository.save(creditNote)
        // CANCELLED/WAIVED no se tocan — no hay nada que compensar sobre una cuota que ya no cuenta o que ya está saldada de otra forma
```

> 🔷 **[MIGRADO → Fase 6.7]** — ver [[Fase 6.7 - Conceptos ad-hoc]].

**Alta ad-hoc de conceptos puntuales** (decisiones 27-28, auditoría) — `InvoiceFactory.crearAdHoc`:
```
función crearAdHoc(billable: BillableEnrollment, feeType: EXAM_RIGHT|RETAKEN_SUBJECT_FEE|DEGREE_ISSUANCE|ADMINISTRATIVE_FEE,
                    amount, dueDate, description, subjectId?, examBoardRegistrationId?):
    invoice := new Invoice(billable, feeType, period = YearMonth.from(dueDate), dueDate, baseAmount = amount, status = PENDING,
        subject = subjectId != null ? subjectRepository.findOrThrow(subjectId) : null,
        examBoardRegistration = examBoardRegistrationId != null ? examBoardRegistrationRepository.findOrThrow(examBoardRegistrationId) : null)
    devolver invoiceRepository.save(invoice)   // sin resolver PriceRevision — el monto lo define el Administrativo a mano
```
**Decisión 53 (auditoría, ronda 3):** `Invoice` gana dos FK opcionales, `subject_id` y `exam_board_registration_id` (ambas nullable, sin `CHECK` de exclusividad porque un `EXAM_RIGHT` naturalmente referencia ambas — la materia y la mesa de examen puntual — mientras que `TUITION`/`ENROLLMENT_FEE`/`SUBSCRIPTION_FEE` nunca las usan). Sin esto, un derecho de examen quedaba como un monto suelto sin poder responder "¿de qué materia es este cobro?" sin repetirlo en la `description` de texto libre — dato estructurado, no solo humano-legible, para poder filtrar/reportar por materia si hace falta más adelante. Ambos campos son opcionales incluso para `EXAM_RIGHT`/`RETAKEN_SUBJECT_FEE`: el Administrativo puede cargarlos sin ese contexto si el caso no lo tiene (ej. una recursada informal sin mesa de examen todavía asociada).
Expuesto vía `POST /course-enrollments/{id}/invoices/ad-hoc` y `POST /program-enrollments/{id}/invoices/ad-hoc` (`ADMINISTRATIVO`) — no pasa por `InvoiceGenerationService` ni cuenta contra el unique constraint de recurrentes (ver decisión 29, índice parcial).

**Monitoreo de altas/bajas múltiples en el año** (pedido nuevo: "qué pasa si un usuario se da de baja y de alta múltiples veces en el año, cómo lo vamos a monitorear"): estructuralmente ya no se pierde nada — cada ciclo matrícula/baja es un `ProgramEnrollment`/`CourseEnrollment` distinto, todos conservados (nunca se borran, solo cambian de `status`). Lo que faltaba es un reporte que lo haga visible: `GET /reports/billing/reenrollment-churn?year=2026` (ver sección Reporting) — cuenta, por alumno, cuántos ciclos `WITHDRAWN_FOR_NONPAYMENT` seguidos de una reincorporación tuvo en el año, para que el Administrativo pueda detectar un patrón (alguien que entra y sale reiteradamente) en vez de verlo como casos aislados sin conexión entre sí.

> 🔷 **[MIGRADO → Fase 6.8]** — `ArcaInvoiceEmitter`, `ArcaSyncJob` (+ toggle) ya están en [[Fase 6.8 - Facturación electrónica ARCA]].

**`ArcaInvoiceEmitter`** (interfaz + `@EventListener(InvoicePaidEvent)`):
```java
public interface ArcaInvoiceEmitter {
    FiscalInvoice emitir(Invoice invoice);
}

@Component
public class StubArcaInvoiceEmitter implements ArcaInvoiceEmitter {
    // No llama a ningún servicio externo todavía (decisión 14) — deja la FiscalInvoice en
    // EMISSION_PENDING para cuando se confirme con el contable el criterio de agrupación
    // y se conecte el cliente real de WSFE.
    public FiscalInvoice emitir(Invoice invoice) {
        return fiscalInvoiceRepository.save(new FiscalInvoice(invoice, status = EMISSION_PENDING));
    }
}
```

**Jerarquía de excepciones ARCA** (decisión 37, auditoría — distingue "reintentar solo" de "necesita a un humano"):
```java
public abstract class ArcaIntegrationException extends RuntimeException { ... }
public class ArcaNetworkException extends ArcaIntegrationException { ... }        // timeout, servicio caído — reintentable
public class ArcaFiscalValidationException extends ArcaIntegrationException { ... } // CUIT inválido, dato rechazado por ARCA — no reintentable
```

**`ArcaSyncJob`** (`@Scheduled`, formaliza el reintento con backoff que antes quedaba implícito en "queda pendiente, reintentable"):
```
función correr():
    pendientes := fiscalInvoiceRepository.findByStatusAndNextRetryAtBefore(EMISSION_PENDING, now())
    para cada fiscalInvoice en pendientes:
        intentar:
            respuesta := arcaClientAdapter.emitirComprobante(construir request desde fiscalInvoice.invoice)
            fiscalInvoice.status = EMITTED; fiscalInvoice.cae = respuesta.cae; fiscalInvoice.number = respuesta.number; fiscalInvoice.issuedAt = now()
        capturar ArcaNetworkException:
            fiscalInvoice.retryCount++; fiscalInvoice.lastErrorMessage = ...; fiscalInvoice.nextRetryAt = now() + backoff(fiscalInvoice.retryCount)   // backoff exponencial, tope razonable
        capturar ArcaFiscalValidationException:
            fiscalInvoice.status = VALIDATION_FAILED; fiscalInvoice.lastErrorMessage = ...   // no se reintenta solo, queda visible para que el Administrativo lo corrija (ej. CUIT mal cargado) y lo reintente a mano
        guardar fiscalInvoice
```
`ArcaClientAdapter` (interfaz, mencionada en el punto anterior como parte de `ArcaInvoiceEmitter`) es la que en el futuro hablará de verdad con WSFEv1 — hoy no tiene implementación real, solo el contrato, coherente con que la integración activa sigue fuera de alcance de esta fase.

### 17. Repositorios nuevos (`repository/`)

> 🔷 **[MIGRADO COMPLETO → Fases 6.1-6.11]** — `PriceRevisionRepository`, `ProgramYearBillingTemplateRepository`, `PaymentPlanOptionRepository`/`PaymentPlanSelectionRepository`, y la porción base de `InvoiceRepository` (`findByCourseEnrollmentId`/`findByProgramEnrollmentId`/`findByStudentId`) → Fase 6.1. `InvoiceRepository.findByIdForUpdate`, `InvoiceAdjustmentRepository`, `PaymentRepository`, `PaymentAllocationRepository`, `CollectionsPolicyRepository` → Fase 6.2. `ScholarshipRepository`, `InvoiceRepository.findByBillableAndPeriodBetween`/`findByBillableAndStatusIn`/`existsByStudentAndStatus` → Fase 6.4. `PromotionRepository`, `PromotionRedemptionRepository`, `InvoiceRepository.countByPaymentPlanSelectionAndFeeTypeAndAdjustmentsPromotionBenefit` → Fase 6.5. `CreditNoteRepository`, `CreditApplicationRepository`, `InvoiceRepository.findByBillableAndStatusAndPeriodAfter` → Fase 6.6. `FiscalInvoiceRepository` → Fase 6.8. `IncomingWebhookLogRepository`, `PaymentRepository.findByExternalReference`/`findByStatusAndCreatedAtBefore` → Fase 6.9. `SubscriptionTierRepository`, `SubscriptionRepository` → Fase 6.10. `BatchExecutionLogRepository`, `BillingDailySnapshotRepository` → Fase 6.11. Toda la lista está migrada.

- `PriceRevisionRepository`: `findTopByCourseIdAndFeeTypeAndEffectiveFromLessThanEqualOrderByEffectiveFromDesc`, análogos para `programId`/`subscriptionTierId`.
- `ProgramYearBillingTemplateRepository`: `findByProgramIdAndTermId`.
- `PaymentPlanOptionRepository`, `PaymentPlanSelectionRepository`: `findVigenteEn(billableId, tipo, YearMonth)`, `findByBillable(billableId)` (para saber si una selección es la primera del enrollment, decisión 60).
- `InvoiceRepository`: `findByCourseEnrollmentId`, `findByProgramEnrollmentId`, `findBySubscriptionId`, `findByStudentId` (join con las tres, para la vista 360°), `findImpagaMasViejaByBillable`, `findByStatusAndDueDateBefore` (sweep de mora), `existsByStudentAndStatus(studentId, OVERDUE)` (decisión 62, gate global de deuda).
- `InvoiceAdjustmentRepository`, `PaymentRepository`, `PaymentAllocationRepository`.
- `CollectionsPolicyRepository`: `findTopByEffectiveFromLessThanEqualOrderByEffectiveFromDesc`.
- `ScholarshipRepository`: `findVigente(billableId, LocalDate)`.
- `FiscalInvoiceRepository`, `SubscriptionTierRepository`, `SubscriptionRepository`.
- `CreditNoteRepository`: `saldoDisponible(studentId)` (suma de `getRemainingAmount()` de todas las `CreditNote` `AVAILABLE`/`PARTIALLY_CONSUMED` del alumno), `findByStudentIdAndStatusNot(studentId, CONSUMED)`, `findByIdForUpdate` (`@Lock(PESSIMISTIC_WRITE)`, decisión 57).
- `BillingDailySnapshotRepository`: `findBySnapshotDate(date)`.
- `PromotionRepository`: `findActiveByScopeAndDateInWindow(courseOrProgramOrTierId, fecha)` (`status=ACTIVE` y fecha entre `eligibilityValidFrom`/`eligibilityValidTo`).
- `PromotionRedemptionRepository`: `findByPaymentPlanSelection(paymentPlanSelectionId)` (decisión 60 — atada a la selección, no al billable).
- `InvoiceRepository` (se agrega): `countByPaymentPlanSelectionAndFeeTypeAndAdjustmentsPromotionBenefit(paymentPlanSelectionId, feeType, benefitId)` (decisión 60, para el conteo "cuántas ya se aplicaron dentro de esta selección").
- `CreditApplicationRepository`.
- `IncomingWebhookLogRepository`: `findLastProcessedByExternalReference(externalReference)`.
- `BatchExecutionLogRepository`: `findTopByJobNameOrderByExecutionDateDesc(jobName)` (última corrida, para diagnóstico rápido).
- `InvoiceRepository` (repositorio ya listado arriba, se agrega): `findByIdForUpdate` (`@Lock(LockModeType.PESSIMISTIC_WRITE)`, decisión 34), `findByBillableAndStatusAndPeriodAfter` (para `EnrollmentWithdrawalCreditService`), `findByBillableAndPeriodBetween` (para `ScholarshipService.otorgarBeca` retroactiva, decisión 43).

### 18. Excepciones de dominio nuevas (`exception/`)

> 🔷 **[MIGRADO COMPLETO → Fases 6.1-6.10]** — Fase 6.1: `InvoiceNotFoundException`, `CoursePaymentPlanAlreadySetException`, `NoActivePaymentPlanException`, `UpfrontWindowClosedException`, `InvalidPaymentPlanScopeException`. Fase 6.2: `InvoiceNotPayableException`, `PaymentExceedsInvoiceBalanceException`, `AdjustmentExceedsBaseAmountException`. Fase 6.4: `ScholarshipNotFoundException`, `StudentInDebtException`. Fase 6.5: `PromotionNotFoundException`, `PromotionAlreadyClosedException`. Fase 6.6: `CreditNoteNotFoundException`, `InsufficientCreditBalanceException`, `InvalidCreditNoteReasonException`. Fase 6.8: `ArcaNetworkException`, `ArcaFiscalValidationException`. Fase 6.10: `SubscriptionTierNotFoundException`, `SubscriptionNotFoundException`. Tabla completa — no quedan excepciones sin fase.

| Excepción | HTTP | Cuándo |
|---|---|---|
| `InvoiceNotFoundException` | 404 | id de cuota inexistente |
| `InvoiceNotPayableException` | 409 | se intenta pagar/ajustar una `Invoice` `CANCELLED`/`WAIVED` |
| `PaymentExceedsInvoiceBalanceException` | 400 | la suma aplicada a una cuota supera su saldo pendiente |
| `AdjustmentExceedsBaseAmountException` | 400 | (validación defensiva, decisión 8 ya trunca en 0, pero se avisa si el ajuste intentado es absurdo, ej. beca > 100% sin ningún otro ajuste) |
| `CoursePaymentPlanAlreadySetException` | 409 | se intenta crear una segunda `PaymentPlanSelection` para un `CourseEnrollment` |
| `NoActivePaymentPlanException` | 409 | se intenta generar una cuota sin ninguna `PaymentPlanSelection` vigente |
| `ScholarshipNotFoundException` | 404 | id de beca inexistente |
| `SubscriptionTierNotFoundException` | 404 | id de tier inexistente |
| `SubscriptionNotFoundException` | 404 | id de suscripción inexistente |
| `UpfrontWindowClosedException` | 409 | se intenta elegir un plan `UPFRONT` fuera de la ventana habilitada por el Director, o con `upfrontWindowEnabled = false` |
| `InvalidPaymentPlanScopeException` | 400 | `scopeMonths` pedido excede lo que queda del `Term` según la plantilla anual |
| `StudentInDebtException` | 409 | se intenta matricular (a lo que sea) a un alumno con `Invoice OVERDUE` en cualquiera de sus enrollments, sin pasar por `StudentDebtResolutionService` (decisión 62 — reemplaza a `OutstandingDebtBlocksReenrollmentException`) |
| `CreditNoteNotFoundException` | 404 | id de nota de crédito inexistente |
| `InsufficientCreditBalanceException` | 400 | se intenta pagar con `CREDIT_BALANCE` un monto mayor al saldo disponible del alumno |
| `ArcaNetworkException` | — | no HTTP directo — interna del `ArcaSyncJob`, dispara reintento (decisión 37) |
| `ArcaFiscalValidationException` | — | no HTTP directo — interna del `ArcaSyncJob`, dispara `VALIDATION_FAILED` (decisión 37) |
| `PromotionNotFoundException` | 404 | id de promoción inexistente |
| `PromotionAlreadyClosedException` | 409 | se intenta cerrar una `Promotion` que ya está `CLOSED` |
| `InvalidCreditNoteReasonException` | 400 | `POST /students/{id}/credit-notes` con `reasonType` distinto de `ADMINISTRATIVE_CORRECTION`/`OTHER` (decisión 68) |

Todas agregadas a `GlobalExceptionHandler`, agrupadas por status (mismo patrón existente).

### 19. DTOs propuestos (`dto/`)

> 🔷 **[MIGRADO COMPLETO → Fases 6.1-6.11]** — Fase 6.1: `CreatePaymentPlanOptionRequest`, `MonetaryAdjustmentValueRequest`, `SelectPaymentPlanRequest`, `InvoiceResponse` (+ campos de decisión 71), `InvoiceAdjustmentResponse`, `EnrollmentBillingStatusResponse` (versión inicial, `billingStanding` fijo). Fase 6.2: `CreateCollectionsPolicyRequest`, `RegistrarPagoRequest`, `PaymentAllocationRequest`, `PaymentResponse`, `PaymentAllocationResponse`, `PriceBreakdownResponse`/`PriceBreakdownLineResponse`/`PriceBreakdownPaymentResponse`. Fase 6.3: `EnrollmentBillingStatusResponse` (completa, `billingStanding` real). Fase 6.4: `CreateScholarshipRequest`, `ScholarshipResponse`, `ReinstateEnrollmentRequest`. Fase 6.5: `CreatePromotionRequest`, `CreatePromotionBenefitRequest`, `PromotionResponse`, `PromotionBenefitResponse`. Fase 6.6: `CreditNoteResponse`, `CreateCreditNoteRequest`. Fase 6.7: `CreateAdHocInvoiceRequest`. Fase 6.8: `FiscalInvoiceResponse`. Fase 6.11: `StudentProductsResponse`/`ProductResponse`/`PaymentPlanSummary`/`ProductRef`, `PaymentBreakdownResponse`/`PaymentBreakdownInvoiceResponse`. Toda la lista está migrada (`SubscriptionTier`/`Subscription` DTOs inferidos en Fase 6.10).

```java
public record CreatePaymentPlanOptionRequest(
        @NotBlank String description, @NotNull PaymentPlanCadence cadence, MonetaryAdjustmentValueRequest upfrontDiscount,
        boolean upfrontWindowEnabled, LocalDate upfrontWindowStart, LocalDate upfrontWindowEnd) {}
// Forma de entrada de MonetaryAdjustmentValue vía JSON — exactamente uno de los dos, validado en el service (no en Bean Validation) para dar un mensaje de dominio claro (AdjustmentExceedsBaseAmountException-style) en vez de un 400 genérico de deserialización.
public record MonetaryAdjustmentValueRequest(BigDecimal fixedAmount, BigDecimal percentage) {}
public record SelectPaymentPlanRequest(@NotNull Long paymentPlanOptionId, Integer scopeMonths) {}   // scopeMonths obligatorio solo si la option es UPFRONT
public record InvoiceResponse(
        Long id, String feeType, String period, LocalDate dueDate, BigDecimal baseAmount,
        BigDecimal amountDue, BigDecimal saldoPendiente, String status,
        List<InvoiceAdjustmentResponse> adjustments, String fiscalInvoiceStatus,
        LocalDateTime createdAt, LocalDateTime updatedAt,
        String cancelledByName, String cancelledReason, LocalDateTime cancelledAt) {}   // decisión 67 — null los tres últimos si nunca se canceló
public record FiscalInvoiceResponse(
        Long invoiceId, String status, String invoiceType, String cae, String number,
        LocalDateTime issuedAt, String copyStorageRef, LocalDateTime createdAt, LocalDateTime updatedAt) {}
public record InvoiceAdjustmentResponse(String type, BigDecimal resolvedAmount, String reason, String appliedByName, LocalDateTime appliedAt) {}   // decisión 67 — appliedByName null = aplicado por el sistema (sweep de mora, promoción)
public record RegistrarPagoRequest(
        @NotEmpty List<PaymentAllocationRequest> allocations, @NotNull PaymentMethod method,
        boolean rejected, String rejectionReason, String externalReference, Integer cardInstallments, String notes) {}
public record PaymentAllocationRequest(@NotNull Long invoiceId, @NotNull BigDecimal amountApplied) {}
public record PaymentResponse(
        Long id, BigDecimal amount, String method, String status, String rejectionReason,
        String registeredByName, Integer cardInstallments, LocalDateTime paidAt,
        LocalDateTime createdAt, LocalDateTime updatedAt, List<PaymentAllocationResponse> allocations) {}
public record PaymentAllocationResponse(Long invoiceId, BigDecimal amountApplied) {}
public record CreateScholarshipRequest(
        MonetaryAdjustmentValueRequest value, @NotBlank String reason, @NotNull LocalDate validFrom, LocalDate validUntil) {}
public record ScholarshipResponse(
        Long id, String valueType, BigDecimal valueAmount, String reason, LocalDate validFrom, LocalDate validUntil,
        String grantedByName, LocalDateTime grantedAt) {}   // decisión 67 — valueType "FIXED"|"PERCENTAGE", igual patrón que MonetaryAdjustmentValueRequest
public record CreateCollectionsPolicyRequest(
        @NotNull Integer gracePeriodDays, @NotNull BigDecimal surchargePercentage,
        @NotNull Integer suspensionAfterDays, @NotNull Integer withdrawalAfterDays) {}
public record EnrollmentBillingStatusResponse(String billingStanding, LocalDateTime billingStandingUpdatedAt, List<InvoiceResponse> invoices) {}
public record ReinstateEnrollmentRequest(@NotNull ReinstatementDecision decision) {}   // enum SALDAR|CONDONAR
public record CreatePromotionRequest(
        @NotBlank String description, @NotNull LocalDate eligibilityValidFrom, @NotNull LocalDate eligibilityValidTo,
        @NotEmpty List<CreatePromotionBenefitRequest> benefits) {}   // course/program/subscriptionTier: exactamente uno, se resuelve del path del endpoint (ver más abajo)
public record CreatePromotionBenefitRequest(
        @NotNull FeeType feeType, @NotNull MonetaryAdjustmentValueRequest value, Integer invoiceScopeCount) {}   // null = sin límite
public record PromotionResponse(
        Long id, String description, LocalDate eligibilityValidFrom, LocalDate eligibilityValidTo, String status,
        String createdByName, LocalDateTime createdAt, String closedByName, LocalDateTime closedAt,   // decisión 67 — los dos últimos null mientras status = ACTIVE
        List<PromotionBenefitResponse> benefits) {}
public record PromotionBenefitResponse(Long id, String feeType, BigDecimal resolvedSample, Integer invoiceScopeCount) {}
public record CreateAdHocInvoiceRequest(
        @NotNull FeeType feeType, @NotNull BigDecimal amount, @NotNull LocalDate dueDate, @NotBlank String description,
        Long subjectId, Long examBoardRegistrationId) {}   // decisión 28, subjectId/examBoardRegistrationId opcionales (decisión 53)
public record CreditNoteResponse(
        Long id, Long studentId, BigDecimal amount, BigDecimal remainingAmount, String reasonType, String reason, String status,
        String createdByName, LocalDateTime createdAt, LocalDateTime updatedAt) {}
public record CreateCreditNoteRequest(
        @NotNull BigDecimal amount, @NotNull CreditNoteReasonType reasonType, @NotBlank String reason) {}   // decisión 68 — el service valida que reasonType sea ADMINISTRATIVE_CORRECTION u OTHER; EARLY_WITHDRAWAL_UPFRONT_UNUSED/RETROACTIVE_SCHOLARSHIP se rechazan acá (InvalidCreditNoteReasonException, 400) porque esos dos solo nacen automáticos desde sus services (decisiones 25, 43), nunca a mano
```

### 20. Endpoints y autorización

> 🔷 **[MIGRADO COMPLETO → Fases 6.1-6.11]** — Fase 6.1: configuración de plan de pago (`payment-plan-options`, `year-billing-templates`), selección de plan del alumno, `GET .../invoices` (lectura). Fase 6.2: `POST /collections-policy`, `GET /collections-policy/current`, `POST /payments`, `POST /invoices/{id}/adjustments`, `GET .../price-breakdown`. Fase 6.3: `GET /students/{id}/billing-overview`, `GET /me/billing-standing`. Fase 6.4: `POST .../scholarships`, `POST /students/{id}/reenrollment/{programOrCourseId}`. Fase 6.5: `POST .../promotions`, `POST /promotions/{id}/close`, `GET /promotions?status=active`, `GET /reports/billing/promotions/lost-benefits`. Fase 6.6: `GET .../credit-notes`, `POST /students/{id}/credit-notes`. Fase 6.7: `POST .../invoices/ad-hoc`. Fase 6.8: `GET .../fiscal-invoice`. Fase 6.9: `POST /webhooks/mercado-pago`. Fase 6.10: `POST /subscription-tiers`, `POST /subscriptions`, `GET /me/subscription`. Fase 6.11: `GET /students/{id}/products`, `GET .../payments/{id}/breakdown`, `GET /reports/billing/*` (batch-executions, students, scholarships, discounts, cash-flow, failed-payments, analytics, payment-plan-history, reenrollment-churn). Todos los endpoints de la spec están migrados.

```
# Configuración (Administrativo/Director)
POST   /courses/{id}/payment-plan-options          CreatePaymentPlanOptionRequest  -> 201  ADMINISTRATIVO
POST   /programs/{id}/payment-plan-options          CreatePaymentPlanOptionRequest  -> 201  ADMINISTRATIVO
POST   /programs/{id}/year-billing-templates         ...                            -> 201  ADMINISTRATIVO
POST   /collections-policy                          CreateCollectionsPolicyRequest -> 201  ADMINISTRATIVO|DIRECTOR
GET    /collections-policy/current                                                 -> 200  ADMINISTRATIVO|DIRECTOR

# Plan del alumno
POST   /course-enrollments/{id}/payment-plan        SelectPaymentPlanRequest       -> 201  ADMINISTRATIVO|autoservicio alumno
POST   /program-enrollments/{id}/payment-plan       SelectPaymentPlanRequest       -> 201  ADMINISTRATIVO|autoservicio alumno

# Cuotas y pagos
GET    /course-enrollments/{id}/invoices                                      -> 200  ADMINISTRATIVO|DIRECTOR
GET    /program-enrollments/{id}/invoices                                     -> 200  ADMINISTRATIVO|DIRECTOR
GET    /students/{id}/billing-overview                                            -> 200  ADMINISTRATIVO|DIRECTOR   (vista 360°, ver Reporting)
GET    /me/invoices                                                           -> 200  autoservicio alumno
GET    /me/billing-standing                                                       -> 200  autoservicio alumno
GET    /me/invoices/{id}/fiscal-invoice                                       -> 200  autoservicio alumno (comprobante propio, 404 si esa Invoice no es del alumno autenticado)
GET    /invoices/{id}/fiscal-invoice                                          -> 200  ADMINISTRATIVO|DIRECTOR (misma copia, vista institucional — pedido funcional: "guardar copia para nosotros y para el alumno")
GET    /invoices/{id}/price-breakdown                                         -> 200  ADMINISTRATIVO|DIRECTOR (decisión 61, ver "Transparencia de precio")
GET    /me/invoices/{id}/price-breakdown                                      -> 200  autoservicio alumno
POST   /payments                                    RegistrarPagoRequest          -> 201  ADMINISTRATIVO|autoservicio alumno (solo sobre invoices propias)
POST   /invoices/{id}/adjustments               CreateInvoiceAdjustmentRequest -> 201  ADMINISTRATIVO (decisión 57: la Invoice se lockea con findByIdForUpdate antes de aplicarAjuste, mismo criterio que un pago)
POST   /webhooks/mercado-pago                       (payload de Mercado Pago)      -> 200  sin rol, validado por firma del gateway
POST   /course-enrollments/{id}/invoices/ad-hoc  CreateAdHocInvoiceRequest  -> 201  ADMINISTRATIVO (decisión 28)
POST   /program-enrollments/{id}/invoices/ad-hoc CreateAdHocInvoiceRequest  -> 201  ADMINISTRATIVO (decisión 28)

# Reincorporación tras baja por falta de pago
POST   /students/{id}/reenrollment/{programOrCourseId}   {decision: SALDAR|CONDONAR}  -> 200  ADMINISTRATIVO|DIRECTOR (CONDONAR exige DIRECTOR)

# Saldos a favor (decisión 25-26)
GET    /students/{id}/credit-notes                                                -> 200  ADMINISTRATIVO|DIRECTOR
GET    /me/credit-notes                                                           -> 200  autoservicio alumno
POST   /students/{id}/credit-notes                  CreateCreditNoteRequest       -> 201  ADMINISTRATIVO|DIRECTOR (decisión 68 — corrección manual, ej. cobro duplicado; reasonType=ADMINISTRATIVE_CORRECTION)

# Becas
POST   /scholarships                                CreateScholarshipRequest      -> 201  ADMINISTRATIVO|DIRECTOR
GET    /scholarships?status=active                                                -> 200  ADMINISTRATIVO|DIRECTOR

# Promociones (decisión 59) — el Director las abre/cierra, el Administrativo solo consulta
POST   /courses/{id}/promotions                     CreatePromotionRequest        -> 201  DIRECTOR
POST   /programs/{id}/promotions                     CreatePromotionRequest        -> 201  DIRECTOR
POST   /subscription-tiers/{id}/promotions           CreatePromotionRequest        -> 201  DIRECTOR
POST   /promotions/{id}/close                                                     -> 204  DIRECTOR (cierre anticipado, setea closedBy/closedAt — decisión 67)
GET    /promotions?status=active                                                  -> 200  ADMINISTRATIVO|DIRECTOR

# Suscripciones
POST   /subscription-tiers                          ...                           -> 201  ADMINISTRATIVO|DIRECTOR
POST   /subscriptions                               ...                           -> 201  ADMINISTRATIVO|autoservicio alumno
GET    /me/subscription                                                           -> 200  autoservicio alumno

# Reporting (ver sección dedicada)
GET    /reports/billing/students?standing=OVERDUE&period=2026-08                  -> 200  ADMINISTRATIVO|DIRECTOR
GET    /reports/billing/cash-flow?from=2026-06&to=2026-12                         -> 200  ADMINISTRATIVO|DIRECTOR
GET    /reports/billing/failed-payments?from=2026-08-01&to=2026-08-31             -> 200  ADMINISTRATIVO|DIRECTOR
GET    /reports/billing/payment-plan-history/{enrollmentId}                       -> 200  ADMINISTRATIVO|DIRECTOR (recurrencia: historial de PaymentPlanSelection de un enrollment puntual)
GET    /reports/billing/reenrollment-churn?year=2026                              -> 200  ADMINISTRATIVO|DIRECTOR (altas/bajas múltiples por alumno en el año)
GET    /reports/billing/batch-executions?jobName=...                              -> 200  ADMINISTRATIVO|DIRECTOR (decisión 46, últimas corridas de los jobs programados)
GET    /reports/billing/promotions/lost-benefits                                  -> 200  ADMINISTRATIVO|DIRECTOR (decisión 64, cupos de promoción sin usar por cambio de plan)
```

### 21. Migraciones

> 🔷 **[MIGRADO → Fase 6.0]** — el bloque `V22` de acá abajo ya está en [[Fase 6.0 - Baja del sistema viejo]]. El resto de esta sección (`V23`) se migra recién en fases posteriores.

**`V22__drop_legacy_billing.sql`** — elimina por completo lo viejo (decisión 1):
```sql
drop table if exists payment;
drop table if exists invoice;
```

**`V23__billing_and_collections.sql`** — crea todo lo nuevo (esqueleto; el agente que implemente completa columnas exactas siguiendo las entidades de arriba):

> 🔷 **[MIGRADO COMPLETO → Fases 6.1-6.11]** — Fase 6.1: el fragmento de `price_revision` hasta `invoice_adjustment` (inclusive), el índice único `uk_invoice_billable_period` (versión sin acotar a ad-hoc — la versión final acotada la define Fase 6.7), y los `alter table` de timestamps de `program_year_billing_template`/`payment_plan_option`/`payment_plan_selection`/`invoice`. Fase 6.2: `create table payment`, `payment_allocation` (+ unique), `uk_payment_external_reference`, `collections_policy`, sus `alter table` de timestamps, y el seed de `CollectionsPolicy` inicial. Fase 6.3: los `alter table course_enrollment`/`program_enrollment add column billing_standing`/`billing_standing_updated_at`. Fase 6.4: `create table scholarship` + su `alter table` de `granted_at`. Fase 6.5: `create table promotion`/`promotion_benefit`/`promotion_redemption`, los `alter table invoice_adjustment add column promotion_benefit_id`/`invoice add column payment_plan_selection_id`, y el `alter table promotion` de timestamps. Fase 6.6: `create table credit_note`/`credit_note_source_invoice`/`credit_application` + su `alter table` de `created_at`. Fase 6.7: la versión final acotada de `uk_invoice_billable_period` (`WHERE fee_type IN (...)`). Fase 6.8: `create table fiscal_invoice` + su `alter table` de timestamps. Fase 6.9: `create table incoming_webhook_log` + su índice. Fase 6.10: `create table subscription_tier`/`subscription_tier_unlocked_course`/`subscription` + sus `alter table` de timestamps. Fase 6.11: `create table batch_execution_log`/`billing_daily_snapshot`. Todo el DDL de `V23` está migrado.

```sql
create table price_revision (...);
create table program_year_billing_template (...);
create table program_year_billing_template_fee_date (...);
create table payment_plan_option (...);
create table payment_plan_selection (...);
create table invoice (
    ...,
    -- Auditoría: rastro de quién canceló y por qué (ej. baja voluntaria).
    cancelled_by_id bigint, cancelled_reason varchar(500), cancelled_at timestamp(6),
    constraint chk_invoice_billable check (
        (num_nonnulls(course_enrollment_id, program_enrollment_id, subscription_id) = 1)
    ),
    constraint fk_invoice_cancelled_by foreign key (cancelled_by_id) references person
);
-- Decisión 29 (auditoría): el unique se acota a los 3 FeeType recurrentes — los ad-hoc (EXAM_RIGHT,
-- RETAKEN_SUBJECT_FEE, DEGREE_ISSUANCE, ADMINISTRATIVE_FEE) pueden repetirse en el mismo mes.
create unique index uk_invoice_billable_period on invoice
    (course_enrollment_id, program_enrollment_id, subscription_id, fee_type, period)
    where fee_type in ('TUITION', 'ENROLLMENT_FEE', 'SUBSCRIPTION_FEE');
create table invoice_adjustment (
    ...,
    value jsonb not null,        -- MonetaryAdjustmentValue serializado (decisión 21), reemplaza a las columnas amount/percentage nullable
    resolved_base numeric(12,2) not null   -- snapshot de la base contra la que se resolvió (decisión 30)
);
create table payment (...);   -- incluye status con el valor nuevo PENDING_GATEWAY_CONFIRMATION (decisión 24), y CREDIT_BALANCE como method
create table payment_allocation (
    ...,
    constraint uk_payment_allocation unique (payment_id, invoice_id)
);
create unique index uk_payment_external_reference on payment (external_reference) where external_reference is not null;  -- idempotencia del webhook de Mercado Pago
create table collections_policy (...);
create table scholarship (
    ...,
    value jsonb not null   -- mismo MonetaryAdjustmentValue que invoice_adjustment
);
create table fiscal_invoice (
    ...,
    retry_count int not null default 0, last_error_message varchar(1000), next_retry_at timestamp(6),   -- decisión 36
    constraint uk_fiscal_invoice_invoice unique (invoice_id)
);
create table subscription_tier (...);
create table subscription_tier_unlocked_course (...);
create table subscription (...);
-- Solo una PaymentPlanSelection "abierta" (sin cerrar) por billable a la vez (brainstorming, casos borde).
create unique index uk_payment_plan_selection_open on payment_plan_selection
    (coalesce(course_enrollment_id, 0), coalesce(program_enrollment_id, 0), coalesce(subscription_id, 0))
    where effective_to is null;

-- Auditoría, decisiones 25-26: saldo a favor por baja anticipada de un plan UPFRONT ya pagado.
create table credit_note (
    id bigint generated by default as identity,
    student_id bigint not null, amount numeric(12,2) not null,
    reason_type varchar(40) not null, reason varchar(500) not null,   -- reason_type: decisión 68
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

-- Auditoría, decisión 35: log de eventos crudos de Mercado Pago para procesar fuera de orden correctamente.
create table incoming_webhook_log (
    id bigint generated by default as identity,
    external_reference varchar(255) not null, gateway_event_type varchar(50) not null,
    gateway_timestamp timestamp(6) not null, received_at timestamp(6) not null,
    status varchar(30) not null, raw_payload jsonb,
    primary key (id)
);
create index ix_incoming_webhook_log_reference on incoming_webhook_log (external_reference, gateway_timestamp desc);

-- Decisión 59: promociones con ventana de elegibilidad.
create table promotion (
    id bigint generated by default as identity,
    description varchar(200) not null,
    course_id bigint, program_id bigint, subscription_tier_id bigint,
    eligibility_valid_from date not null, eligibility_valid_to date not null,
    status varchar(20) not null, created_by_id bigint not null,
    primary key (id),
    constraint chk_promotion_scope check (num_nonnulls(course_id, program_id, subscription_tier_id) = 1),
    constraint fk_promotion_course foreign key (course_id) references course,
    constraint fk_promotion_program foreign key (program_id) references program,
    constraint fk_promotion_tier foreign key (subscription_tier_id) references subscription_tier,
    constraint fk_promotion_created_by foreign key (created_by_id) references person
);
create table promotion_benefit (
    id bigint generated by default as identity,
    promotion_id bigint not null, fee_type varchar(30) not null,
    value jsonb not null, invoice_scope_count int,
    primary key (id),
    constraint fk_promotion_benefit_promotion foreign key (promotion_id) references promotion
);
create table promotion_redemption (
    id bigint generated by default as identity,
    promotion_id bigint not null,
    -- Decisión 60: atada a UNA PaymentPlanSelection puntual, no al billable — si el alumno cambia de
    -- plan, la selección nueva no tiene fila acá y el beneficio no se traslada.
    payment_plan_selection_id bigint not null,
    redeemed_at timestamp(6) not null,
    primary key (id),
    constraint fk_pr_promotion foreign key (promotion_id) references promotion,
    constraint fk_pr_payment_plan_selection foreign key (payment_plan_selection_id) references payment_plan_selection,
    -- Una sola redención por selección de plan — "no se combinan promociones entre sí" (decisión 59).
    constraint uk_promotion_redemption_selection unique (payment_plan_selection_id)
);
alter table invoice_adjustment add column promotion_benefit_id bigint,
    add constraint fk_ia_promotion_benefit foreign key (promotion_benefit_id) references promotion_benefit;
alter table invoice add column payment_plan_selection_id bigint,
    add constraint fk_invoice_payment_plan_selection foreign key (payment_plan_selection_id) references payment_plan_selection;   -- decisión 60, nullable (las ad-hoc no tienen plan)

alter table course_enrollment add column billing_standing varchar(30) not null default 'UP_TO_DATE',
    add column billing_standing_updated_at timestamp(6);
alter table program_enrollment add column billing_standing varchar(30) not null default 'UP_TO_DATE',
    add column billing_standing_updated_at timestamp(6);

-- Decisión 67: timestamps y auditoría de acciones excepcionales — columnas que faltaban en las
-- entidades ya creadas arriba. Se agrupan acá en vez de repetir cada CREATE TABLE completo.
alter table program_year_billing_template add column created_by_id bigint not null, add column created_at timestamp(6) not null,
    add constraint fk_pybt_created_by foreign key (created_by_id) references person;
alter table payment_plan_option add column created_by_id bigint not null, add column created_at timestamp(6) not null, add column updated_at timestamp(6) not null,
    add constraint fk_ppo_created_by foreign key (created_by_id) references person;
alter table payment_plan_selection add column created_by_id bigint not null, add column created_at timestamp(6) not null,
    add constraint fk_pps_created_by foreign key (created_by_id) references person;
alter table invoice add column updated_at timestamp(6) not null;
alter table payment add column card_installments int, add column created_at timestamp(6) not null, add column updated_at timestamp(6) not null;
alter table payment_allocation add column created_at timestamp(6) not null;
alter table collections_policy add column created_at timestamp(6) not null;
alter table scholarship add column granted_at timestamp(6) not null;
alter table credit_application add column created_at timestamp(6) not null;
alter table promotion add column created_at timestamp(6) not null, add column closed_by_id bigint, add column closed_at timestamp(6),
    add constraint fk_promotion_closed_by foreign key (closed_by_id) references person;
alter table fiscal_invoice add column created_at timestamp(6) not null, add column updated_at timestamp(6) not null;
alter table subscription_tier add column created_by_id bigint not null, add column created_at timestamp(6) not null, add column updated_at timestamp(6) not null,
    add constraint fk_st_created_by foreign key (created_by_id) references person;
alter table subscription add column billing_standing_updated_at timestamp(6), add column created_at timestamp(6) not null, add column updated_at timestamp(6) not null,
    add column cancelled_by_id bigint, add column cancelled_at timestamp(6),
    add constraint fk_subscription_cancelled_by foreign key (cancelled_by_id) references person;

-- Seed: sin esto, el primer arranque no tiene ninguna CollectionsPolicy vigente (ver "Impacto en código existente").
-- Valores placeholder (30/60 días) a confirmar con el dueño del producto antes de producción (pregunta abierta 4 de la spec funcional).
insert into collections_policy (grace_period_days, surcharge_percentage, suspension_after_days, withdrawal_after_days, effective_from, created_by_id)
    values (10, 0.10, 30, 60, current_date, (select id from person order by id limit 1));
```

`num_nonnulls` es una función nativa de Postgres — usable directo en el `CHECK`, sin trigger.

### Impacto en código existente

> 🔷 **[MIGRADO → Fase 6.0]** — el punto de `GraduationRequestService.verificarDeuda` y el punto de `InvoiceController`/`MeInvoiceController` (baja del código viejo) ya están en [[Fase 6.0 - Baja del sistema viejo]]. Los otros dos puntos de esta sección (`PriceRevision` en alta/edición, seed de `CollectionsPolicy`) se migran en Fase 6.1.

- **`GraduationRequestService.verificarDeuda`** (spec vieja, punto 8 de "Servicios propuestos") llamaba a `InvoiceService.calcularDeuda(studentId)`. Se re-cablea contra el nuevo modelo: deuda = existe alguna `Invoice` `PENDING`/`OVERDUE` de cualquiera de los `ProgramEnrollment` del alumno. Cambiar la inyección de `InvoiceService` a `InvoiceRepository` (o un método nuevo `InvoiceQueryService.tieneDeuda(studentId)`) en `GraduationRequestService`.
- 🔷 **[MIGRADO → Fase 6.1]** **`ProgramService.crear`/`editar` y `CourseService.crear`/`editar`** (ya implementados): se les agrega la creación de una `PriceRevision` nueva con `effectiveFrom = LocalDate.now()` — en `crear`, siempre (nace la primera versión del precio); en `editar`, solo cuando el `price` efectivamente cambió. Sin el hook en `crear`, un `Course`/`Program` recién dado de alta no tendría ninguna `PriceRevision` y `InvoiceFactory` no podría resolver ningún precio al generar la primera cuota — corrección sobre la versión anterior de esta spec, que solo mencionaba `editar`.
- 🔷 **[MIGRADO → Fase 6.2]** **`V23__billing_and_collections.sql` inserta una `CollectionsPolicy` inicial** (`gracePeriodDays=10, surchargePercentage` y `suspensionAfterDays`/`withdrawalAfterDays` a confirmar con el dueño del producto — ver Preguntas abiertas de la spec funcional, valores placeholder razonables mientras tanto: 30 y 60) — sin esto, el primer arranque del sistema no tendría ninguna política vigente y `InvoiceOverdueSweepService`/`EnrollmentBillingComplianceSweepService` no tendrían de dónde resolver `resolverVigente(hoy)`.
- **`InvoiceController`, `MeInvoiceController`, `InvoiceService`, `PaymentService` (viejo), sus DTOs (`CreateInvoiceRequest`, `InvoiceResponse`, `PaymentResponse` viejo, `PaymentStandingResponse`, `DebtSummaryResponse`) y tests asociados** se eliminan del repo.

## Observabilidad

[[#Índice|↑ Volver al índice]]

> 🔷 **[MIGRADO → Fase 6.11]** — toda esta sección (incluidas SLO/alertas, multi-nodo, PII) ya está en [[Fase 6.11 - Productos, cobro manual y observabilidad]].

- `InvoiceOverdueSweepService` y `EnrollmentBillingComplianceSweepService` loguean en `INFO` cuántas `Invoice`/enrollments procesaron y cuántas transiciones de estado aplicaron en cada corrida — necesario para que Soporte pueda confirmar "corrió el sweep de hoy y afectó a N alumnos" sin leer código.
- Cada transición a `SUSPENDED`/`WITHDRAWN_FOR_NONPAYMENT` loguea en `WARN` con el id del enrollment y el motivo (días de mora) — es una acción con impacto real sobre un alumno, debe quedar rastreable en los logs sin tener que consultar la base.
- 🔷 **[MIGRADO → Fase 6.8]** `ArcaInvoiceEmitter` (stub) loguea en `INFO` cada vez que deja una `FiscalInvoice` en `EMISSION_PENDING` — así, cuando se conecte el cliente real, es fácil ver cuántas quedaron pendientes de la etapa stub.
- El resto de los services (`PaymentService`, altas de `Scholarship`/`CollectionsPolicy`) no agrega logging más allá de las excepciones de dominio ya centralizadas en `GlobalExceptionHandler` — no hace falta más para operaciones síncronas con respuesta HTTP inmediata.
- **`BatchExecutionLog`** (decisión 46, auditoría ronda 2) reemplaza/complementa el logueo en texto plano de los dos sweeps de arriba con un registro consultable: `GET /reports/billing/batch-executions?jobName=...` (`ADMINISTRATIVO|DIRECTOR`) devuelve las últimas corridas de cada job, para que Soporte no dependa de tener acceso a los logs del contenedor para confirmar que algo corrió anoche.
- **Métricas Micrometer** (decisión 47, auditoría ronda 2 — el proyecto ya trae `spring-boot-starter-actuator`, sin dependencia nueva): `billing_invoices_generated_total` (counter, tag `feeType`), `billing_payments_processed_amount` (counter, tag `method`), `billing_overdue_accounts_count` (gauge, recalculado en cada corrida de `EnrollmentBillingComplianceSweepService`), `billing_arca_errors_total` (counter, tag `errorType` = `NETWORK`/`VALIDATION`). Expuestas vía el endpoint `/actuator/prometheus` que Actuator ya sabe servir una vez agregado `micrometer-registry-prometheus` (única dependencia nueva de esta sección, un adaptador de formato, no un mecanismo nuevo).
- **`BillingDailySnapshot`** (decisión 52, auditoría ronda 3) — un renglón por día con el estado agregado del negocio (cuotas pendientes/vencidas, suspendidos, cobrado, rechazado, backlog fiscal, etc.), consultable vía la vista 360°/reportes. Complementa a `BatchExecutionLog`: uno dice "el job corrió", el otro dice "así estaba el negocio ese día" — dos preguntas distintas que un log de texto no responde bien ninguna de las dos.
- **Métricas de intento/éxito por transición** (decisión 69, research sobre un sistema real de suscripciones): `billing_suspension_attempt_total`/`billing_suspension_success_total` y `billing_withdrawal_attempt_total`/`billing_withdrawal_success_total` (ambos counters, incrementados en `EnrollmentBillingComplianceSweepService` cada vez que intenta esa transición y cada vez que efectivamente la logra) — permiten ver una tasa de éxito por transición sin reconstruirla a mano desde logs; una caída de esa tasa es una señal de degradación silenciosa que un contador global no muestra. Se agrega también `billing_webhook_ignored_total` (counter, tag `reason` = `OUT_OF_ORDER`|`DUPLICATE`, incrementado en `MercadoPagoWebhookService`) para distinguir de un vistazo "esto se ignoró a propósito" de un error real.

### SLO y alertas recomendadas (decisión, auditoría ronda 3 — umbrales de partida, no infraestructura de alerting implementada en esta fase)

| Señal | Umbral sugerido | Por qué |
|---|---|---|
| `Payment PENDING_GATEWAY_CONFIRMATION` de más de 2 horas | Alerta | El job de reconciliación corre cada 30 min — si algo lleva 2 horas sin resolverse, el job mismo está fallando, no solo el pago puntual. |
| `FiscalInvoice EMISSION_PENDING` con `retryCount > 5` | Alerta | Un reintento que no converge después de 5 intentos probablemente no es un problema de red transitorio. |
| `BatchExecutionLog` sin corrida en las últimas 26 horas para un job diario | Alerta (missing run) | El job debería correr una vez por día — su ausencia es tan importante como un fallo. |
| `BatchExecutionLog.candidatesFound != recordsProcessed + recordsFailed` | Alerta | Contradice la garantía de cobertura del keyset pagination (decisión 50) — si pasa, hay un bug nuevo. |
| Duración de un sweep (p95) | SLO interno, sin umbral fijo todavía — a definir con datos reales de producción | No hay volumen de datos real todavía para fijar un número con sentido; se documenta como pendiente en vez de inventar un umbral sin base. |

**Multi-nodo** (T10, auditoría ronda 3): si el backend llega a correr en más de una instancia, los `@Scheduled` de este módulo necesitan un lock distribuido (ej. ShedLock) para que dos nodos no corran el mismo sweep en paralelo — hoy el despliegue es single-instance (verificar contra la infra real antes de production), así que no se implementa todavía; se deja documentado como prerequisito si el despliegue cambia, no como código pendiente de esta fase.

**Retención y PII del payload crudo de webhooks** (T09, auditoría ronda 3): `IncomingWebhookLog.rawPayload` se guarda para diagnóstico manual — no se define en esta spec una política formal de retención/expurgo ni un catálogo de qué campos podrían ser sensibles (Mercado Pago no debería mandar datos de tarjeta completos en el webhook, pero no está verificado). Se deja como pendiente de una revisión de seguridad puntual antes de producción, no se improvisa una política sin ese análisis.

## Máquinas de estado (formalización, auditoría ronda 3 — T08)

[[#Índice|↑ Volver al índice]]

### `Invoice`

> 🔷 **[MIGRADO → Fase 6.1]** — ver [[Fase 6.1 - Núcleo de facturación]].

```mermaid
stateDiagram-v2
    [*] --> PENDING: generación
    PENDING --> OVERDUE: vence gracia sin pago
    PENDING --> PAID: allocations cubren getAmountDue()
    OVERDUE --> PAID: allocations cubren getAmountDue()
    PENDING --> WAIVED: ajuste deja saldo en 0
    OVERDUE --> WAIVED: ajuste deja saldo en 0
    PENDING --> CANCELLED: baja voluntaria
    PAID --> [*]
    WAIVED --> [*]
    CANCELLED --> [*]
```

| Desde | Hacia | Disparador | Quién |
|---|---|---|---|
| — | `PENDING` | Generación (mensual, upfront, ad-hoc, reincorporación) | `InvoiceGenerationService`/`InvoiceFactory` |
| `PENDING` | `OVERDUE` | Vence el período de gracia sin pago | `InvoiceOverdueSweepService` |
| `PENDING`/`OVERDUE` | `PAID` | La suma de `PaymentAllocation` confirmadas cubre `getAmountDue()` | `PaymentService.registrarPago` |
| `PENDING`/`OVERDUE` | `WAIVED` | Un ajuste (beca, descuento, `WAIVE_DEBT`) deja `getSaldoPendiente()` en cero | `Invoice.aplicarAjuste` (invariante del propio agregado) |
| `PENDING` | `CANCELLED` | Baja voluntaria del enrollment, antes del vencimiento | `EnrollmentWithdrawalCreditService` |
| `PAID`, `WAIVED`, `CANCELLED` | — | **Terminales — ninguna transición sale de estos tres.** Una corrección se expresa como un `CreditNote`/ajuste nuevo sobre otra fila, nunca reabriendo esta. | — |

### `Payment`

> 🔷 **[MIGRADO → Fase 6.2]** — ver [[Fase 6.2 - Pagos y allocations]].

```mermaid
stateDiagram-v2
    [*] --> CONFIRMED: pago síncrono
    [*] --> PENDING_GATEWAY_CONFIRMATION: checkout Mercado Pago
    [*] --> REJECTED: rechazo síncrono
    PENDING_GATEWAY_CONFIRMATION --> CONFIRMED: webhook/reconciliación approved
    PENDING_GATEWAY_CONFIRMATION --> REJECTED: webhook/reconciliación rejected
    CONFIRMED --> [*]
    REJECTED --> [*]
```

| Desde | Hacia | Disparador |
|---|---|---|
| — | `CONFIRMED` | Pago síncrono (efectivo/transferencia/tarjeta/crédito) registrado directo | 
| — | `PENDING_GATEWAY_CONFIRMATION` | Checkout de Mercado Pago iniciado, esperando webhook |
| — | `REJECTED` | Pago rechazado desde el inicio (síncrono) o por webhook |
| `PENDING_GATEWAY_CONFIRMATION` | `CONFIRMED` | Webhook `approved` (o reconciliación) |
| `PENDING_GATEWAY_CONFIRMATION` | `REJECTED` | Webhook `rejected` (o reconciliación) |
| `CONFIRMED`, `REJECTED` | — | **Terminales.** Un `Payment CONFIRMED` nunca se edita para simular una devolución — eso es el `REFUND` sin diseñar todavía (pregunta abierta funcional 5), nunca una mutación de esta fila. |

### `FiscalInvoice`

> 🔷 **[MIGRADO → Fase 6.8]** — ver [[Fase 6.8 - Facturación electrónica ARCA]].

```mermaid
stateDiagram-v2
    [*] --> EMISSION_PENDING: InvoicePaidEvent
    EMISSION_PENDING --> EMISSION_PENDING: ArcaNetworkException (retryCount++)
    EMISSION_PENDING --> EMITTED: CAE obtenido
    EMISSION_PENDING --> VALIDATION_FAILED: ArcaFiscalValidationException
    VALIDATION_FAILED --> EMISSION_PENDING: corrección manual, reencola
    EMITTED --> [*]
```

| Desde | Hacia | Disparador |
|---|---|---|
| — | `EMISSION_PENDING` | `InvoicePaidEvent` (nace siempre acá) |
| `EMISSION_PENDING` | `EMITTED` | `ArcaSyncJob` — `ArcaClientAdapter.emitirComprobante` devuelve CAE |
| `EMISSION_PENDING` | `EMISSION_PENDING` (mismo estado, `retryCount++`) | `ArcaSyncJob` captura `ArcaNetworkException` |
| `EMISSION_PENDING` | `VALIDATION_FAILED` | `ArcaSyncJob` captura `ArcaFiscalValidationException` |
| `VALIDATION_FAILED` | `EMISSION_PENDING` | Corrección manual del Administrativo (dato fiscal corregido) reencola para reintento — no automático |
| `EMITTED` | — | **Terminal.** |

## Tests

[[#Índice|↑ Volver al índice]]

Mismo patrón que el resto del backend: integración real contra Postgres vía Testcontainers (`AbstractIntegrationTest`), nombres de test en español describiendo escenario + resultado esperado. Cada uno de los casos de uso pedidos, con datos concretos:

> 🔷 **[MIGRADO COMPLETO → Fases 6.1-6.11]** — Fase 6.1: tests 1, 2, 4, 16, 20, 21, 29-43, 53-59, 67, 69. Fase 6.2: tests 10, 12 (parcial), 13, 14, 18, 19, 70 (parcial), 83. Fase 6.3: tests 3, 5, 6, 7, 8, 9, 24-28, 66, 70 (completo), 79 (parcial). Fase 6.4: tests 11, 44-49, 68, 80, 81, 82, 118-120, 129 (parcial). Fase 6.5: tests 108-117, 122, 123. Fase 6.6: tests 15, 25 (referencia), 71-75, 106, 129 (completo), 130. Fase 6.7: tests 76, 77, 78. Fase 6.8: tests 23, 60, 61, 86, 87. Fase 6.9: tests 62, 63, 64, 65, 12 (completo). Fase 6.10: tests 17, 22. Fase 6.11: tests 50, 51, 52, 84, 85, 88-107, 121, 124-128, 131 (consolidados, ver ese documento). Toda la suite 1-131 tiene fase asignada — auditado y corregido el 2026-09-03 (una primera pasada había omitido 24, 26-43, 51-59, 67, 69).

1. **`alumnoDeCarreraDeTresAñosIngresandoEnMarzoGeneraCuotasSegúnPlantillaCadaAño`** — `Program` con `totalYears=3`, `ProgramYearBillingTemplate` de 10 cuotas + matrículas 1-mar/1-ago para cada uno de los 3 `Term`. Alumno ingresa marzo año 1. Simulando el paso de los 3 años (avanzando el reloj del sweep), verificar que se generaron exactamente 30 `Invoice` `TUITION` + 6 `ENROLLMENT_FEE`, ninguna de más ni de menos.
2. **`alumnoQueIngresaEnAgostoSoloRecibeCincoCuotasYUnaMatrícula`** — mismo template (10 cuotas, matrículas 1-mar/1-ago), alumno con `enrollmentDate = 2026-08-15`. Verificar 5 `Invoice TUITION` (agosto a diciembre) + 1 `ENROLLMENT_FEE` (la de agosto), y que **no existe ninguna** `Invoice` con `period` anterior a agosto.
3. **`alumnoQueCambiaDePlanDePagoAMitadDeCarreraSigueAlDíaConsistentemente`** — primer semestre `PaymentPlanSelection(UPFRONT)`, pagado completo de una; segundo semestre `PaymentPlanSelection(MONTHLY)`, pagado mes a mes. Verificar `billingStanding = UP_TO_DATE` en todo momento y que la cantidad total de `Invoice` generadas coincide con la suma esperada de ambos tramos.
4. **`cursoDeSeisMesesOfreceUnaCuotaOSeisCuotasSegúnElPlanElegido`** — un `Course` con `durationMonths=6`; un alumno elige `UPFRONT` (1 `Invoice` por el total) y otro `MONTHLY` (6 `Invoice` de un mes cada una). Verificar cantidad y monto de cada caso.
5. **`calcularEstadoDePagoEsCorrectoSinImportarCombinaciónDePlanes`** — reutiliza el escenario 3, agrega una consulta explícita de `billingStanding` en tres momentos distintos del año.
6. **`cuotaVencidaHaceMásDeDiezDíasPasaAOverdueConElRecargoVigente`** — `Invoice PENDING` con `dueDate` hace 11 días, `CollectionsPolicy(gracePeriodDays=10, surchargePercentage=10%)`. Correr el sweep → `status=OVERDUE`, `InvoiceAdjustment(SURCHARGE, 10% del baseAmount)` creado, `getAmountDue()` refleja el recargo.
   - **Borde**: `dueDate` hace exactamente 10 días → **no** pasa a `OVERDUE` todavía (inclusive el día 10, según lo pedido: "del 1 al 10 inclusive").
7. **`alumnoConMoraDeUnMesQuedaSuspendido`** — `Invoice OVERDUE` con `dueDate` hace `suspensionAfterDays` (ej. 30) días. Correr sweep → `billingStanding=SUSPENDED`.
8. **`alumnoSuspendidoSinPagarDosMesesEsDadoDeBajaAutomáticamente`** — `dueDate` hace `withdrawalAfterDays` (ej. 60) días sin pago. Correr sweep → `billingStanding=WITHDRAWN_FOR_NONPAYMENT` **y** `ProgramEnrollment.status=WITHDRAWN` (verificar que efectivamente se llamó a `darDeBaja`, no solo el campo de billing).
9. **`alumnoSuspendidoQuePagaAntesDeDosMesesVuelveAAlDíaSinDarseDeBaja`** — mismo escenario que 7, pero antes de cumplirse `withdrawalAfterDays` se registra un pago que salda la cuota vieja. Correr sweep de nuevo → `billingStanding=UP_TO_DATE`, `ProgramEnrollment.status` sigue `ENROLLED`.
10. **Transiciones de `Invoice.status`** (varios tests puntuales):
    - `PENDING -> PAID` al saldar completo.
    - `PENDING -> OVERDUE -> PAID` (paga después de vencida, con recargo incluido en el monto exigido).
    - Intentar pagar una `Invoice CANCELLED` → 409 `InvoiceNotPayableException`.
    - Intentar pagar una `Invoice WAIVED` → 409 (ya está saldada por beca, no admite pago).
    - Beca del 100% → nace directo en `WAIVED` sin necesitar ningún `Payment`.
11. **`becaParcialYBecaTotalAplicanCorrectamenteAlGenerarLaCuota`** — `Scholarship(percentage=30%)` vigente → cada `Invoice` nueva nace con `InvoiceAdjustment(SCHOLARSHIP, -30%)`, `getAmountDue()` refleja el neto. `Scholarship(percentage=100%)` → la `Invoice` nace directo en `WAIVED`.
12. **`alumnoPagaCuotasConDistintosMediosDePago`** — 3 `Invoice`, pagadas con `CASH`, `TRANSFER` y `MERCADO_PAGO` (con `externalReference`) respectivamente. Verificar que cada `Payment` refleja el método correcto.
13. **`pagoRechazadoNoAfectaElSaldoYQuedaRegistradoParaAuditoría`** — `RegistrarPagoRequest(rejected=true, rejectionReason="Tarjeta rechazada")`. Verificar: `Invoice` sigue `PENDING`, `Payment.status=REJECTED` existe y aparece en el historial, ninguna `PaymentAllocation` fue creada.
14. **`alumnoPagaMatrículaMásCincoMesesDeUnaGeneraSeisInvoicesUnPaymentSeisAllocations`** — verificar exactamente 6 `Invoice` en `PAID`, 1 `Payment`, 6 `PaymentAllocation`, cada `Invoice.getSaldoPendiente() == 0`.
15. **`bajaVoluntariaAMitadDeAñoNoGeneraCuotasFuturasYCancelaLasNoVencidas`** — alumno con `Invoice` futuras (`PENDING`, `dueDate` no vencida) y se lo da de baja (`darDeBaja`, no por falta de pago). Verificar: esas `Invoice` pasan a `CANCELLED`; corriendo el generador de cuotas para el mes siguiente, no se genera ninguna nueva para ese enrollment.
16. **`ajusteDePrecioAMitadDeAñoNoAfectaCuotasYaGeneradas`** — `PriceRevision` nueva con `effectiveFrom` = mitad de año. Verificar: `Invoice` generadas antes mantienen su `baseAmount` viejo; las generadas después usan el nuevo.
17. **`suscripciónAnualConDescuentoGeneraDoceInvoicesConElDescuentoAplicado`** — `PaymentPlanOption(cadence=UPFRONT, upfrontDiscountPercentage=15%)` para una `Subscription` anual. Verificar 12 `Invoice SUBSCRIPTION_FEE`, cada una con `InvoiceAdjustment(DISCOUNT, -15%)`.
18. **`dosAdministrativosRegistrandoPagoSobreLaMismaCuotaEnParaleloNoDuplicaElSaldo`** — mismo patrón que `EnrollmentConcurrencyTest` ya existente (`@Version` en `Invoice`/`Payment`): dos transacciones concurrentes intentando pagar el saldo completo de la misma `Invoice` — una gana, la otra falla por optimistic locking (`ObjectOptimisticLockingFailureException` mapeado a 409) en vez de sobre-pagar.
19. **`ajusteQueSuperaElCienPorCientoDelMontoNuncaDejaSaldoNegativo`** — `Scholarship(percentage=70%)` + `InvoiceAdjustment(DISCOUNT, amount=)` puntual que sumado supere el 100% del `baseAmount`. Verificar `getAmountDue() == 0`, nunca negativo.
20. **`numeroDeCuotaSeCalculaPorPosiciónYSobreviveUnCambioDePlan`** — pedido original del dueño del producto ("contabilizar el número de objeto en el plan de cuota"), verificado explícito para que no quede solo como decisión de diseño sin test: 6 `Invoice` de un `CourseEnrollment` `MONTHLY`, verificar que la posición 1-based en `findByCourseEnrollmentIdOrderByPeriod` da "cuota 1 de 6" .. "cuota 6 de 6". Para un `ProgramEnrollment` que cambia de `UPFRONT` a `MONTHLY` a mitad de año, verificar que las cuotas generadas bajo el primer plan conservan su posición y las nuevas se numeran a continuación, sin recalcular ni duplicar.
21. **`alumnoConCarreraYCursoSimultáneosMantieneEstadosDeFacturaciónIndependientes`** — un alumno con un `ProgramEnrollment` y un `CourseEnrollment` activos a la vez. Se deja la `Invoice` de la carrera vencida hasta `SUSPENDED`; verificar que el `billingStanding` del `CourseEnrollment` sigue `UP_TO_DATE` y sus propias cuotas se siguen generando sin interrupción — confirma que no hay ningún acoplamiento accidental entre los dos tipos de `BillableEnrollment` de un mismo `Student`.
22. **`cursoVendidoPorSuscripciónNoGeneraCuotaPropiaMientrasLaSuscripciónEstáActiva`** — un `Course` incluido en `SubscriptionTier.unlockedCourses`; un alumno con `Subscription ACTIVE` de ese tier no tiene ningún `CourseEnrollment`-`Invoice` propio para ese curso (el acceso es vía la suscripción, no un plan directo) — verifica la decisión 9 de que son caminos de venta paralelos, no acoplados.
23. **`alumnoDescargaSuPropioComprobanteFiscalYElAdministrativoVeLaMismaCopia`** — `FiscalInvoice EMITTED` de una `Invoice` de un alumno. `GET /me/invoices/{id}/fiscal-invoice` autenticado como ese alumno → 200 con los mismos datos que `GET /invoices/{id}/fiscal-invoice` autenticado como `ADMINISTRATIVO`. Autenticado como otro alumno → 404 (mismo criterio 404-no-403 del resto del sistema).
Los tests 1-23 son la suite base (ya cubrían todo lo pedido hasta la ronda anterior). Lo que sigue son los **10 puntos agregados en la última ronda, cada uno con todas las variantes que se pueden dar** — no un test por punto, un test por variante, para que quede exhaustivo y no falte ningún camino real.

> 🔷 **[MIGRADO → Fase 6.3]** — tests 24-28 (agregados en la revisión de completitud) ahora en [[Fase 6.3 - Mora, suspensión y baja automática]].

### Punto 1 — un suspendido/dado de baja no debe seguir generando deuda

24. **`suspendidoNoGeneraCuotaNuevaElMesSiguiente`** — `ProgramEnrollment` académicamente `ENROLLED` pero `billingStanding=SUSPENDED`. Correr `InvoiceGenerationService` para el mes siguiente → cero `Invoice` nuevas.
25. **`withdrawnForNonpaymentTampocoGeneraNada`** — mismo caso con `billingStanding=WITHDRAWN_FOR_NONPAYMENT` (aunque ya debería estar excluido por `status` académico `WITHDRAWN`, se verifica el chequeo explícito como segunda barrera, no solo confiar en el filtro de `status`).
26. **`alSaldarLaDeudaViejaSeRetomaLaGeneraciónSinRecuperarLosMesesSalteados`** — alumno `SUSPENDED` desde hace 2 meses paga y vuelve a `UP_TO_DATE`; corriendo el generador para el mes actual, se genera solo la cuota del mes actual — **no** aparecen retroactivas las 2 que se saltearon estando suspendido.
27. **`laMismaReglaAplicaAlosTresTiposDeBillable`** — variantes idénticas a 24 repetidas para `CourseEnrollment` y para `Subscription` — confirma que el chequeo vive en `BillableEnrollment` genérico, no duplicado (y potencialmente inconsistente) por tipo.
28. **`bajaManualPorAdministrativoDetieneLaGeneraciónDeInmediato`** — un `darDeBaja` manual (no por mora) también deja de generar cuotas desde el mes siguiente, sin depender de que el sweep de cobranza haya corrido.

> 🔷 **[MIGRADO → Fase 6.1]** — tests 29-34 (agregados en la revisión de completitud) ahora en [[Fase 6.1 - Núcleo de facturación]].

### Punto 2 — ventana de pago adelantado configurable por el Director

29. **`opciónDeshabilitadaRechazaLaElecciónSiempre`** — `upfrontWindowEnabled=false` → elegirla en cualquier fecha → 409 `UpfrontWindowClosedException`.
30. **`fechaAntesDeLaVentanaRechaza`** — habilitada, `hoy < upfrontWindowStart` → 409.
31. **`fechaDespuésDeLaVentanaRechaza`** — habilitada, `hoy > upfrontWindowEnd` → 409.
32. **`bordeInclusiveInicioYFinDeVentanaAceptan`** — `hoy == upfrontWindowStart` → 201; `hoy == upfrontWindowEnd` → 201 (ambos extremos inclusive, no exclusive).
33. **`dosCarrerasConVentanasDistintasNoSeInterfieren`** — `Program A` con ventana marzo-abril, `Program B` con ventana junio-julio; en mayo, `A` rechaza y `B` también (ninguno en su ventana) — confirma que la ventana es por `PaymentPlanOption`, no un valor global.
34. **`opciónMonthlyNuncaSeVeAfectadaPorLaVentana`** — con la ventana `UPFRONT` cerrada o fuera de fecha, elegir `MONTHLY` sigue funcionando siempre (la ventana no es una propiedad del enrollment ni del alumno, es de la opción `UPFRONT` puntual).

> 🔷 **[MIGRADO → Fase 6.1]** — tests 35-40 ahora en [[Fase 6.1 - Núcleo de facturación]].

### Punto 3 — alcance explícito del bloque `UPFRONT` (`scopeMonths`)

35. **`scopeMonthsIgualATodoElAñoGeneraElAñoCompletoDeUna`** — 10 cuotas de plantilla, `scopeMonths=10` → 10 `Invoice` de una sola vez ("1 cuota anual" real).
36. **`scopeMonthsMenorGeneraSoloEseTramo`** — `scopeMonths=5` → 5 `Invoice`, el resto del año queda para una `PaymentPlanSelection` posterior (`MONTHLY` u otro `UPFRONT`).
37. **`scopeMonthsMayorAlQueQuedaDelAñoSeRechaza`** — `scopeMonths=12` cuando solo quedan 10 meses de plantilla → 400 `InvalidPaymentPlanScopeException`, no se genera nada.
38. **`scopeMonthsCeroONegativoSeRechaza`** — validación básica de rango, 400.
39. **`unAñoUpfrontCompletoYElSiguienteMensualSinArrastre`** — año 1 con `scopeMonths=10` (pagado de una), año 2 con `PaymentPlanSelection(MONTHLY)` normal — ambos años se generan y validan de forma completamente independiente.
40. **`cambioDeMonthlyAUpfrontAMitadDeAñoTambiénFunciona`** (variante inversa de la ya cubierta semestral→mensual): primeros meses `MONTHLY` generados uno a uno, después el alumno decide adelantar el resto del año con una `PaymentPlanSelection(UPFRONT, scopeMonths=resto)` — se generan de una las que faltan, sin duplicar las ya generadas por `MONTHLY` (mismo unique constraint del punto 4).

> 🔷 **[MIGRADO → Fase 6.1]** — tests 41-43 ahora en [[Fase 6.1 - Núcleo de facturación]].

### Punto 4 — constraint de base de datos anti-duplicación

41. **`bloqueUpfrontYCorridaMonthlyPosteriorNoDuplican`** (ya el caso original) — bloque `UPFRONT` de 5 meses ya generado; forzar una corrida `MONTHLY` sobre uno de esos meses → `DataIntegrityViolationException` capturada, no-op, sin 500.
42. **`dosNodosCorriendoElMismoJobEnParaleloNoDuplican`** — dos invocaciones concurrentes de `InvoiceGenerationService.generarProximaCuota` para el mismo billable+mes (simulando dos instancias del scheduler corriendo a la vez) → una sola `Invoice` persiste, la otra transacción falla el constraint y se resuelve como no-op.
43. **`reintentoTrasUnCrashParcialNoDuplica`** — se simula que la primera corrida creó la `Invoice` pero "cayó" antes de publicar el evento; una segunda corrida para el mismo mes no crea una fila nueva.

> 🔷 **[MIGRADO → Fase 6.4]** — tests 44-49 ya en [[Fase 6.4 - Becas, descuentos y deuda global]].

### Punto 5 — reincorporación tras baja por falta de pago

44. **`saldarCompletoHabilitaLaReMatriculación`** — deuda vieja pagada por completo → `matricular` permitido.
45. **`saldarParcialSigueBloqueando`** — un pago que cubre solo parte de la deuda vieja → `matricular` sigue rechazando con `StudentInDebtException`.
46. **`condonarConRolAdministrativoSeRechaza`** — `POST /students/{id}/reenrollment/...` con `decision=CONDONAR` autenticado como `ADMINISTRATIVO` → 403 (la condonación exige `DIRECTOR`, ver decisión de autorización).
47. **`condonarConRolDirectorLiberaLaDeudaSinPago`** — mismo request con `DIRECTOR` → `Invoice` viejas pasan a `WAIVED` vía `InvoiceAdjustment(DISCOUNT, 100%)`, `matricular` permitido de inmediato.
48. **`múltiplesCiclosViejosConDeudaDebenResolverseTodos`** — alumno con dos ciclos `WITHDRAWN_FOR_NONPAYMENT` distintos del mismo `Program` (se dio de baja, lo reincorporaron, volvió a caer en mora y lo dieron de baja de nuevo) — la reincorporación exige resolver la deuda de **ambos** ciclos, no solo del más reciente.
49. **`bypassDirectoDelEndpointDeMatriculaciónSigueBloqueado`** — llamar directo a `ProgramEnrollmentService.matricular` (sin pasar por `EnrollmentReinstatementService`) con deuda vieja pendiente → 409, mismo resultado que yendo por la UI pensada para esto.

> 🔷 **[MIGRADO → Fase 6.11]** — tests 50-52 (51-52 agregados en la revisión de completitud) en [[Fase 6.11 - Productos, cobro manual y observabilidad]].

### Punto 6 — reporting de recurrencia y de altas/bajas múltiples

50. **`churnDeReinscripciónCuentaLosCiclosCorrectos`** — alumno con 3 ciclos `WITHDRAWN_FOR_NONPAYMENT` seguidos de reincorporación en el mismo año → `GET /reports/billing/reenrollment-churn?year=2026` devuelve `3` para ese alumno.
51. **`historialDePlanDePagoDevuelveLosTramosEnOrden`** — un `ProgramEnrollment` con `PaymentPlanSelection` semestre 1 `UPFRONT` y semestre 2 `MONTHLY` → `GET /reports/billing/payment-plan-history/{id}` devuelve los dos tramos en orden cronológico con sus fechas de vigencia.
52. **`reportesDeRecurrenciaYChurnRequierenRolDeStaff`** — ambos endpoints autenticados como `Alumno` (no staff) → 403.

> 🔷 **[MIGRADO → Fase 6.1]** — tests 53-57 ahora en [[Fase 6.1 - Núcleo de facturación]].

### Punto 7 — `MonetaryAdjustmentValue` como Value Object

53. **`fixedAmountNegativoSeRechazaEnLaConstrucción`** — construir `FixedAmount(-100)` → `IllegalArgumentException` (a nivel de dominio) / 400 (a nivel de API al deserializar un `CreateScholarshipRequest` con `fixedAmount` negativo).
54. **`percentageFueraDeRangoSeRechaza`** — `PercentageAmount(1.5)` (150%) → mismo tipo de rechazo. `PercentageAmount(-0.1)` también.
55. **`requestConAmbosValoresALaVezSeRechaza`** — `MonetaryAdjustmentValueRequest(fixedAmount=500, percentage=0.1)` → 400, mensaje de dominio claro (no un error de deserialización genérico).
56. **`requestSinNingúnValorSeRechaza`** — los dos campos en `null` → 400.
57. **`resolveContraDistintasBasesDaElResultadoEsperado`** — unit test puro (sin Spring, sin base de datos — es lógica de dominio sin dependencias externas, mismo criterio de `docs/context/testing.md` para clases que no tocan repository): `FixedAmount(500).resolve(cualquierBase) == 500`; `PercentageAmount(0.3).resolve(1000) == 300`.

> 🔷 **[MIGRADO → Fase 6.1]** — tests 58-59 ahora en [[Fase 6.1 - Núcleo de facturación]].

### Punto 8 — descripción obligatoria en los planes de precio/pago

58. **`crearPriceRevisionSinDescripciónSeRechaza`** — `description` vacío o ausente → 400 (`@NotBlank`).
59. **`crearPaymentPlanOptionSinDescripciónSeRechaza`** — ídem.

> 🔷 **[MIGRADO → Fase 6.8/6.9]** — tests 60-61 en [[Fase 6.8 - Facturación electrónica ARCA]], tests 62-65 en [[Fase 6.9 - Mercado Pago]].

### Punto 9 — integraciones externas (Outbox + reintento, no SAGA)

60. **`invoicePagaGeneraFiscalInvoiceEnEmissionPending`** — `Invoice` pasa a `PAID` → se crea `FiscalInvoice(status=EMISSION_PENDING)` automáticamente vía `InvoicePaidEvent`, sin llamar a nada externo (stub).
61. **`reintentarEmitirUnaFiscalInvoiceYaEmitidaEsNoOp`** — forzar una segunda invocación de `ArcaInvoiceEmitter.emitir` sobre una `FiscalInvoice` ya `EMITTED` → no crea una segunda fila, no lanza error.
62. **`pagoConMercadoPagoNaceEnEsperaYNoAfectaLaCuotaHastaElWebhook`** — iniciar un pago `MERCADO_PAGO` → `Payment PENDING_GATEWAY_CONFIRMATION`, cero `PaymentAllocation`, `Invoice` sigue `PENDING`. Webhook confirma → recién ahí se crean las allocations y, si corresponde, `Invoice` pasa a `PAID`.
63. **`webhookDeRechazoDeMercadoPagoDejaElPagoRechazado`** — el webhook informa un rechazo → `Payment` pasa a `REJECTED`, mismo comportamiento que un rechazo manual (no afecta el saldo).
64. **`webhookDuplicadoPorReintentoDeMercadoPagoEsNoOp`** — mismo `externalReference` recibido dos veces → segunda vez no-op (constraint `uk_payment_external_reference`).
65. **`jobDeReconciliaciónResuelveUnPagoQueNuncaRecibióWebhook`** — `Payment PENDING_GATEWAY_CONFIRMATION` de más de 30 minutos, sin webhook recibido → el job de reconciliación consulta (mock de la API de Mercado Pago en el test) y transiciona el `Payment` a `CONFIRMED` o `REJECTED` según la respuesta simulada, sin dejarlo colgado.

> 🔷 **[MIGRADO → Fases 6.3/6.1/6.4]** — test 66 en [[Fase 6.3 - Mora, suspensión y baja automática]], tests 67 y 69 en [[Fase 6.1 - Núcleo de facturación]], test 68 en [[Fase 6.4 - Becas, descuentos y deuda global]]. Test 70 ya migrado en Fase 6.2/6.3.

### Punto 10 — casos borde del brainstorming

66. **`crashDelSweepAMitadDeUnaFilaNoDejaEstadoInconsistente`** — se simula una falla entre `invoice.status=OVERDUE` y el guardado del `InvoiceAdjustment(SURCHARGE)` (mockeando una excepción a mitad del método transaccional de esa fila) → la transacción de ESA fila hace rollback completo (vuelve a `PENDING` sin recargo), el resto del sweep de otras filas no se ve afectado, y una corrida posterior la vuelve a tomar correctamente.
67. **`dosSeleccionesDePlanSimultáneasPorCarreraDeEscrituraFallaLaSegunda`** — dos requests concurrentes creando una `PaymentPlanSelection` nueva para el mismo billable (sin `effective_to` todavía) → el índice único parcial `uk_payment_plan_selection_open` rechaza la segunda con 409, no quedan dos selecciones "abiertas" a la vez.
68. **`becaDelCicloViejoNoSeArrastraAutomáticamenteAlReincorporar`** — alumno con `Scholarship` activa en su enrollment `WITHDRAWN_FOR_NONPAYMENT`; al reincorporarlo (nuevo `ProgramEnrollment`), las cuotas nuevas **no** traen esa beca aplicada — hay que otorgarla de nuevo explícitamente si corresponde.
69. **`eliminarUnCourseOProgramConInvoicesActivasSeRechaza`** — intentar borrar un `Course`/`Program` con algún `CourseEnrollment`/`ProgramEnrollment` que tenga `Invoice` en estado distinto de `PAID`/`CANCELLED`/`WAIVED` → falla por integridad referencial (o una excepción de dominio explícita si se prefiere un mensaje más claro que el error crudo de FK).
70. **`políticaDeCobranzaConVigenciaFuturaNoAfectaElPresente`** — cargar una `CollectionsPolicy` con `effectiveFrom` = dentro de un mes → el sweep de hoy sigue usando la política actual sin cambios.

> 🔷 **[MIGRADO]** — tests 71-75 → Fase 6.6, 76-78 → Fase 6.7, 79 → Fase 6.3 (parcial), 80-82 → Fase 6.4, 83 → Fase 6.2, 84-87 → Fase 6.8/6.9/6.11 (ver detalle en cada punto de abajo).

### Puntos 11-16 — hallazgos de la auditoría técnica externa (2026-09-03)

**11. Baja voluntaria de un `UPFRONT` ya pagado → `CreditNote`, sin tocar las `Invoice` `PAID`**

71. **`bajaEnMesTresDeUnBloqueDeDiezPagadoGeneraCréditoPorLosSieteRestantes`** — `PaymentPlanSelection(UPFRONT, scopeMonths=10)` pagada de una; baja voluntaria en el mes 3 → las `Invoice` de los meses 1-3 quedan `PAID` sin tocar; las de los meses 4-10 (`PAID`, todavía no consumidas) **siguen `PAID`**, no pasan a `CANCELLED`; se crea un `CreditNote` por la suma de esos 7 meses, con `sourceInvoices` apuntando a esas 7 filas.
72. **`bajaSinInvoicesPagadasFuturasNoGeneraCréditoDeMás`** — alumno `MONTHLY` (nunca pagó adelantado) que se da de baja → no se crea ningún `CreditNote` (nada que devolver), las `Invoice` `PENDING` futuras se cancelan como siempre.
73. **`bajaPorFaltaDePagoNuncaGeneraCrédito`** — un `WITHDRAWN_FOR_NONPAYMENT` (baja automática por mora) no dispara `EnrollmentWithdrawalCreditService` en absoluto — no hay nada pagado de más que devolver.
74. **`elCréditoSeConsumeComoUnPagoConMétodoCreditBalance`** — alumno con `CreditNote` de $50.000 disponible se inscribe a un curso nuevo; registra un pago con `method=CREDIT_BALANCE` por $30.000 contra una `Invoice` nueva → la `Invoice` pasa a `PAID`, el `CreditNote.getRemainingAmount()` baja a $20.000 (`status=PARTIALLY_CONSUMED`), se crea un `CreditApplication` trazando el consumo.
75. **`pagarConCreditBalanceMásDelSaldoDisponibleSeRechaza`** — intentar aplicar más crédito del que el `CreditNote` tiene disponible → 400 `InsufficientCreditBalanceException`, no se crea nada.

**12. Facturación de conceptos ad-hoc (examen, recursada, título, trámite administrativo)**

76. **`administrativoCobraDerechoDeExamenSinAfectarLaPlantillaAnual`** — `POST /program-enrollments/{id}/invoices/ad-hoc` con `feeType=EXAM_RIGHT` → se crea 1 `Invoice` puntual; verificar que no interfiere con el conteo de `TUITION`/`ENROLLMENT_FEE` de la plantilla anual (siguen generándose igual, sin saltarse ni duplicar nada).
77. **`dosDerechosDeExamenEnElMismoMesNoChocanConElUniqueConstraint`** — dos `Invoice(EXAM_RIGHT)` distintas para el mismo alumno en el mismo mes (dos materias distintas) → ambas se crean sin problema, el índice único parcial (decisión 29) no las alcanza por no ser un `FeeType` recurrente.
78. **`altaAdHocSoloDisponibleParaAdministrativo`** — intentar `POST .../invoices/ad-hoc` como `Alumno` o `Preceptor` → 403.

**13. Precedencia de ajustes: recargo sobre lo neto, no sobre el precio de lista**

79. **`recargoDeMoraSeCalculaSobreElMontoConBecaYaAplicadaNoSobreElPrecioDeLista`** — `Invoice` con `Scholarship(90%)` ya aplicada (`baseAmount=$10.000`, `getAmountDue()=$1.000` antes de vencer); al entrar en mora con `surchargePercentage=10%`, el recargo debe ser $100 (10% de $1.000), **no** $1.000 (10% de $10.000).
80. **`becaOtorgadaDespuésDeQueLaCuotaYaExistíaDejaLaCuotaEnWaivedSiLlegaACero`** — `Invoice PENDING` de $5.000 ya generada; se le otorga una `Scholarship`/ajuste manual del 100% después → transiciona sola a `WAIVED` sin esperar a ningún otro proceso.
81. **`unaCuotaWaivedNuncaRecibeRecargoAunqueVenza`** — `Invoice WAIVED` con `dueDate` ya pasada → el sweep de mora no la toca (filtra por `status=PENDING`), confirmando que la transición automática del test 80 la deja protegida.
82. **`becaDeMontoFijoNoSeAjustaSolaPorUnAumentoDePrecio`** — `Scholarship(FixedAmount($5.000))`; sube el precio del curso vía un `PriceRevision` nuevo → las cuotas nuevas siguen descontando exactamente $5.000, no un % actualizado — comportamiento esperado, no un bug (decisión 32), se testea para que quede documentado y nadie lo "arregle" sin querer.

**14. Concurrencia con lock pesimista**

83. **`dosPagosParcialesConcurrentesNoSobrepasanElSaldo`** — `Invoice` con saldo $1.000; dos transacciones concurrentes intentan aplicar $600 cada una (ninguna supera el saldo individualmente) → con `findByIdForUpdate`, la segunda transacción espera a que la primera libere el lock, relee el saldo actualizado ($400 restante) y rechaza con `PaymentExceedsInvoiceBalanceException` en vez de dejar el saldo en -$200.

**15. Webhooks fuera de orden**

84. **`rechazoQueLlegaDespuésDeUnaAprobaciónSeIgnora`** — webhook `APPROVED` con `gatewayTimestamp=10:00` procesado primero; después llega un webhook `REJECTED` con `gatewayTimestamp=09:55` (más viejo, típico de reordenamiento de red) → se registra en `incoming_webhook_log` con `status=IGNORED_OUT_OF_ORDER`, el `Payment` sigue `CONFIRMED`.
85. **`aprobaciónQueLlegaDespuésDeUnRechazoSíSeAplicaSiEsMásNueva`** — webhook `REJECTED` (`09:00`) procesado primero, después llega `APPROVED` (`09:05`, más nuevo) → esta vez sí se aplica, el `Payment` pasa a `CONFIRMED`.

**16. ARCA: reintento con backoff y errores no reintentables**

86. **`fallaDeRedEnArcaIncrementaRetryCountYProgramaElPróximoIntento`** — `ArcaClientAdapter` mockeado para lanzar `ArcaNetworkException` → `FiscalInvoice` sigue `EMISSION_PENDING`, `retryCount` sube en 1, `nextRetryAt` queda seteado a futuro (no se reintenta inmediatamente en la misma corrida).
87. **`errorDeValidaciónFiscalNoSeReintentaSolo`** — `ArcaClientAdapter` mockeado para lanzar `ArcaFiscalValidationException` (ej. CUIT inválido) → `FiscalInvoice.status=VALIDATION_FAILED`, `ArcaSyncJob` no la vuelve a tomar en corridas siguientes (queda esperando corrección manual).

### Puntos 17-20 — segunda auditoría técnica externa (2026-09-03, ronda 2)

**17. Recargo sobre saldo neto real (post pago parcial) y matrícula que gatilla suspensión**

88. **`pagoParcialElMismoDíaDelVencimientoDejaElRecargoSobreElSaldoRestante`** — `Invoice` de $10.000, se paga $4.000 el mismo día del vencimiento (antes de la mora), y al día siguiente entra en `OVERDUE` con `surchargePercentage=10%` → el recargo debe ser $600 (10% de los $6.000 restantes), nunca $1.000 (10% de los $10.000 originales).
89. **`matrículaVencidaEmpujaAlEnrollmentASuspendidoYDetieneLaGeneraciónDeCuotas`** — `ProgramEnrollment` recién matriculado, `ENROLLMENT_FEE` generada junto con la primera `TUITION`; la matrícula nunca se paga y pasa `suspensionAfterDays` desde su vencimiento → `billingStanding=SUSPENDED` (por ser, en este escenario, la impaga más vieja) y, desde ahí, `InvoiceGenerationService` deja de generar `TUITION` de los meses siguientes — confirma que no hace falta una regla especial de "matrícula gatea cuotas", la regla general de suspensión ya lo resuelve (decisión 41).

**18. Becas retroactivas**

90. **`becaRetroactivaSobreCuotasPendientesLasAjustaDeInmediato`** — `Scholarship(50%, validFrom=marzo)` otorgada en mayo; las `Invoice` de marzo y abril siguen `PENDING`/`OVERDUE` en ese momento → reciben el `InvoiceAdjustment(SCHOLARSHIP)` al instante de otorgarse, sin esperar a ningún proceso automático.
91. **`becaRetroactivaSobreCuotasYaPagadasGeneraCréditoPorLaDiferencia`** — mismo escenario, pero marzo ya está `PAID` sin beca → se crea un `CreditNote` por el 50% de esa cuota (la diferencia cobrada de más), la `Invoice` de marzo sigue `PAID` sin tocarse.

**19. Procesamiento por chunks y auditoría de corridas**

92. **`sweepProcesaEnPáginasYUnaFilaFallidaNoAbortaElResto`** — lote de 250 `Invoice` vencidas con una intencionalmente corrupta (ej. referencia rota) para que falle su procesamiento individual → las otras 249 se procesan igual, la corrida termina con `BatchExecutionLog.status=PARTIAL_FAILURE`, `recordsProcessed=249`, `recordsFailed=1`, con el detalle de la fila fallida en `errorDetails`.
93. **`corridaExitosaQuedaRegistradaEnBatchExecutionLogConsultablePorReporting`** — corrida sin errores → `BatchExecutionLog.status=SUCCESS`; `GET /reports/billing/batch-executions?jobName=InvoiceOverdueSweepService` devuelve esa corrida como la más reciente.

**20. Decisiones rechazadas de la auditoría — se testea que el comportamiento previo se mantiene**

94. **`losAjustesSiguenSiendoOrdenIndependientesNoSecuenciales`** — una `Scholarship(20%)` y un `InvoiceAdjustment(DISCOUNT, 10%)` sobre la misma cuota de $50.000 → el neto es siempre $35.000 (50.000 − 10.000 − 5.000) sin importar en qué orden se cargaron los dos ajustes — confirma que se mantuvo el modelo aditivo (decisión 48) y no se adoptó el secuencial de la segunda auditoría.
95. **`dosDerechosDeExamenEnElMismoMesSiguenSinChocarTrasElCambioDeDdl`** — repite el test 77 explícitamente después de este round de cambios, para confirmar que el índice parcial (decisión 29/49) se mantuvo intacto y no se reemplazó por la versión sin `WHERE` que proponía esta segunda auditoría.

### Tests 96-107 — tercera auditoría externa ("Gap Analysis", ronda 3)

| # | Test | Verifica |
|---|---|---|
| 96 | `keysetPaginationProcesaLas400CuotasSinSaltearNinguna` | El caso exacto del hallazgo T01: 400 `Invoice PENDING` vencidas, tamaño de página 200 → las 400 terminan `OVERDUE`, `BatchExecutionLog.candidatesFound == recordsProcessed == 400`. Con la versión vieja (`OFFSET`) este test fallaba con solo 200 procesadas. |
| 97 | `dosCorridasConcurrentesDelMismoSweepNoDuplicanElRecargo` | Dos invocaciones paralelas de `InvoiceOverdueSweepService.correr()` sobre el mismo universo de cuotas → cada `Invoice` recibe como máximo un `InvoiceAdjustment(SURCHARGE)`, nunca dos (protegido por el cambio de `status` dentro de la misma transacción por fila). |
| 98 | `webhookConMismoExternalReferenceYDistintoProviderEventIdNoSeConsideraDuplicado` | Dos eventos reales distintos (`created` y `approved`) del mismo `Payment`, cada uno con su propio `providerEventId` → ambos se procesan, ninguno se descarta como duplicado (a diferencia de antes, que solo distinguía por `externalReference`). |
| 99 | `webhookConMismoProviderEventIdRepetidoEsNoOp` | El mismo `providerEventId` recibido dos veces (reintento exacto del gateway) → la segunda vez es no-op por el unique `(provider, provider_event_id)`. |
| 100 | `snapshotDiarioSeCalculaUnaVezPorFechaYNoSePisaSiYaExiste` | Corriendo `BillingDailySnapshotJob` dos veces el mismo día → no se duplica ni se sobreescribe la fila de una fecha ya cerrada. |
| 101 | `examenAdHocConMateriaYMesaDeExamenQuedaTrazableEnLaVista360` | `Invoice(EXAM_RIGHT)` cargada con `subjectId`/`examBoardRegistrationId` → `GET /students/{id}/billing-overview` devuelve esos dos datos junto con la cuota. |
| 102 | `bajaUpfrontElMesDeLaBajaCuentaComoConsumidoSinProrratear` | Alumno paga 10 meses de una, se da de baja el día 3 de junio → el `CreditNote` generado cubre julio-diciembre (6 meses), **no** incluye junio ni siquiera prorrateado — confirma la fórmula por `YearMonth`, no por día (decisión 54). |
| 103 | `cambiarDeMonthlyAUpfrontConDeudaOverdueVigenteNoBloqueaLaElección` | `ProgramEnrollment` con una `Invoice OVERDUE` sin pagar; el alumno igual puede elegir un `PaymentPlanSelection(UPFRONT)` nuevo para los meses futuros → 201, sin exigir saldar la deuda vieja primero (decisión 55). La respuesta incluye `billingStanding` para que la UI muestre la advertencia. |
| 104 | `becaRetroactivaSobreOverdueConRecargoNoRecalculaElRecargoViejo` | `Invoice OVERDUE` con `SURCHARGE` ya aplicado; se le otorga una beca retroactiva → el `InvoiceAdjustment(SURCHARGE)` original queda intacto con su `resolvedBase` sin cambios, la beca se suma como un ajuste más (decisión 56). |
| 105 | `dosAdministrativosOtorganDescuentoALaMismaCuotaEnParaleloNoDuplicaElAjuste` | Dos requests concurrentes de `POST /invoices/{id}/adjustments` sobre la misma `Invoice` → con el lock pesimista, una espera a la otra y ambos ajustes terminan aplicados correctamente en secuencia (ninguno se pierde, ninguno se aplica dos veces por una lectura stale). |
| 106 | `dosConsumosConcurrentesDeLaMismaCreditNoteNoDejanSaldoNegativo` | `CreditNote` con $10.000 disponibles; dos pagos `CREDIT_BALANCE` de $6.000 cada uno en paralelo → con el lock, uno se aplica y el otro falla por saldo insuficiente en vez de dejar el crédito en -$2.000. |
| 107 | `percentageAmountResuelveSiempreConEscalaDosYRedondeoHalfUp` | `PercentageAmount(0.335).resolve(new BigDecimal("100.005"))` (un caso con más de 2 decimales posibles) → el resultado siempre viene con `scale=2` y redondeo `HALF_UP`, nunca con más decimales ni un redondeo distinto según el llamador. |

### Tests 108-117 — `Promotion` (decisiones 59-61, pedido explícito del dueño del producto)

| # | Test | Verifica |
|---|---|---|
| 108 | `alumnoQueEligeSuPrimerPlanDentroDeLaVentanaDeLaPromociónCalificaAutomáticamente` | `Promotion(eligibilityValidFrom=1-mar, eligibilityValidTo=7-mar)` con un beneficio `TUITION 10%, scopeCount=3` y otro `ENROLLMENT_FEE 50%, scopeCount=null`; alumno con `enrollmentDate=3-mar` elige su **primera** `PaymentPlanSelection` → se crea un `PromotionRedemption` atado a esa selección, sin que nadie lo otorgue a mano. |
| 109 | `alumnoQueSeMatriculaFueraDeLaVentanaNoCalifica` | Mismo escenario, `enrollmentDate=10-mar` (después de `eligibilityValidTo`) → al elegir el plan, no se crea ningún `PromotionRedemption`. |
| 110 | `lasPrimerasTresCuotasDelPlanQueCalificóLlevanElDescuentoYLaCuartaNo` | Con el `PromotionRedemption` del test 108, plan `MONTHLY`: las `Invoice TUITION` de los meses 1, 2 y 3 nacen con `InvoiceAdjustment(PROMOTION, 10%)`; la del mes 4 nace **sin** ese ajuste (se agotó `invoiceScopeCount=3`) — el conteo se calcula sobre los ajustes ya existentes de esa selección, no un contador aparte. |
| 111 | `laMatrículaLlevaElDescuentoSinLímiteDeCantidad` | La `Invoice ENROLLMENT_FEE` correspondiente nace con `InvoiceAdjustment(PROMOTION, 50%)` — `invoiceScopeCount=null` no limita cuántas matrículas se benefician dentro de la misma selección. |
| 112 | `elMontoTotalDeCadaCuotaSumaElDescuentoDeLaPromociónComoCualquierOtroAjuste` | `getAmountDue()` de la primera cuota `TUITION` con el 10% de promoción da exactamente `baseAmount × 0.90` — mismo mecanismo que becas/descuentos, sin regla de cálculo nueva. |
| 113 | `cerrarUnaPromociónAntesDeSuVencimientoImpideNuevasCalificacionesSinAfectarLasYaOtorgadas` | `Promotion` cerrada (`DIRECTOR`, `POST /promotions/{id}/close`) el 5-mar; un alumno que elige su primer plan el 6-mar no califica; el `PromotionRedemption` del test 108 (calificado el 3-mar) sigue intacto, sus cuotas siguen recibiendo el beneficio. |
| 114 | `dosPromocionesVigentesParaElMismoCursoNoSeCombinan` | Dos `Promotion` `ACTIVE` que matchean el mismo `Course` y la misma fecha de elegibilidad → solo se crea un `PromotionRedemption` (la primera que encuentra la query), nunca dos. |
| **115** | **`cambiarDePlanCortaElBeneficioDeLaPromociónDeInmediato`** | **Decisión 60, el caso central del cambio de diseño.** Alumno calificó con su primera selección `MONTHLY` (10% en las primeras 3 cuotas), consumió el beneficio en las cuotas 1 y 2; en el mes 3 cambia a `UPFRONT` para adelantar el resto del año → la nueva `PaymentPlanSelection` **no tiene** `PromotionRedemption` (la promoción quedó atada a la selección vieja, ya cerrada) → las cuotas generadas bajo el plan nuevo **no llevan** `InvoiceAdjustment(PROMOTION)`, aunque al beneficio original le quedaba 1 cuota sin usar. |
| **116** | **`volverAlPlanOriginalNoRecuperaElBeneficioPerdido`** | Sobre el mismo alumno del test 115: si más adelante vuelve a elegir `MONTHLY` otra vez, esa es una **tercera** `PaymentPlanSelection` (no la primera) → tampoco calla para ningún `PromotionRedemption` nuevo, aunque la promoción siga `ACTIVE` y la fecha de esa tercera selección caiga dentro de la ventana — la elegibilidad se evaluó una sola vez, contra la fecha de matriculación original, en la primera selección. |
| 117 | `elDesgloseDePrecioMuestraElNombreDeLaPromociónYElPlanQueLaHabilitó` | `GET /invoices/{id}/price-breakdown` de una cuota con `InvoiceAdjustment(PROMOTION)` → la línea correspondiente muestra `Promotion.description` y una referencia legible a la `PaymentPlanSelection` que la habilitó (decisión 61) — un Administrativo puede entender, sin leer código, por qué esta cuota tiene el descuento y una cuota de un plan cambiado no. |

### Tests 118-123 — deuda global, desglose de pago agrupado, beneficio perdido (decisiones 62-64)

| # | Test | Verifica |
|---|---|---|
| 118 | `alumnoConDeudaOverdueEnUnaCarreraNoPuedeMatricularseEnUnCursoDistinto` | Alumno con una `Invoice OVERDUE` en su `ProgramEnrollment` de Enfermería intenta matricularse en un `Course` corto de otra área, sin ninguna relación con la deuda → 409 `StudentInDebtException` — confirma que el bloqueo es global, no solo "misma carrera/curso" como la versión anterior de esta regla. |
| 119 | `alumnoConCuotaPendienteDentroDeLaGraciaPuedeMatricularseEnOtraCosa` | Alumno con una `Invoice PENDING` (vencida pero todavía dentro de `gracePeriodDays`, aún no `OVERDUE`) → matriculación en algo nuevo se permite — el umbral es `OVERDUE`, no cualquier cuota sin pagar todavía. |
| 120 | `saldarLaDeudaEnCualquierEnrollmentDesbloqueaAltasEnCualquierOtro` | Mismo alumno del test 118 salda la deuda de Enfermería (no necesita ser en el enrollment que se está por crear) → la matriculación en el `Course` nuevo pasa a estar permitida. |
| 121 | `pagoSemestralConTresCuotasConDescuentoYTresSinSeVeDiscriminadoEnElDesglose` | Un `Payment` único cubre 6 `Invoice TUITION` vía `PaymentAllocation` (matrícula + 5 meses de una, o un bloque similar), 3 de ellas con `InvoiceAdjustment(PROMOTION, 10%)` y 3 sin ningún ajuste → `GET /payments/{id}/breakdown` devuelve las 6 filas, cada una con su propio `netAmount` — 3 muestran la línea de descuento, 3 no, en vez de un solo total agregado sin explicación. |
| 122 | `beneficioPerdidoPorCambioDePlanApareceEnLaVista360YEnElReporte` | Alumno del test 115 (cambió de `MONTHLY` a `UPFRONT` con 1 cuota de promoción sin usar) → `GET /students/{id}/billing-overview` incluye una entrada en `lostPromotionBenefits` con `restantes=1` y la fecha en que se cortó (`paymentPlanSelection.effectiveTo`); el mismo caso aparece listado en `GET /reports/billing/promotions/lost-benefits`. |
| 123 | `unaSelecciónDePlanTodavíaAbiertaNuncaApareceComoBeneficioPerdido` | Alumno que sigue en su plan original, todavía dentro del cupo de la promoción (`effectiveTo == null`) → `calcularBeneficioPerdido` devuelve `null`, no aparece en ningún listado — "perdido" solo aplica a selecciones ya cerradas. |

### Tests 124-128 — timestamps y auditoría de acciones excepcionales (decisión 67)

| # | Test | Verifica |
|---|---|---|
| 124 | `cerrarUnaPromociónRegistraQuiénYCuándoLaLoseró` | `DIRECTOR` cierra una `Promotion` `ACTIVE` → `closedBy` = la `Person` del JWT, `closedAt` = ahora, `status = CLOSED`; `GET /promotions/{id}` devuelve `closedByName`/`closedAt` no nulos. Intentar cerrarla de nuevo → 409 `PromotionAlreadyClosedException`. |
| 125 | `elStatusDeUnaInvoiceCambiaYUpdatedAtLoRefleja` | `Invoice PENDING` → sweep la pasa a `OVERDUE` → `updatedAt` cambia y es posterior a `createdAt`; se paga y pasa a `PAID` → `updatedAt` vuelve a cambiar. `createdAt` nunca se toca en ninguno de los dos pasos. |
| 126 | `unaBecaOtorgadaConValidFromRetroactivoRegistraLaFechaRealDeOtorgamientoPorSeparado` | `Scholarship` con `validFrom` de dos meses atrás, otorgada hoy → `grantedAt` = hoy, `validFrom` sigue siendo la fecha retroactiva — los dos datos conviven sin pisarse. |
| 127 | `unPagoDeMercadoPagoConCuotasDeTarjetaGuardaElDatoInformativoSinAfectarLaFacturación` | `Payment(method=MERCADO_PAGO, cardInstallments=6)` que salda una `Invoice` de contado → la `Invoice` queda `PAID` por el monto total exacto (no dividido en 6), `cardInstallments=6` queda guardado solo para consulta. |
| 128 | `desglosarUnaInvoiceMuestraQuiénAplicóCadaAjusteOQueFueElSistema` | `GET /invoices/{id}/price-breakdown` de una cuota con una `SCHOLARSHIP` (otorgada por una `Person`) y un `SURCHARGE` (del sweep automático) → la primera línea trae `appliedByName` con el nombre real, la segunda lo trae `null` — se distingue una acción humana de una automática sin ambigüedad. |

### Tests 129-131 — decisiones 68-69 (research Mercado Libre)

| # | Test | Verifica |
|---|---|---|
| 129 | `creditNoteDeBajaAnticipadaNaceConReasonTypeCorrectoSinIntervenciónManual` | `EnrollmentWithdrawalCreditService.generarCréditoPorBajaAnticipada` → el `CreditNote` resultante tiene `reasonType=EARLY_WITHDRAWAL_UPFRONT_UNUSED`, sin que nadie lo haya cargado a mano. Análogo para `ScholarshipService.otorgarBeca` retroactiva → `reasonType=RETROACTIVE_SCHOLARSHIP`. |
| 130 | `administrativoCargaUnaCorrecciónManualConReasonTypeAdministrativeCorrection` | `POST /students/{id}/credit-notes` con `reasonType=ADMINISTRATIVE_CORRECTION` (ej. cobro duplicado) → se crea el `CreditNote` correctamente; intentarlo con `reasonType=EARLY_WITHDRAWAL_UPFRONT_UNUSED` desde este endpoint manual → rechazado (esos dos solo nacen automáticos, no a mano). |
| 131 | `métricasDeIntentoYÉxitoQuedanParejasEnUnaCorridaSinFallos` | Corrida del sweep con 5 enrollments que pasan a `SUSPENDED` sin errores → `billing_suspension_attempt_total` y `billing_suspension_success_total` suben ambos en 5, nunca queda un intento sin su éxito correspondiente cuando no hubo fallos. |

## Consistencia y manejo de fallos

[[#Índice|↑ Volver al índice]]

Pregunta explícita del dueño del producto: *"si es necesario aplicar un SAGA para compensar datos si algún servicio falla en el medio, lo tenemos que tener"*. Respuesta concreta, no genérica:

**No hace falta un SAGA para el flujo central de cobranza.** Un SAGA resuelve el problema de coordinar una transacción que abarca varios servicios/datastores independientes, donde un paso ya confirmado en un sistema necesita **deshacerse** (compensación) si un paso posterior falla. Acá, `Payment` + `PaymentAllocation` + `Invoice.status` viven en la misma base Postgres y se escriben dentro de una única transacción `@Transactional` — si algo falla a mitad de camino, la base hace rollback sola, sin necesitar ninguna compensación manual. Meter un SAGA ahí sería complejidad sin un problema real que resuelva (mismo criterio del `CLAUDE.md` del proyecto: no aplicar un patrón que no resuelve nada puntual).

**Donde sí hay un problema real de consistencia eventual es en las dos integraciones externas** (ARCA, Mercado Pago) — ahí un paso local ya se confirmó (el pago quedó `CONFIRMED` en nuestra base) y el paso externo puede fallar, tardar, o nunca completarse, sin que haya nada que "deshacer" del lado local (el pago fue real, se cobró de verdad). Para esto el patrón correcto no es un SAGA con compensación, es **Outbox + reintento** — que además es el mismo patrón ya elegido en este proyecto para otro problema estructuralmente idéntico (notificaciones, ver `[[Decisiones de infraestructura]]`), no uno nuevo que se inventa acá:

- **ARCA**: `FiscalInvoice` nace en `EMISSION_PENDING` (decisión 14) — es la fila de "outbox" que un proceso puede reintentar hasta que se confirme `EMITTED`, sin bloquear ni poner en riesgo el pago ya registrado.
- **Mercado Pago**: el `Payment PENDING_GATEWAY_CONFIRMATION` cumple el mismo rol — un job de reconciliación (ver "Servicios de dominio") lo resuelve contra la API real de Mercado Pago si el webhook nunca llega, en vez de dejarlo colgado.

En ambos casos, la operación externa es **idempotente por diseño** (reintentar emitir una `FiscalInvoice` ya `EMITTED`, o reconciliar un `Payment` ya `CONFIRMED`, es un no-op seguro) — la propiedad que hace que "reintentar" alcance y no haga falta "compensar".

## Brainstorming — casos borde, colisiones de estado e inconsistencias

[[#Índice|↑ Volver al índice]]

Pedido explícito de pensar más allá de los casos ya nombrados. Los que ya tienen test numerado arriba no se repiten acá; estos son los que surgieron del análisis y no estaban cubiertos todavía:

- **Reintento del sweep tras un crash a mitad de corrida**: si `InvoiceOverdueSweepService` cae después de setear `status=OVERDUE` pero antes de guardar el `InvoiceAdjustment(SURCHARGE)` (dos escrituras separadas en el pseudocódigo actual), un reintento naive que solo busca `PENDING` no volvería a encontrar esa fila para aplicarle el recargo. **Corrección de diseño**: las dos escrituras (`status` + `adjustment`) deben ir en la misma transacción por fila (`@Transactional` a nivel de cada `Invoice` procesada, no una sola transacción gigante para todo el sweep) — así un crash a mitad de una fila hace rollback de esa fila completa, y el reintento la vuelve a encontrar en `PENDING` tal cual estaba.
- **Reloj/huso horario en "10 días corridos inclusive"**: definir explícitamente que la comparación es por fecha calendario (`LocalDate`), no por instante (`LocalDateTime`/UTC) — evita que una cuota que vence a las 23:59 quede en un límite ambiguo según en qué huso corra el job. Ya implícito en el modelo (`dueDate: LocalDate`), se deja explícito acá para que no se reintroduzca con `LocalDateTime` por error.
- **Dos `PaymentPlanSelection` solapadas por una carrera de escritura** (el Administrativo y el Alumno cambian el plan casi al mismo tiempo): se previene con un `UNIQUE` parcial `(billable, effectiveTo IS NULL)` — solo puede haber una selección "abierta" (`effectiveTo = null`) por billable a la vez, mismo patrón de índice único parcial ya usado en el proyecto para "un solo activo a la vez" (`GraduationRequest`).
- **`CollectionsPolicy` o `PriceRevision` cargadas con `effectiveFrom` en el futuro**: no rompe nada (`resolverVigente` simplemente no las toma todavía), pero vale la pena un test de que "cargar una política que empieza el mes que viene no afecta nada de lo que pasa hoy" — se agrega como test de regresión menor, no numerado arriba por ser de bajo riesgo.
- **Reembolsos**: un `Payment CONFIRMED` que la institución necesita revertir de verdad (cobro duplicado, error de carga) **no está modelado** — hoy el único camino es un `InvoiceAdjustment(DISCOUNT)` manual para compensar el efecto, pero eso no "deshace" el `Payment` original ni lo marca como reembolsado. Se deja **explícitamente como pregunta abierta** (ver spec funcional) en vez de improvisar un `PaymentStatus.REFUNDED` sin que el dueño del producto haya definido el flujo (¿quién autoriza un reembolso? ¿se reembolsa dinero real o solo se ajusta el saldo?).
- **Beca o `PaymentPlanSelection` de un enrollment que se reincorpora** (punto 8 de arriba): al reincorporar, ¿la beca vieja del ciclo anterior sigue vigente para el ciclo nuevo, o hay que otorgarla de nuevo? Se decide que **no sigue vigente automáticamente** — una `Scholarship` está atada a un enrollment puntual (una de las tres FKs exclusivas), y un enrollment `WITHDRAWN` no es el mismo enrollment que el nuevo que nace en la reincorporación; si corresponde mantener el beneficio, se otorga una `Scholarship` nueva explícita sobre el enrollment nuevo — evita que un beneficio quede "pegado" a un alumno para siempre sin que nadie lo vuelva a decidir.
- **Curso o carrera archivado/eliminado con `Invoice` activas**: no se permite eliminar un `Course`/`Program` que tenga algún `CourseEnrollment`/`ProgramEnrollment` con `Invoice` en estado distinto de `PAID`/`CANCELLED`/`WAIVED` — misma idea de integridad referencial que ya aplica el resto del sistema (`ON DELETE` restrictivo por default en las FKs de Postgres si no se especifica cascada).
- **Ajuste de `CollectionsPolicy` mientras el sweep está corriendo**: el sweep resuelve la política vigente **una sola vez al principio de la corrida**, no por cada fila — así todas las cuotas de una misma corrida se procesan con el mismo criterio, sin importar cuánto tarde el job.

## Reporting

[[#Índice|↑ Volver al índice]]

> 🔷 **[MIGRADO → Fase 6.11]** — ver [[Fase 6.11 - Productos, cobro manual y observabilidad]].

Todos de solo lectura, `ADMINISTRATIVO|DIRECTOR` salvo que se indique lo contrario.

- **Vista 360° por alumno** (`GET /students/{id}/billing-overview`): junta en una sola respuesta todas las `Invoice` (con sus `InvoiceAdjustment` y `PaymentAllocation` expandidas, incluidas las ad-hoc), todos los `Payment` (incluidos los `REJECTED`), toda `FiscalInvoice` emitida, toda `Scholarship` vigente o vencida, todo `CreditNote` (disponible o consumido), toda `Promotion` de la que califica con sus `PromotionRedemption`, la sección `lostPromotionBenefits` (decisión 64) y el `billingStanding` actual de cada uno de sus enrollments — un solo endpoint, sin que el Administrativo tenga que ir pantalla por pantalla. Es la misma data que ya modela el mockup [[Administrativo · Facturación]], ampliada.
- **Búsqueda de alumnos por condición de pago y mes** (`GET /reports/billing/students?standing=OVERDUE&period=2026-08`): filtra por `billingStanding` (`UP_TO_DATE`/`OVERDUE`/`SUSPENDED`/`WITHDRAWN_FOR_NONPAYMENT`) y por mes de referencia — para "morosos de agosto", filtra enrollments cuya `Invoice` de `period=2026-08` está `OVERDUE` a la fecha de corte pedida (no el estado actual, el estado *en ese mes*, para poder mirar historia).
- **Alumnos con becas / con descuentos** (`GET /reports/billing/scholarships?status=active`, `GET /reports/billing/discounts?from=...&to=...`): lista de `Scholarship` vigentes con su alumno y %/monto; lista de `InvoiceAdjustment(type=DISCOUNT)` aplicados en un rango de fechas.
- **Flujo de fondos** (`GET /reports/billing/cash-flow?from=2026-06&to=2026-12`):
  - *Cobrado real*: suma de `Payment.amount` con `status=CONFIRMED` agrupado por mes de `paidAt`.
  - *Proyectado*: suma de `getSaldoPendiente()` de `Invoice PENDING`/`OVERDUE` agrupado por `dueDate`, para los meses futuros del rango.
  - *Fallido*: suma de `Payment.amount` con `status=REJECTED` agrupado por mes — expuesto aparte, nunca mezclado con lo cobrado real (`GET /reports/billing/failed-payments`).
- **Reportes financieros/analíticos** (`GET /reports/billing/analytics?from=...&to=...`): liquidez (cobrado real del período / proyectado del período), tasa de morosidad histórica (`Invoice OVERDUE` / total `Invoice` vencidas en el período), tasa de recupero post-suspensión (de los enrollments que llegaron a `SUSPENDED`, qué % volvió a `UP_TO_DATE` antes de `WITHDRAWN_FOR_NONPAYMENT` vs. qué % terminó dado de baja).
- **Recurrencia de pagos por enrollment** (`GET /reports/billing/payment-plan-history/{enrollmentId}`, pedido: "poder analizar los pagos y la recurrencia de cada uno" para un alumno con carrera y curso a la vez): expone el historial completo de `PaymentPlanSelection` de un `CourseEnrollment`/`ProgramEnrollment` puntual (qué cadencia usó cada tramo, desde cuándo hasta cuándo) — permite ver, por ejemplo, "este alumno pagó el primer semestre `UPFRONT` y el segundo `MONTHLY`" como un dato consultable, no solo inferible mirando cuotas sueltas.
- **Altas y bajas múltiples en el año** (`GET /reports/billing/reenrollment-churn?year=2026`): por alumno, cuenta cuántos ciclos de `WITHDRAWN_FOR_NONPAYMENT` seguidos de una reincorporación tuvo en el año — para detectar el patrón de alguien que entra y sale reiteradamente, en vez de verlo como incidentes aislados.

Todos calculados on-demand con queries agregadas (`SUM`/`COUNT` con `GROUP BY` mes) — no se persiste ningún dato pre-calculado en esta fase; si el volumen de datos lo justifica más adelante, es candidato a vista materializada (mismo criterio ya usado en [[Decisiones de infraestructura]] de otra conversación: vistas materializadas solo cuando hay un caso concreto medido, no preventivo).

## Alcance explícito

[[#Índice|↑ Volver al índice]]

**Entra en esta fase:** todo lo descripto arriba — modelo completo, generación automática, mora/suspensión/baja, becas/descuentos, suscripciones con descuento anual, adapter stub de ARCA con reintento y errores tipados, reporting completo, saldos a favor por baja anticipada de un `UPFRONT`, conceptos ad-hoc, log de webhooks fuera de orden.

**Queda afuera de esta fase** (ver spec funcional, "Fuera de alcance"): integración real activa con ARCA, bloqueo real de acceso por suspensión, control de acceso real de tiers de suscripción, recargo compuesto, notificaciones, UI del dashboard, **reembolsos en efectivo** (el `CreditNote` es saldo a favor interno, no devuelve dinero real — sigue siendo la pregunta abierta 5), y la política institucional de "refinanciar/condonar los meses de suspensión si el alumno siguió cursando" (decisión 33 — punto de extensión con evento publicado, sin resolver).

### Checklist de salida a producción fiscal (ARCA) — auditoría ronda 3

> 🔷 **[MIGRADO → Fase 6.8]** — ver [[Fase 6.8 - Facturación electrónica ARCA]].

Antes de activar `ArcaClientAdapter` real (reemplazar el stub), todo esto tiene que estar confirmado con el responsable contable/fiscal — no es una lista técnica, es una lista de decisiones que no puede tomar un desarrollador solo:

- [ ] Tipo de comprobante por operación (A/B/C) y regla para elegir cuál según el receptor.
- [ ] Punto de venta y numeración a usar.
- [ ] Un comprobante por `Invoice` o agrupado por `Payment` (pregunta abierta 1 de la spec funcional — la RG 5824/2026 no lo aclara sin ambigüedad).
- [ ] Concepto/período que exige ARCA en cada comprobante y cómo se completa desde `Invoice.period`.
- [ ] Redondeos/decimales en el comprobante fiscal (ver decisión 58 — ARS, `scale=2`) vs. lo que ARCA espera en su formato.
- [ ] Vencimiento del CAE y qué pasa si un comprobante emitido pierde vigencia antes de entregarse al alumno.
- [ ] Dónde se guarda la copia (`copyStorageRef`) y por cuánto tiempo (retención legal).
- [ ] Procedimiento de conciliación manual entre lo que dice `FiscalInvoice` localmente y lo que ARCA tiene registrado.

Sin esto cerrado, `ArcaClientAdapter` se queda como interfaz sin implementación real — el resto del sistema (registro de pagos, cuotas, reportes) funciona igual sin este punto resuelto, no es bloqueante para el resto de la fase.

### Cobertura de la matriz de la auditoría externa

| ID auditoría | Resuelto en esta spec |
|---|---|
| TC01 (baja UPFRONT en mes 3) | `CreditNote`, test 71 |
| TC02 (ingreso en agosto) | ya cubierto, test 2 |
| TC03 (dos pagos simultáneos) | lock pesimista, test 83 (y test 18 para el caso de pago completo) |
| TC04 (webhook duplicado/desordenado) | `IncomingWebhookLog`, tests 29, 84, 85 |
| TC05 (ARCA caído) | ya conceptualmente cubierto (decisión 14), reforzado con retry/backoff, tests 86-87 |
| TC06 (suspendido salda deuda) | ya cubierto, test 26 |
| TC07 (matrícula con deuda previa) | ya cubierto, tests 45, 49 |
| T01 (paginación OFFSET sobre dataset mutante) | **corregido — keyset pagination, test 96** |
| T04 (idempotencia por evento, no por Payment) | `providerEventId`, tests 98-99 |
| F09 (fórmula de crédito consumido) | decisión 54, test 102 |
| F10 (cambio de plan con deuda) | decisión 55, test 103 |
| Beca retroactiva sobre `OVERDUE` con recargo | decisión 56, test 104 |
| F01 (`Promotion`) / T03 (`FinancialAuditEvent`) | **rechazados con justificación** — ver "Decisiones de la tercera auditoría externa" |

## Verificación (cuando se implemente)

[[#Índice|↑ Volver al índice]]

- `./mvnw test` en verde, incluidos los 19 casos de uso de arriba más los de reporting (al menos uno de integración por endpoint de reporting, verificando la agregación con datos de fixture conocidos).
- Confirmar que `GraduationRequestService.verificarDeuda` sigue funcionando tras el recableo (test de integración existente de egreso, re-ejecutado).
- Confirmar por grep que no queda ninguna referencia a `Invoice`/`InvoiceService`/`PaymentStanding` (viejo) en `src/main` ni `src/test` tras el borrado.
- Correr manualmente el flujo completo en Postman/Bruno: alta de `Program` con plantilla anual → matriculación en agosto → verificar que se generan 5 cuotas + 1 matrícula → pagar todo junto → verificar 6 `PAID` con 1 `Payment` y 6 `PaymentAllocation` → esperar (o forzar la fecha) hasta pasar el período de gracia sin pagar la cuota siguiente → verificar `OVERDUE` + recargo → forzar el sweep de cumplimiento → verificar `SUSPENDED` y después `WITHDRAWN_FOR_NONPAYMENT` con la baja real reflejada en `ProgramEnrollment.status`.
