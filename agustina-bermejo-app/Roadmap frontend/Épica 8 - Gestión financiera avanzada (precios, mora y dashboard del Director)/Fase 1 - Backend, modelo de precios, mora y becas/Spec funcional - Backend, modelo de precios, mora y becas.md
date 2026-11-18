---
proyecto: agustina-bermejo-app
tipo: spec funcional
estado: implementada
---

**Implementada (2026-08-28)** — ver [[Spec técnica - Backend, modelo de
precios, mora y becas]] para el detalle de implementación y las diferencias
reales contra lo diseñado. Motivo original del desbloqueo:
[[Spec funcional - Detalle de carrera-curso e inscripción con pago]] (Épica 7
Fase 3) necesita este modelo para el pago de matrícula/primera cuota al
inscribirse — esa fase queda como siguiente paso.

# Spec funcional — Backend, modelo de precios, mora y becas

Ver también: [[Spec técnica - Backend, modelo de precios, mora y becas]].

## Qué resuelve y para quién

Hoy, cuando Administración crea una factura (`POST /students/{id}/invoices`), el
monto (`amount`) lo tipea a mano en cada alta — no hay ningún lugar donde el
**Director** haya definido cuánto vale la cuota de una carrera o un curso, ni
ninguna regla de qué pasa si un alumno paga tarde. Esta fase resuelve eso: le da
al Director el control sobre precios y política de mora (RF-DI-04 y siguientes,
"el Director fija precios, intereses y becas" — mencionado explícitamente por el
usuario, no está numerado en la spec funcional original del proyecto), y hace que
una factura se genere a partir de esas reglas en vez de un número libre.

Es la base de datos que responde: ¿cuánto le corresponde pagar hoy a este alumno?
¿Está al día o moroso? ¿Hace cuánto? ¿Tiene algún descuento o beca aplicada?

## Flujos de usuario

### Director define el precio de una carrera o curso
1. El Director entra a la gestión de precios (pantalla de la Fase 2, o un
   formulario mínimo si se decide adelantar solo el backend por ahora).
2. Para una **carrera** (`Program`), define dos precios independientes: la
   **matrícula** (pago único al momento de inscribirse, distinto de la cuota
   mensual — así lo pidió el usuario explícitamente: "para darte de alta en
   una carrera, lo que pagás es una matrícula") y la **cuota mensual**
   recurrente que paga mientras cursa.
3. Para un **curso** (`Course`), define un único precio: la cuota mensual —
   el pago del momento de inscribirse es directamente la **cuota del primer
   mes**, no hay concepto de matrícula separado para cursos.
4. Cada precio tiene vigencia desde una fecha — no se pisa el precio
   anterior, se versiona (un alumno facturado en marzo con el precio de marzo
   no debe verse afectado si en abril el Director sube el precio).

### Director define la política de mora
1. El Director configura **una sola política de mora para toda la
   institución** (no por carrera/curso — decisión explícita, prioriza
   simplicidad de administración): a partir de cuántos días de atraso sobre
   el `dueDate` se considera vencida una factura, y un recargo que crece
   **por cada N días de atraso** (ej. 2% cada 5 días) — no un porcentaje fijo
   único ni un monto fijo.
2. El Director también configura, dentro de esa misma política, a partir de
   cuántos días de mora se corta el acceso del alumno (ver regla de negocio
   "Corte de acceso" abajo) — el usuario propuso 10 días como referencia, se
   toma como valor configurable, no hardcodeado.

### Director define una ventana de emisión
1. El Director configura un período del mes (ej. del 1 al 10) durante el cual se
   pueden emitir boletas de la cuota corriente. **Por ahora es informativa, no
   bloquea nada** — Administración sigue pudiendo generar facturas en
   cualquier momento; la ventana queda configurada para cuando en el futuro
   haya autoservicio de generación de boleta por parte del Alumno.

### Director aplica una beca o descuento a un alumno individual
1. El Director busca un alumno y le aplica un descuento: puede ser un porcentaje
   sobre el monto de cada cuota, un monto fijo de descuento, o una beca del 100%
   (exención total).
2. El descuento tiene una vigencia (desde/hasta, o indefinida) y un motivo
   registrado (para auditoría — "por qué este alumno tiene un descuento" tiene que
   quedar trazado, no ser un número mágico).
3. Las próximas facturas generadas para ese alumno reflejan el descuento
   automáticamente.

### Director aplica una promoción segmentada
1. El Director define una promoción que aplica a un grupo de alumnos (por
   ejemplo: todos los de una carrera, todos los de una comisión, o un período
   determinado — ej. "10% de descuento a todos los alumnos de Profesorado de
   Inglés durante marzo").
2. La promoción se aplica automáticamente a la facturación de todos los alumnos
   que cumplen el criterio de segmentación, sin que el Director tenga que
   aplicarla alumno por alumno.

## Reglas de negocio

- **Un precio nuevo no afecta facturas ya emitidas.** El precio se congela al
  momento de generar la factura — es lo que ya impide que "el Director sube el
  precio a mitad de mes" genere inconsistencias retroactivas.
- **Los intereses por mora se calculan sobre facturas efectivamente vencidas**
  (`dueDate` pasado y todavía no `PAID`/`CANCELLED`), nunca sobre una factura al
  día aunque falten pocos días para el vencimiento.
- **Un descuento/beca individual y una promoción segmentada se suman** cuando
  coexisten en el mismo alumno (ej. 20% de beca individual + 10% de promoción
  = 30% de descuento total) — decisión explícita, prioriza predictibilidad
  sobre prevenir acumulaciones grandes; si en la práctica esto genera
  descuentos excesivos sin revisar, es un problema de proceso (Administración/
  Director tienen que estar al tanto de qué becas/promociones activas tiene
  cada alumno), no del cálculo en sí.
- **Un descuento puede ser porcentaje o monto fijo**, a elección del Director
  caso por caso — un monto fijo no se ajusta si el precio de la cuota sube
  después (una beca de "$3.000 de descuento" sigue siendo $3.000, no un %
  equivalente).
- **Todo cambio de precio, política de mora o descuento queda auditado** (quién,
  cuándo, motivo) — es dinero real de la institución, no puede haber cambios
  silenciosos.
- **Solo el Director puede definir precios, mora, becas y promociones** —
  Administración sigue siendo quien registra pagos y emite facturas dentro de las
  reglas que el Director definió, pero no las define.
- **Corte de acceso por mora: se marca "en riesgo" a los N días configurados,
  pero el corte real lo confirma Administración a mano** — no es automático.
  Motivo: cortar automáticamente puede bloquear a alguien que ya pagó y cuyo
  comprobante todavía no fue revisado (ver [[Spec funcional - Detalle de
  carrera-curso e inscripción con pago]], que depende de esta regla) — un
  corte real siempre pasa por una persona que confirma que la mora es
  genuina, nunca un job automático solo.
- **Matrícula (carrera) y cuota (carrera/curso) son conceptos de precio
  independientes** — una carrera tiene los dos; un curso solo tiene cuota
  (la primera cuota es lo que se paga al inscribirse, no hay matrícula de
  curso).

## Criterios de aceptación

- Dado que el Director definió un precio de $10.000 para una carrera vigente
  desde el 1/3, cuando Administración emite una factura de esa carrera el 5/3,
  entonces la factura toma $10.000 sin que Administración lo tipee a mano.
- Dado que el Director sube el precio a $12.000 el 15/3, cuando se consulta una
  factura ya emitida el 5/3, entonces esa factura sigue mostrando $10.000 (no se
  recalcula retroactivamente).
- Dado que una factura tiene `dueDate` vencido hace más de N días (según la
  política de mora configurada) y sigue `PENDING`/`PARTIALLY_PAID`, cuando se
  consulta el saldo adeudado, entonces incluye el recargo por mora calculado.
- Dado que el Director aplicó un 50% de descuento a un alumno con vigencia desde
  hoy, cuando se genera la próxima factura de ese alumno, entonces el monto
  refleja el descuento aplicado.
- Dado que el Director aplicó una promoción segmentada a "todos los alumnos de la
  carrera X durante abril", cuando se genera una factura de abril para un alumno
  de esa carrera, entonces el descuento de la promoción se aplica sin intervención
  manual por alumno.
- Dado un cambio de precio, mora o descuento, cuando se consulta el historial de
  cambios, entonces se ve quién lo hizo, cuándo y con qué motivo (si se cargó
  motivo).
- Dado que el Director definió matrícula $50.000 y cuota mensual $15.000 para
  una carrera, cuando alguien se inscribe, entonces el pago que se le pide es
  la matrícula ($50.000), no la cuota.
- Dado que el Director definió cuota mensual $8.000 para un curso (sin
  matrícula, los cursos no la tienen), cuando alguien se inscribe, entonces el
  pago que se le pide es la cuota del primer mes ($8.000).
- Dado que una factura tiene 12 días de atraso y la política de mora corta
  acceso a los 10 días, cuando se consulta el estado del alumno, entonces
  figura "en riesgo de corte" pero su acceso sigue activo hasta que
  Administración confirme el corte a mano.

## Fuera de alcance

- **Pago online** (Mercado Pago u otra pasarela) — es el "Corte C" descartado en
  esta ronda; el registro de pago lo sigue haciendo Administración a mano.
- **Colas de mensajería asíncrona** — no hace falta: cualquier notificación
  (ej. "llegó un comprobante para validar") se resuelve con un evento de dominio
  in-process (`ApplicationEventPublisher`/`@EventListener` de Spring), sin
  infraestructura nueva.
- **Comprobante de transferencia subido por el Alumno** — el usuario lo mencionó
  como posible flujo intermedio sin pasarela, pero no fue confirmado como parte de
  esta fase — queda como pregunta abierta, no como funcionalidad decidida.

## Preguntas abiertas

Todas las preguntas originales quedaron resueltas (2026-08-28, ver "Reglas de
negocio" arriba) salvo una:

- **¿El "PaymentReceipt" (comprobante subido por el Alumno, ver [[Spec técnica
  - Detalle de carrera-curso e inscripción con pago]]) vive como parte de esta
  fase o de la Fase 3 de Épica 7?** Ambas fases lo necesitan — Épica 7 Fase 3
  lo usa para matrícula/primera cuota al inscribirse, Épica 8 Fase 2 lo iba a
  usar para cuotas regulares. Se resuelve como una pieza de esta Fase 1 (el
  modelo de datos vive acá, junto con `Invoice`/`Payment`), reusada por ambas
  fases de frontend — a confirmar el detalle exacto al implementar, pero no
  bloquea el arranque.
