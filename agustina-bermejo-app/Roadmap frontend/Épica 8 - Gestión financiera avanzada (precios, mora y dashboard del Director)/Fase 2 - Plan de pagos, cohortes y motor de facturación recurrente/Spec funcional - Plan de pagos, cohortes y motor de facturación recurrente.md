---
proyecto: agustina-bermejo-app
tipo: spec funcional
estado: diseñada
---

**Desbloqueada (2026-08-28)** — todas las preguntas de negocio quedaron
resueltas. Ver también: [[Spec técnica - Plan de pagos, cohortes y motor de
facturación recurrente]]. Surge de analizar casos borde de tiempo detectados al revisar
[[Spec técnica - Detalle de carrera-curso e inscripción con pago]] (Épica 7
Fase 3, [PR #26](https://github.com/Gabriel030/agustina-bermejo-app/pull/26)):
esa fase resuelve matrícula/primera cuota al momento de inscribirse, pero no
hay ningún mecanismo que genere las cuotas de los meses siguientes — hoy
`Invoice` solo se crea a mano (Administración) o en el momento puntual de una
solicitud. Bloquea a [[Spec funcional - Autoservicio de pagos del Alumno y
revisión de comprobantes]] (Fase 3 de esta épica): esa pantalla necesita que
existan facturas mensuales para que el Alumno tenga algo que pagar.

# Spec funcional — Plan de pagos, cohortes y motor de facturación recurrente

## Qué resuelve y para quién

El Director ya puede definir CUÁNTO vale la matrícula y la cuota de una
carrera/curso ([[Spec funcional - Backend, modelo de precios, mora y
becas]], Fase 1 de esta épica, implementada). Lo que no puede definir es
CUÁNTAS cuotas tiene el plan completo, ni CUÁNDO arranca a cursarse cada
carrera — y sin eso, nadie en Administración puede saber si a un alumno le
corresponde pagar la cuota de un mes dado, ni existe ninguna factura para
que la pague hasta que alguien la tipee a mano.

Esta fase resuelve dos cosas para el Director/Administración:

1. **Plan de pagos**: cuántas matrículas y cuántas cuotas tiene el plan
   completo de una carrera o curso, y cuándo arranca a cursarse (para no
   poder cobrarle a nadie una cuota de un período en el que la carrera
   todavía no había arrancado).
2. **Motor de facturación recurrente**: que las facturas mensuales de cada
   alumno activo se generen solas, automáticamente, en vez de que
   Administración las cree una por una para cada alumno de cada carrera
   todos los meses — proceso manual que hoy no existe siquiera descripto,
   solo se infiere que alguien tendría que hacerlo.

## Flujos de usuario

### Director define el plan de pagos de una carrera

1. El Director, al configurar los precios de una carrera (o después, editando
   la configuración existente), define además: cuántos años/cohortes tiene
   el plan completo (ya existe `Program.totalYears`), y cuántas cuotas
   mensuales corresponden POR año lectivo (ejemplo dado por el usuario: una
   carrera de 3 años con 10 cuotas por año → 3 matrículas + 30 cuotas en
   total a lo largo de toda la carrera).
2. El Director define, para la carrera, en qué mes arranca la cursada de
   cada una de las 2 cohortes del año (ejemplo dado: marzo y agosto —
   política institucional, toda carrera abre exactamente 2 períodos de
   inscripción por año). Cada cohorte tiene su propia ventana de admisión
   (ya existe `Program.admissionStart/admissionEnd`, hoy es una sola por
   carrera — pasa a ser una por cohorte). La matrícula de la segunda
   cohorte del año se calcula sola, al 50% de la primera — el Director no
   la carga por separado.

### Director define el plan de pagos de un curso

1. Igual que una carrera pero sin matrícula (ya definido, Fase 1): el
   Director define cuántas cuotas mensuales tiene el curso completo
   (ejemplo dado: un curso de 3 meses → 3 cuotas). Un curso no tiene
   cohortes múltiples (alcance de esta fase — ver "Fuera de alcance").

### Alumno se inscribe a una cohorte concreta de una carrera

1. Al solicitar alta en una carrera (Épica 7 Fase 3, ya implementada), el
   Alumno elige (o se le asigna automáticamente si solo hay una vigente) la
   cohorte a la que se inscribe — no la carrera en abstracto.
2. La matrícula que paga en ese momento corresponde a esa cohorte concreta
   (ejemplo dado: se inscribe en agosto 2025 pagando la matrícula de la
   cohorte que arranca marzo 2026 — la ventana de admisión de esa cohorte
   ya está abierta aunque la cursada todavía no arrancó).
3. La primera cuota mensual (la que se factura junto con la matrícula, si la
   ventana de admisión y el inicio de cursada coinciden en el tiempo) o la
   primera cuota generada por el motor recurrente (si el alumno se inscribió
   con anticipación) corresponde al primer mes REAL de cursada de esa
   cohorte, nunca al mes en que se hizo la solicitud.

### Motor de facturación recurrente genera la cuota del mes

1. El 1° de cada mes, el sistema genera automáticamente la `Invoice` de
   cuota mensual de cada alumno activo, para cada carrera/curso en el que
   esté matriculado — pero solo si ese mes cae dentro del período de cursada
   real (no antes de que la cohorte arranque, no después de que el plan de
   pagos completo ya se agotó).
2. Cada factura generada indica claramente qué cuota es dentro del plan
   completo (ej. "Cuota 4 de 10 — Profesorado de Inglés, cohorte marzo
   2026") — no un concepto genérico "cuota mensual" sin trazabilidad.
3. Administración o el propio Alumno (comprobante) aplican el pago contra
   ESA factura puntual — el mecanismo de aplicar un pago a una factura
   específica ya existe (`PaymentService.registrarPago`,
   `PaymentReceiptService.subir`, ambos ya piden un `invoiceId`); lo que
   agrega esta fase es que la factura correcta ya exista de antemano, sin
   que nadie tenga que crearla a mano.

## Reglas de negocio

- **Nunca se le puede exigir a un alumno pagar una cuota de un período en el
  que la carrera/curso todavía no había arrancado a cursar** — distinto de
  la ventana de admisión (que regula cuándo se puede pagar matrícula/
  inscribirse), esto regula desde cuándo corren las cuotas mensuales.
- **La cantidad de cuotas de un plan es fija y conocida de antemano** (ej.
  30 cuotas para una carrera de 3 años con 10 por año) — el motor nunca
  genera una cuota de más una vez agotado el plan completo de esa cohorte.
- **Cada factura de cuota generada por el motor sabe a qué número de cuota
  del plan corresponde** — sin esto, según el propio pedido del usuario, "es
  un lío": no se puede auditar si la facturación de un alumno se condice con
  lo que le corresponde.
- **El pago siempre se aplica contra una factura ya existente, nunca se crea
  una factura nueva al momento de pagar** — ya es así para matrícula/primera
  cuota (Épica 7 Fase 3) y para el registro manual de Administración; esta
  fase extiende el mismo criterio a las cuotas regulares.
- **Una carrera tiene exactamente 2 cohortes de inicio de cursada por año**
  (ej. marzo y agosto) — es una política institucional, no una cantidad
  libre que el Director configure a su criterio: toda carrera abre 2
  períodos de inscripción por año lectivo. Cada cohorte es
  administrativamente independiente: tiene su propia ventana de admisión y
  su propio calendario de cuotas.
- **La matrícula de la segunda cohorte del año (agosto) cuesta la mitad de
  la matrícula de la primera (marzo)** — quien entra a mitad de año paga
  matrícula proporcional al tiempo real que le queda de ese año lectivo. Es
  un cálculo automático (50% del monto vigente de matrícula de esa carrera),
  no un precio que el Director carga por separado para cada cohorte — evita
  que alguien se olvide de actualizarlo a mano cuando cambia el precio base.
- **La matrícula de cualquier cohorte (marzo o agosto) se puede pagar por
  adelantado desde el momento en que se abren las inscripciones de esa
  cohorte puntual** — mismo criterio para las dos, sin ventana especial para
  la de agosto.
- **Un curso no tiene cohortes múltiples ni matrícula** (ya decidido en Fase
  1) — arranca cuando su `Course.registrationStart/registrationEnd`/`Term`
  lo indican, sin el concepto de "elegir cohorte" que sí tiene una carrera.
- **Una baja/pausa de la matriculación corta la generación de cuotas
  futuras desde ese momento, pero no toca las ya generadas** — la cuota del
  mes en que se dio de baja, si el motor ya la había generado antes de la
  baja, sigue como estaba (se le sigue debiendo). No se prorratea (a
  diferencia de la matrícula de la segunda cohorte del año): "empezar
  tarde" y "dejar de cursar" son casos distintos, y el prorrateo solo aplica
  al primero.

## Criterios de aceptación

- Dado que una carrera tiene un plan de pagos de 3 años × 10 cuotas/año +
  matrícula anual, cuando se cuentan las facturas de cuota mensual que le
  corresponden a un alumno que cursa la carrera completa, entonces suman 30
  cuotas + 3 matrículas, ni una más ni una menos.
- Dado que la cohorte de una carrera arranca a cursarse en marzo 2026 y un
  alumno se inscribió (pagando matrícula) en agosto 2025, cuando se genera
  la primera factura de cuota mensual para ese alumno, entonces corresponde
  al primer mes de cursada real (marzo 2026), nunca a un mes anterior.
- Dado un curso que arranca a cursarse en mayo y un alumno que se inscribió
  en abril, cuando se genera/aplica el primer pago de cuota, entonces
  corresponde a la cuota de mayo (mes real de inicio), no a la de abril (mes
  de la solicitud).
- Dado que llega el 1° de un mes dentro del período de cursada vigente de un
  alumno, cuando corre el motor de facturación recurrente, entonces se
  genera automáticamente la `Invoice` de la cuota de ese mes para ese
  alumno, sin intervención manual de Administración.
- Dado que el plan de pagos completo de una cohorte ya se agotó (ej. ya se
  generaron las 30 cuotas de una carrera de 3 años), cuando corre el motor
  al mes siguiente, entonces NO genera una cuota de más para ese alumno.
- Dado que Administración recibe una transferencia de un alumno, cuando
  registra el pago, entonces lo aplica contra la factura de cuota puntual ya
  generada por el motor (identificable por su número de cuota dentro del
  plan), nunca crea una factura nueva para ese pago.
- Dado que una carrera tiene dos cohortes vigentes en simultáneo (marzo y
  agosto de un mismo año), cuando un alumno se inscribe, entonces elige a
  cuál de las dos se inscribe, y su calendario de cuotas se calcula desde el
  inicio real de ESA cohorte, no de la otra.
- Dado que la matrícula de la cohorte de marzo vale $50.000, cuando un
  alumno se inscribe a la cohorte de agosto de esa misma carrera, entonces
  la matrícula que se le cobra es $25.000 (50%), calculado automáticamente.
- Dado que la ventana de admisión de la cohorte de agosto ya está abierta
  (aunque todavía sea, por ejemplo, mayo), cuando un alumno solicita alta a
  esa cohorte, entonces puede pagar la matrícula de agosto en ese momento,
  sin tener que esperar a que llegue agosto.
- Dado que un alumno se da de baja de una carrera en julio, cuando llega el
  1° de agosto, entonces el motor NO genera la cuota de agosto para esa
  matriculación — pero si la cuota de julio ya se había generado antes de
  la baja, esa factura sigue existiendo tal cual, sin cancelarse.

## Fuera de alcance

- **Cohortes múltiples para cursos** — el pedido del usuario fue
  específicamente sobre carreras; un curso sigue teniendo un único inicio de
  cursada (su `Course.registrationStart/registrationEnd`/`Term` ya existente).
- **Cobro de intereses/mora sobre las cuotas generadas por el motor** — ya
  resuelto como cálculo on-demand en Fase 1 ([[Spec funcional - Backend,
  modelo de precios, mora y becas]]), esta fase no lo modifica, solo agrega
  de dónde salen las facturas sobre las que ese cálculo corre.
- **Pantalla del Director/Administración para configurar el plan de pagos**
  — esta fase resuelve el modelo y el motor; si hace falta una pantalla
  dedicada o alcanza con extender el formulario de precios ya existente
  (Fase 1) es una decisión de la fase de frontend correspondiente, no de
  esta spec.

## Preguntas abiertas

Todas resueltas (2026-08-28):

- Pago anticipado de matrícula igual para ambas cohortes, matrícula de la
  cohorte de agosto al 50%, y exactamente 2 cohortes por carrera por año —
  ver "Reglas de negocio" y "Criterios de aceptación".
- Idempotencia del motor ante una falla a mitad de camino — decisión
  técnica, no de negocio (ver [[Spec técnica - Plan de pagos, cohortes y
  motor de facturación recurrente]], decisión 4: constraint único,
  cualquier reintento es seguro por diseño).
- Baja/pausa a mitad de año: el motor deja de generar cuotas para esa
  matriculación desde el momento de la baja/pausa en adelante. La cuota del
  mes en que se dio de baja, si ya se había generado ANTES de la baja,
  queda como estaba — se le sigue debiendo, no se cancela ni se prorratea
  sola (a diferencia de la matrícula de la cohorte de agosto, que sí se
  prorratea: son casos distintos — uno es "empezó tarde", el otro es "dejó
  de cursar", y el usuario solo pidió prorrateo para el primero).
