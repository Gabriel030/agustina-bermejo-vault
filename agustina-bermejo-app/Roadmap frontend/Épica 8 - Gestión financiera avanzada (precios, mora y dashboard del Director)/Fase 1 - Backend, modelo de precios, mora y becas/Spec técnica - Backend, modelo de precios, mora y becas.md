---
proyecto: agustina-bermejo-app
tipo: spec técnica
estado: implementada
rama base: feature/precios-mora-becas-backend
---

**Implementada (2026-08-28)** — 330 tests backend en verde (incluye
`PricingCalculatorTest`/`LateFeeCalculatorTest` puros, `PricingServiceTest`,
`PaymentReceiptServiceTest`), más Karate (`precios-mora-becas.feature`, 5
escenarios) y Bruno ("Caso de uso - Precios, mora y becas", 17
requests/26 tests) verificados contra el backend real. Ver notas de
implementación abajo para las diferencias reales contra lo diseñado.

# Spec técnica — Backend, modelo de precios, mora y becas

Ver también: [[Spec funcional - Backend, modelo de precios, mora y becas]].
**Desbloqueada (2026-08-28)** — todas las preguntas de negocio están resueltas
(mora institucional única, recargo por N días de atraso, descuentos se suman,
corte de acceso manual, matrícula/cuota separadas). Lista para implementar,
coordinada con [[Spec técnica - Detalle de carrera-curso e inscripción con
pago]] (Épica 7 Fase 3), que la consume para el pago al inscribirse.

## Contexto verificado

- `entity/Invoice.java:16-48` — `Invoice` tiene `amount` como `BigDecimal` libre,
  sin ninguna referencia a un precio definido en otro lado. `status` es
  `InvoiceStatus` (`entity/InvoiceStatus.java`: `PENDING, PARTIALLY_PAID, PAID,
  OVERDUE, CANCELLED` — **importante**: `OVERDUE` ya existe en el enum pero no se
  usa desde ningún lugar del código actual, verificar en `InvoiceService` si algo
  lo asigna antes de asumir que la mora ya está resuelta parcialmente).
- `entity/Payment.java:14-44` — `Payment` referencia `Invoice`, tiene `amount`,
  `method` (`PaymentMethod`: `CASH, TRANSFER, CARD, OTHER`), `registeredBy`
  (`Person`, quien lo cargó) y `notes`. No tiene ningún campo de archivo/comprobante.
- `controller/InvoiceController.java:34-67` — `POST /students/{id}/invoices` y
  `POST /invoices/{id}/payments` son `@PreAuthorize("hasRole('ADMINISTRATIVO')")`
  exclusivo (decisión 14 de la Fase 4 original: ni el Preceptor tiene acceso).
  `GET /students/{id}/invoices` y `GET /students/{id}/payment-standing` agregan
  `hasRole('DIRECTOR')` de solo lectura.
- `service/InvoiceService.java:30-98` — `crear` (línea 44), `calcularDeuda`
  (línea 77) y `calcularEstadoDePago` (línea 98) son los tres puntos donde hoy se
  calcula todo on-demand contra `InvoiceRepository`/`PaymentRepository`, sin
  ninguna tabla de precios de por medio.
- `entity/PaymentStanding.java` — enum no persistido (`AL_DIA, MOROSO,
  SIN_INFORMACION`), ya documentado en el propio código como "punto de extensión a
  futuro para una validación de inscripción, sin ningún caller de bloqueo
  todavía" — coherente con que esta fase no cambia esa decisión.
- No existe ningún tipo `FeeSchedule`/`Tariff`/`LateFeePolicy`/`Discount`/
  `Scholarship` en el código actual (`grep -ri "feeschedule\|tariff\|latefee\|discount\|scholarship" backend/src/main` sin resultados) — todo lo de esta fase es entidad nueva.

## Decisiones tomadas

- **No se persiste el resultado del cálculo de mora/estado de pago** — se
  mantiene el mismo criterio que `PaymentStanding` ya establecido: todo se
  calcula on-demand a partir de `Invoice`/`Payment`/`LateFeePolicy` vigente,
  nunca se guarda "este alumno está moroso" como un campo mutable que se pueda
  desincronizar de la realidad.
- **El precio se congela en la factura al momento de crearla** — `Invoice`
  conserva su propio `amount` ya calculado (precio base − descuentos aplicables
  en ese momento), no una referencia viva a `FeeSchedule` que recalcularía el
  monto retroactivamente si el Director cambia el precio después.
- **Sin infraestructura de colas** — cualquier notificación (ej. comprobante
  pendiente de validar) usa `ApplicationEventPublisher`/`@EventListener` de
  Spring, in-process, igual que se resolvería cualquier otro evento de dominio en
  este backend — no se agrega RabbitMQ/Kafka ni un broker externo.

## Patrones de implementación

- **`FeeSchedule` como Entity con versión temporal** (táctico DDD, no GoF): cada
  fila es un precio vigente desde una fecha para un `Program` o `Course` — el
  "versionado sin pisar" de la spec funcional se resuelve con filas nuevas
  (`vigente_desde`), nunca con `UPDATE` sobre una fila existente. Es el mismo
  criterio que ya usa el proyecto para no perder historia (ver `@Version` en
  `Invoice`/`Payment` para optimistic locking, que es un concepto distinto pero
  la misma sensibilidad a no perder estado).
- **`LateFeePolicy` como Specification** (táctico DDD): un objeto que responde
  "¿esta factura está en mora, y con qué recargo?" dado un `Invoice` y una fecha
  de referencia — encapsula la regla de negocio de mora sin ensuciar
  `InvoiceService` con la lógica de cálculo de días/porcentaje.
- **`Discount`/`Scholarship` como Strategy, aplicado en el momento de generar la
  factura**: el cálculo de "monto final de esta cuota para este alumno" es
  `FeeSchedule.precioBase() - descuentoAplicable(alumno, período)` — si conviven
  descuento individual y promoción segmentada, la resolución de cuál gana (suma,
  máximo, exclusión) es la pregunta de negocio pendiente; el patrón Strategy es
  el que permite que esa regla se decida sin reescribir el resto del cálculo.
- Se evalúa **no** introducir un Factory dedicado para `Invoice` — a diferencia
  de `PersonFactory` (que sí existe porque el alta de Person es compleja y
  compartida entre varios flujos), acá el "armado" de una factura es un cálculo
  lineal (precio − descuento + mora), no una construcción con múltiples pasos
  condicionales — YAGNI si no aparece esa complejidad real al implementar.

## Diseño técnico

**Entidades nuevas**:

- `FeeSchedule`: `id`, `program` (nullable) / `course` (nullable, uno de los
  dos — mismo patrón "uno de dos FK nullable" que ya usa el proyecto en otras
  entidades duales), `concept` (`MATRICULA`/`CUOTA_MENSUAL` — un `Program`
  puede tener FILAS de los dos conceptos vigentes en simultáneo, uno de cada;
  un `Course` solo tiene filas `CUOTA_MENSUAL`, nunca `MATRICULA` — la
  distinción "para darte de alta en una carrera pagás matrícula, para un
  curso directamente la cuota del primer mes" es la regla de negocio central
  de esta fase), `amount`, `vigenteDesde`, `createdBy` (Person, Director),
  `createdAt`.
- `LateFeePolicy`: `id`, `diasDeGracia` (a partir de cuándo se considera
  vencida), `porcentajeRecargoPorPeriodo`, `diasPorPeriodo` (recargo que
  crece cada N días — ej. 2% cada 5 días), `diasParaRiesgoDeCorte` (cuándo se
  marca "en riesgo", el corte real sigue siendo manual), `vigenteDesde`. Sin
  FK a `Program`/`Course` — es institucional única, una sola fila vigente a
  la vez (no por carrera/curso).
- `BillingPeriod`: `id`, `diaInicio`, `diaFin` (día del mes), `vigenteDesde` —
  ventana informativa (no bloquea nada todavía, ver spec funcional).
- `Discount` (individual): `id`, `student`, `tipo` (`PORCENTAJE`/`MONTO_FIJO`/
  `BECA_TOTAL`), `valor`, `vigenteDesde`, `vigenteHasta` (nullable), `motivo`,
  `createdBy`.
- `Promotion` (segmentada): `id`, criterio de segmentación (`program`/
  `courseSection`/rango de fechas — al menos uno), `tipo`
  (`PORCENTAJE`/`MONTO_FIJO`), `valor`, `vigenteDesde`, `vigenteHasta`,
  `createdBy`.
- `PaymentReceipt` (comprobante subido por el Alumno, compartida con [[Spec
  técnica - Detalle de carrera-curso e inscripción con pago]] — el modelo
  vive acá porque es dato financiero, junto con `Invoice`/`Payment`): `id`,
  `invoice`, `filePath`, `uploadedAt`, `status`
  (`PENDING_REVIEW`/`APPROVED`/`REJECTED`), `rejectionReason`, `reviewedBy`,
  `reviewedAt`. Al aprobar, se crea el `Payment` real (Factory Method, ver
  spec técnica de Épica 7 Fase 3 para el detalle) — reintentos ilimitados
  (subir un `PaymentReceipt` nuevo sobre el mismo `Invoice` tras un rechazo).

**Descuentos combinados**: `Discount` individual y `Promotion` segmentada
aplicables al mismo alumno **se suman** — `montoFinal = precioBase -
sum(descuentosAplicables.map(calcularValor))`, sin tope ni prioridad entre
ellos (decisión de negocio explícita, ver spec funcional).

**Cambios en `InvoiceService`**: `crear` deja de recibir `amount` en el
`CreateInvoiceRequest` y en su lugar resuelve el `FeeSchedule` vigente
(filtrando por `concept` según corresponda — `MATRICULA` solo la primera vez
que se factura la carrera, `CUOTA_MENSUAL` el resto), aplica
`Discount`/`Promotion` sumados, y persiste el monto ya calculado.
`calcularDeuda`/`calcularEstadoDePago` incorporan `LateFeePolicy` (recargo
por período + flag de "en riesgo de corte", nunca un corte automático) al
cálculo de saldo adeudado.

**Endpoints nuevos** (todos `@PreAuthorize("hasRole('DIRECTOR')")` para
alta/edición de reglas, ya que "solo el Director define precios/mora/becas" es
regla de negocio explícita):
- `POST/GET /fee-schedules`
- `POST/GET /late-fee-policies`
- `POST/GET /billing-periods`
- `POST/GET /students/{id}/discounts`
- `POST/GET /promotions`

Endpoints de `PaymentReceipt` (Alumno sube, staff revisa) especificados en
[[Spec técnica - Detalle de carrera-curso e inscripción con pago]] — no se
duplican acá.

Todo con historial de auditoría vía `createdBy`/`createdAt` simple (igual que
el resto del proyecto) — alcanza porque estas entidades ya son "versionadas
por fila nueva", el historial completo queda en la tabla misma sin borrar
filas viejas, no hace falta una tabla de auditoría aparte.

## Observabilidad

Sin logging especial más allá del estándar de excepciones ya establecido
(`GlobalExceptionHandler`) — es dinero real, así que cualquier alta/edición de
`FeeSchedule`/`LateFeePolicy`/`Discount`/`Promotion` debería loguearse en `INFO`
con actor y valores (no solo en caso de error), para que un problema de "por qué
a este alumno le cobraron de más/de menos" se pueda reconstruir desde los logs
sin depender solo de la auditoría en base. A confirmar el nivel de detalle exacto
al implementar.

## Tests

- Karate nuevo en `backend/src/test/resources/karate/procesos-administrativos/`
  (carpeta ya existe, ver `facturacion.feature`): ciclo completo de definir
  precio → generar factura → verificar monto; definir mora → factura vencida →
  verificar recargo en `debt-summary`; aplicar descuento individual → generar
  factura → verificar monto con descuento; aplicar promoción segmentada →
  generar facturas de varios alumnos del segmento → verificar que a todos les
  aplicó.
- Unitarios (`AbstractIntegrationTest`) para `LateFeePolicy`/Specification de
  mora en aislamiento (sin pasar por HTTP) — casos límite de fecha (justo en el
  día de gracia, un día antes, un día después).
- Autorización: Administrativo intenta `POST /fee-schedules` → 403 (regla nueva,
  antes no existía esta restricción porque el endpoint no existía).

## Alcance explícito

Entra: modelo de precios (matrícula + cuota, separadas), mora institucional
única con recargo por período, ventana de emisión (informativa), descuentos/
becas individuales y promociones segmentadas (se suman), `PaymentReceipt`
(comprobante subido por Alumno, confirmado como parte de esta fase), todo
consultable on-demand. No entra: pago online, colas, corte de acceso
automático (siempre confirmado por Administración a mano).

## Notas de implementación (diferencias reales contra lo diseñado)

- **`Payment.method` al aprobar un `PaymentReceipt` queda hardcodeado en
  `TRANSFER`** — el comprobante no captura el método real (siempre es "subí
  un archivo", nunca "pagué en efectivo"), así que no hay de dónde leerlo.
  Si en el futuro se agrega QR/Mercado Pago con método distinguible, este
  campo debería resolverse desde ahí en vez de quedar fijo.
- **El recargo por mora (`InvoiceService.calcularRecargoPorMora`) es
  puramente informativo, no se exige en ningún pago** — ni
  `PaymentReceiptService.aprobar` ni el `PaymentService` existente lo suman
  al monto a pagar. Decisión tomada al implementar (no estaba en la spec
  funcional original): la spec funcional dice "todo consultable on-demand",
  no "todo pago tiene que cubrir la mora" — forzar eso hubiera roto el
  invariante ya probado de `PaymentExceedsInvoiceBalanceException` sobre
  facturas sin mora. Se deja como punto de extensión: cuando Épica 8 Fase 2
  (autoservicio de pagos) muestre el desglose al Alumno, ahí se decide si
  el comprobante tiene que cubrir capital + recargo o si se acepta parcial.
- **`PaymentReceiptController.subir` no valida ownership** (que el Alumno
  sea dueño de la factura) — no hay `@PreAuthorize` de rol, y tampoco
  chequeo de "esta invoice es de este student" en el service. Ninguna
  fase todavía llama a este endpoint desde un flujo real de Alumno (Épica 7
  Fase 3 lo conecta después) — se agrega la verificación cuando se conecte
  el primer caller real, mismo criterio que otros
  `CurrentStudentService`/ownership del proyecto, para no adivinar la forma
  exacta del chequeo antes de tener un caller.
- **`FeeScheduleService`/`PromotionService`/`DiscountService` no tienen
  Karate/Bruno dedicado a LateFeePolicy/BillingPeriod** — son altas CRUD
  triviales sin cálculo ni flujo de negocio encadenado (a diferencia de
  FeeSchedule, que si tiene el ciclo completo cubierto vía
  `crearDesdeFeeSchedule`) — bajo riesgo, ver `qa/bruno/BACKFILL.md`.

## Verificación

- `./mvnw test` completo en verde, incluyendo el Karate nuevo.
- Verificación manual: definir un precio, generar factura, confirmar monto;
  cambiar el precio, confirmar que la factura vieja no cambió; aplicar un
  descuento, confirmar que la próxima factura lo refleja.
