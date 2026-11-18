---
proyecto: agustina-bermejo-app
tipo: spec funcional
estado: para implementar
rama base: develop (Fases 1-4 ya mergeadas)
reemplaza: la porción de facturación de [[Spec - Procesos administrativos y financieros]] (Invoice/Payment/PaymentStanding) — ver esa spec para lo que NO cambia (constancias, egreso, excepciones del Director, override de Term)
---

# Spec funcional — Facturación y cobranzas (Fase 6)

Ver [[Spec técnica - Facturación y cobranzas]] para el detalle de implementación.

## Índice

> 🔷 **Migración a specs por feature completa.** Los 18 flujos de usuario, las reglas de negocio y los criterios de aceptación de esta spec están distribuidos y marcados `🔷 [MIGRADO → Fase 6.X]` en los 12 documentos de [[Plan de implementación - Facturación y cobranzas]] — cada uno bajo su propia sección "Flujos de usuario (spec funcional)" / "Criterios de aceptación (spec funcional)". "Qué resuelve y para quién", "Fuera de alcance" y "Preguntas abiertas" quedan solo acá, a propósito — son contexto de negocio y decisiones pendientes del dueño del producto, no contenido ejecutable por fase (varias preguntas abiertas ya están referenciadas puntualmente desde la fase que les corresponde).

> Nota: los links de este índice usan la sintaxis nativa de Obsidian (`[[#Encabezado]]`) para saltar a secciones de esta misma nota — los links markdown estilo `#ancla-en-minúsculas` no los resuelve Obsidian de forma confiable, sobre todo con tildes.

- **[[#Qué resuelve y para quién]]**
- **[[#Flujos de usuario]]** — 1-16 numerados por tema (cuotas de curso/carrera, plan de pago, mora/suspensión, becas, promociones, reincorporación, suscripciones, ARCA, reporting, transparencia de precio). Ver diagrama del ciclo de vida justo debajo.
- **[[#Reglas de negocio]]**
- **[[#Criterios de aceptación]]** — agrupados por ronda: base, "10 puntos" (auditoría 1), auditoría ronda 2, auditoría ronda 3, tabla de referencia de `Promotion`/deuda global.
- **[[#Fuera de alcance]]**
- **[[#Preguntas abiertas]]** — 1-9, cada una con qué haría falta confirmar para cerrarla.

### Ciclo de vida de la facturación de un alumno (diagrama de referencia)

> 🔷 **[MIGRADO → Plan de implementación]** — ver [[Plan de implementación - Facturación y cobranzas]], sección "Diagramas de referencia (cross-fase)".

```mermaid
flowchart TD
    A[Matriculación] --> B[Elige plan de pago:\nUPFRONT o MONTHLY]
    B --> C[Se generan cuotas\nsegún el plan]
    C --> D{¿Paga a tiempo?}
    D -->|Sí| E[Cuota PAID\nse emite comprobante ARCA]
    D -->|No, pasan los días de gracia| F[Cuota OVERDUE\n+ recargo]
    F --> G{¿Sigue sin pagar\nun mes?}
    G -->|No, paga| E
    G -->|Sí| H[Suspendido\nno se generan cuotas nuevas]
    H --> I{¿Paga antes\nde 2 meses?}
    I -->|Sí| C
    I -->|No| J[Dado de baja\npor falta de pago]
    J --> K[Quiere reincorporarse]
    K --> L{¿Salda deuda vieja\no el Director la condona?}
    L -->|Sí| A
    E --> M{¿Se da de baja\nvoluntariamente después?}
    M -->|Sí, con UPFRONT ya pagado a futuro| N[Saldo a favor\nCreditNote]
    M -->|No| C
```

## Qué resuelve y para quién

[[#Índice|↑ Volver al índice]]

Hoy la institución puede cargar una "factura" manual (texto libre + monto + vencimiento) contra un alumno y registrarle pagos, pero eso no se usa en la práctica — no está atado a qué carrera o curso cursa, no sabe generar solo las cuotas que corresponden según el plan de estudios, no aplica recargo por mora, no sabe de becas ni descuentos, y no tiene ningún camino hacia la factura electrónica que la normativa (RG 5824/2026 de ARCA) va a exigir para todo colegio privado a partir del 1/7/2026.

Esta spec reemplaza esa base por un motor real de cobranzas, pensado para tres roles:

- **Administrativo**: da de alta el plan de cuotas de cada curso/carrera, registra pagos (a mano: efectivo, transferencia, tarjeta, Mercado Pago), otorga becas y descuentos puntuales, ve de un vistazo quién está al día, quién está en mora y quién quedó suspendido o dado de baja por falta de pago.
- **Alumno**: ve sus propias cuotas (vencidas, pendientes, pagadas), puede pagar en línea (Mercado Pago) o presentarse a pagar en efectivo/transferencia, y ve su condición de pago general.
- **Director**: consulta reportes financieros (flujo de fondos, morosidad, recupero post-suspensión) para tomar decisiones de gestión.

## Flujos de usuario

[[#Índice|↑ Volver al índice]]

> 🔷 **[MIGRADO → Fase 6.1]** — flujos 1-5, 3.b y 12 en [[Fase 6.1 - Núcleo de facturación]].

### 1. Alta del plan de cuotas de un Course (curso corto)

El Administrativo, al crear o editar un `Course`, define además: el precio (ya existe), y qué formas de pago ofrece — pagarlo en 1 sola cuota (`UPFRONT`), o repartido en tantas cuotas como meses dure el curso (`MONTHLY`). Si ofrece pago único, puede definir un % de descuento por pronto pago (opcional).

### 2. Alta del plan de cuotas de un Program (carrera)

El Administrativo define, por carrera y por año calendario (`Term`), la plantilla del año: cuántas cuotas mensuales tiene ese año (ej. 10) y en qué fechas caen las matrículas (ej. 1 de marzo y 1 de agosto — 2 matrículas). Esta plantilla es la misma para todos los alumnos de esa carrera en ese año; lo que varía por alumno es cuánto de esa plantilla le corresponde según cuándo se inscribió (ver flujo 4).

### 3. Elección del plan de pago al momento de inscribirse

Al matricularse en un curso o carrera, el Alumno (o el Administrativo en su nombre) elige cómo va a pagar el primer tramo: todo junto (`UPFRONT`, eligiendo cuánto quiere adelantar — el semestre, el año completo, o lo que quede) o mes a mes (`MONTHLY`). Para un curso, esta elección es única y no cambia durante todo el curso. Para una carrera, esta elección se puede volver a hacer en cualquier momento — por ejemplo, un alumno que pagó el primer semestre completo (matrícula + 5 o 6 cuotas juntas) puede después decidir pagar el segundo semestre mes a mes, sin que eso afecte nada de lo ya generado ni de lo ya pagado. También puede, si prefiere, adelantar el año completo de una sola vez en marzo en vez de por semestre, y al año siguiente volver a pagar mes a mes — son la misma mecánica, con distinto alcance de meses cubiertos.

### 3.b. Ventana de pago adelantado con descuento

El beneficio de pagar adelantado con descuento no está siempre disponible: el Director puede definir, por carrera y por año, una ventana de fechas (mínima y máxima) dentro de la cual se puede elegir la opción de pago adelantado — y puede prenderla o apagarla por completo si ese año no quiere ofrecerla. Fuera de esa ventana, o con el beneficio apagado, esa opción de pago adelantado directamente no está disponible para elegir (queda la opción mensual, que siempre está disponible).

### 4. Ingreso a mitad de año a una carrera

Si un alumno se inscribe a una carrera en marzo, se le genera todo lo que le corresponde ese año según la plantilla (ej. 10 cuotas + 2 matrículas). Si se inscribe en agosto, solo se le genera lo que queda del año desde su fecha de ingreso (ej. 5 cuotas + 1 matrícula) — nunca se le cobra nada de meses anteriores a su ingreso.

### 5. Generación mensual de cuotas

Cada mes, el sistema genera automáticamente la próxima cuota de cada alumno activo, según el plan que eligió (si eligió `MONTHLY`) o de una sola vez si eligió `UPFRONT` (todas las cuotas del tramo elegido nacen juntas, para poder pagarlas en un solo pago). Cada cuota nace en estado "pendiente de cobro".

> 🔷 **[MIGRADO → Fase 6.2]** — flujos 6, 7 y 16 (transparencia de precio) en [[Fase 6.2 - Pagos y allocations]].

### 6. Registrar un pago

El Administrativo (o el propio Alumno vía autoservicio) registra un pago contra una o varias cuotas a la vez — por ejemplo, un solo pago que cubre la matrícula y 5 cuotas mensuales juntas. Puede elegir el medio de pago (efectivo, transferencia, tarjeta, Mercado Pago). Si el pago se hace en una sola cuota por Mercado Pago, el alumno puede fraccionarlo con interés desde el checkout de Mercado Pago — eso es una decisión suya y de Mercado Pago, a la institución le llega igual como un pago único.

### 7. Pago rechazado

Si un pago no se concreta (ej. tarjeta rechazada), el Administrativo lo registra igual como rechazado, con el motivo — queda guardado para auditoría, pero la cuota sigue pendiente, no se da por pagada.

> 🔷 **[MIGRADO → Fase 6.3]** — flujos 8 y 18 en [[Fase 6.3 - Mora, suspensión y baja automática]].

### 8. Mora, recargo, suspensión y baja automáticas

Cada cuota tiene 10 días corridos de gracia desde su vencimiento (configurable). Pasado ese plazo sin pago, la cuota pasa a vencida y se le aplica un recargo (% configurable, editable por el Administrativo/Director en cualquier momento, sin afectar recargos ya aplicados). Si el alumno sigue sin pagar un mes completo de mora, queda suspendido (bloqueo de acceso, a definir el alcance exacto del bloqueo con el equipo). **Mientras está suspendido, no se le generan cuotas nuevas — no sigue acumulando deuda mes a mes por algo a lo que además tiene el acceso restringido.** Si sigue sin pagar dos meses, se lo da de baja automáticamente de esa carrera o curso — igual que si el Administrativo lo hubiera dado de baja a mano. Si el alumno paga y se pone al día antes de llegar a los dos meses, la suspensión se levanta sola, se retoma la generación normal de cuotas desde ese momento (sin recuperar retroactivo los meses que se saltearon estando suspendido) y no se lo da de baja.

> 🔷 **[MIGRADO → Fase 6.4]** — flujos 8.b y 9 en [[Fase 6.4 - Becas, descuentos y deuda global]].

### 8.b. Reincorporación de un alumno dado de baja por falta de pago

Si un alumno fue dado de baja automáticamente por falta de pago y más adelante quiere volver a cursar la misma carrera o curso, no se lo puede simplemente re-matricular como si nada — primero hay que resolver la deuda vieja que quedó pendiente. El Administrativo (o el Director, si la decisión es condonar) elige una de dos: que el alumno pague lo que debía antes de reactivarlo, o condonarle esa deuda vieja explícitamente (queda registrado quién lo autorizó y por qué). Recién resuelto uno de los dos caminos, se lo puede volver a matricular con la cuenta corriente en cero.

**Esta regla no se limita a la carrera o curso del que se dio de baja — es general para cualquier alta nueva.** Ningún alumno con una cuota vencida sin pagar (en cualquiera de sus carreras o cursos, no solo el que originó la deuda) puede darse de alta en algo nuevo hasta resolverla. No importa si la deuda es de una carrera completamente distinta a la que quiere empezar ahora — mientras deba algo, no se le puede generar ninguna cuota nueva de ningún lado hasta que pague o el Director condone lo que debe.

> 🔷 **[MIGRADO → Fase 6.11]** — flujo 8.c en [[Fase 6.11 - Productos, cobro manual y observabilidad]].

### 8.c. Desglose de un pago que cubrió varias cuotas a la vez

Cuando un pago único cubrió varias cuotas (por ejemplo, un pago semestral que incluía matrícula + 5 cuotas mensuales, algunas con descuento y otras sin), el Administrativo y el alumno tienen que poder ver el detalle cuota por cuota de ese pago — no solo el monto total. Si 3 de esas cuotas tenían un 10% de descuento por una promoción y las otras 3 no, eso tiene que quedar explícito: cuáles tenían descuento, cuánto era cada una antes y después del descuento, y cuánto de ese pago se aplicó a cada una.

> 🔷 **[MIGRADO → Fase 6.5]** — flujo 8.d en [[Fase 6.5 - Promociones]].

### 8.d. Visibilidad cuando un cambio de plan corta un beneficio a mitad de camino

Si un alumno tenía una promoción con cupo sin usar (por ejemplo, le quedaba 1 cuota de las 3 con descuento) y pierde ese beneficio porque cambió su forma de pago, eso no puede quedar oculto — el Administrativo y el Director tienen que poder ver, tanto en la ficha del alumno como en un reporte general, en qué casos pasó esto: qué promoción era, cuántas cuotas de beneficio le quedaban sin usar, y en qué fecha se cortó por el cambio de plan.

### 9. Becas y descuentos

El Administrativo puede otorgar una beca a un alumno sobre una carrera/curso puntual — **siempre una de las dos cosas, nunca una mezcla ambigua de las dos**: un porcentaje sobre el precio de la cuota, o un monto fijo en pesos, con o sin fecha de vencimiento. Una vez otorgada, se aplica sola a cada cuota nueva que se genere, sin que el Administrativo tenga que acordarse de aplicarla cada mes. También puede aplicar un descuento puntual sobre una cuota ya generada (ej. "le perdono $500 este mes" o "20% menos este mes"), que no se repite en las siguientes — misma regla de "porcentaje o monto fijo, nunca los dos a la vez".

> 🔷 **[MIGRADO → Fase 6.5]** — flujo 9.c en [[Fase 6.5 - Promociones]].

### 9.c. Promociones

El Director puede abrir una promoción sobre un curso, una carrera o un tier de suscripción, con una ventana de fechas acotada (por ejemplo, una semana) — cualquier alumno que se inscriba **dentro de esa ventana** se lleva automáticamente los beneficios definidos, sin que nadie tenga que otorgárselos a mano uno por uno. Una promoción puede definir varios beneficios distintos a la vez (por ejemplo: 10% de descuento en las primeras 3 cuotas, y además 50% de descuento en la matrícula) — el alumno que califica se lleva todos los beneficios de la promoción, cada uno aplicado a las cuotas que le corresponde (las cuotas de matrícula por un lado, las primeras 3 cuotas mensuales por otro), y el total a pagar de cada cuota ya refleja el descuento correspondiente. El Director puede cerrar la promoción antes de su fecha de vencimiento si quiere — eso no le saca sus beneficios a nadie que ya haya calificado, solo impide que califiquen alumnos nuevos de ahí en adelante. Una promoción es distinta de una beca: la beca la otorga el Administrativo a mano sobre un alumno puntual después de inscribirse; la promoción es una oferta pública a la que cualquiera que se inscriba a tiempo califica solo, sin que nadie tenga que acordarse de aplicarla.

**El beneficio queda atado a la forma de pago que eligió al calificar, no al alumno en general** (decisión confirmada explícitamente): si el alumno cambia después su forma de pago — por ejemplo, pasa de pagar mes a mes a adelantar el resto del año — pierde lo que le quedaba del beneficio de la promoción, aunque no hubiera terminado de usarlo. La promoción es una condición del plan de pago con el que se inscribió, no algo que lo sigue a todos lados pase lo que pase. Si más adelante vuelve a esa misma forma de pago, tampoco lo recupera — la promoción se evaluó una sola vez, en el momento en que eligió cómo iba a pagar por primera vez.

> 🔷 **[MIGRADO → Fase 6.11]** — flujo 9.b en [[Fase 6.11 - Productos, cobro manual y observabilidad]].

### 9.b. Monitoreo de altas y bajas múltiples

Un alumno puede darse de baja y volver a inscribirse varias veces a lo largo del año. Cada ciclo queda registrado por separado (nunca se pierde ni se pisa el anterior), y el Administrativo puede consultar, por alumno, cuántas veces entró y salió en el año — para detectar un patrón de idas y vueltas en vez de verlo como hechos aislados sin conexión.

> 🔷 **[MIGRADO → Fase 6.10]** — flujo 10 en [[Fase 6.10 - Suscripciones]].

### 10. Suscripciones

Un mismo curso puede venderse por dos caminos a la vez, sin que sean excluyentes: un alumno lo paga directo con su propio plan de cuotas (flujo 1), o accede a él porque tiene una suscripción activa que lo incluye. La suscripción tiene tiers (Standard/Premium, nombres que se pueden ir cambiando) que dan acceso a distintos cursos. El alumno paga la suscripción mes a mes o por año completo (con descuento por pago anual).

> 🔷 **[MIGRADO → Fase 6.6]** — flujo 11 en [[Fase 6.6 - Notas de crédito]].

### 11. Baja voluntaria

Si un alumno se da de baja de una carrera o curso por su cuenta (no por falta de pago), las cuotas futuras que todavía no se generaron directamente no se generan más, y las que ya estaban generadas pero no vencidas se cancelan — no se le sigue cobrando nada de un curso al que ya no asiste.

### 12. Ajuste de precio

Cuando la institución sube el precio de un curso o carrera (por inflación), el ajuste rige solo para las cuotas que se generen de ahí en adelante — ninguna cuota ya generada cambia de monto retroactivamente.

> 🔷 **[MIGRADO → Fase 6.8]** — flujo 13 en [[Fase 6.8 - Facturación electrónica ARCA]] (la parte de Mercado Pago del flujo 6 está en [[Fase 6.9 - Mercado Pago]]).

### 13. Factura electrónica (ARCA)

Cuando una cuota se termina de pagar, el sistema queda preparado para emitir el comprobante fiscal correspondiente y guardar una copia — tanto para la institución (visible en la vista 360° del alumno, flujo 15) como para el propio alumno, que puede descargar su comprobante desde su autoservicio igual que ya puede descargar sus constancias. La integración real con ARCA queda como un adaptador separado, a activar cuando el contable confirme el criterio exacto de facturación (por cuota o agrupado).

> 🔷 **[MIGRADO → Fase 6.3]** — flujo 14 (ya ejemplificado ahí en el test 21).

### 14. Un alumno cursando una carrera y un curso suelto al mismo tiempo

Nada en el diseño impide que un mismo alumno tenga, en paralelo, una carrera con su plan de cuotas y un curso corto con el suyo — son dos planes de pago totalmente independientes, cada uno con sus propias cuotas, su propio estado de mora y su propia condición de pago. Pagar o atrasarse en uno no afecta al otro.

> 🔷 **[MIGRADO → Fase 6.11]** — flujo 15 en [[Fase 6.11 - Productos, cobro manual y observabilidad]].

### 15. Reporting para Administrativo y Director

El Administrativo necesita, sin salir de una sola pantalla por alumno, ver todo lo que se generó y se cobró (cuotas, pagos, ajustes, comprobantes fiscales, condición de pago) — y necesita poder buscar alumnos por condición de pago en un mes puntual (morosos de agosto, al día de agosto, suspendidos, dados de baja por falta de pago), y por si tienen becas o descuentos activos. El Director, además, necesita ver el flujo de fondos: cuánto se cobró realmente en los últimos meses, cuánto se proyecta cobrar en los próximos según las cuotas ya generadas, y cuánto de lo que se intentó cobrar falló (pagos rechazados) — separado de lo efectivamente cobrado, nunca mezclado. También reportes de morosidad histórica y de qué porcentaje de los alumnos suspendidos se recupera antes de llegar a la baja.

### 16. Transparencia de cómo se armó el precio de una cuota

Para que el Administrativo y el Director puedan explicarle a un alumno (o entender ellos mismos) por qué una cuota puntual vale lo que vale, tienen que poder ver el desglose completo: el precio de lista, cada beca/promoción/descuento aplicado con su nombre y quién o qué lo generó, el recargo por mora si corresponde, y el total final — todo en un lenguaje entendible, no como una lista de códigos internos. El propio alumno puede ver este mismo desglose de sus propias cuotas. Esto es especialmente importante para que quede claro, por ejemplo, por qué dos cuotas del mismo alumno en momentos distintos tienen descuentos distintos (una tenía una promoción vigente por su plan de pago de ese momento, la otra no porque cambió de forma de pago después).

> 🔷 **[MIGRADO → Fase 6.6]** — este segundo flujo "16" (saldo a favor, distinto del flujo 16 de transparencia de precio arriba — numeración duplicada en el original) en [[Fase 6.6 - Notas de crédito]].

### 16. Baja voluntaria de un alumno que ya pagó adelantado (saldo a favor)

Si un alumno pagó, por ejemplo, los 10 meses de una carrera de una sola vez y se da de baja en el mes 3, los meses 4 a 10 ya están cobrados de verdad — la institución no puede simplemente "borrar" ese cobro. En vez de eso, ese monto queda como **saldo a favor** del alumno, utilizable para una inscripción futura (otra carrera, otro curso, una reincorporación). No es una devolución de dinero en efectivo — eso sigue sin resolverse (ver preguntas abiertas) — es un crédito interno que se puede aplicar como si fuera un pago la próxima vez que el alumno tenga algo que pagar.

> 🔷 **[MIGRADO → Fase 6.7]** — flujo 17 en [[Fase 6.7 - Conceptos ad-hoc]].

### 17. Cobro de conceptos puntuales fuera del plan de cuotas

Además de la cuota mensual y la matrícula, la institución cobra cosas que no siguen ningún calendario fijo: un derecho de examen, el recargo por recursar una materia puntual, la emisión de un título o diploma, o un trámite administrativo cualquiera. El Administrativo tiene que poder cargar cualquiera de estos conceptos sobre un alumno en el momento en que corresponde, sin que eso interfiera ni desordene el plan de cuotas mensual de su carrera o curso.

> 🔷 **[MIGRADO → Fase 6.3]** — flujo 18 en [[Fase 6.3 - Mora, suspensión y baja automática]].

### 18. El recargo por mora respeta las becas y descuentos ya aplicados

Si un alumno tiene una beca del 90% sobre una cuota, el recargo por pagarla tarde se calcula sobre lo que ese alumno realmente debía pagar (el 10% restante), no sobre el precio de lista completo — de lo contrario, un alumno becado terminaría pagando un recargo desproporcionado comparado con lo que le costaba la cuota.

## Reglas de negocio

[[#Índice|↑ Volver al índice]]

> 🔷 **[MIGRADO — distribuido]** — cada regla ya está citada en su fase correspondiente: grano fino de `Invoice` → 6.1; nunca recalcular retroactivo → 6.1; pago rechazado, saldo nunca negativo, solo Administrativo/Director operan → 6.2; recargo simple sin componer, días de gracia corridos, matrícula vencida empuja a suspensión → 6.3; beca retroactiva → 6.4.

- Una cuota (`Invoice`) siempre representa un solo concepto de facturación puntual (un mes de cursada, o una matrícula) — nunca agrupa varios meses en una fila, aunque se paguen juntos de una vez. Esto es lo que permite que el reporte mensual y el estado "al día" sigan siendo exactos sin importar cómo combinó el alumno sus pagos.
- El estado "al día"/"en mora" de un alumno para una carrera o curso puntual se calcula siempre a partir de sus cuotas reales — nunca es un dato que se pueda desincronizar de lo que efectivamente se generó y se cobró.
- Nunca se recalcula retroactivamente nada: ni precio, ni recargo, ni plan de pago elegido en el pasado. Cualquier cambio de configuración rige solo hacia adelante.
- Un pago rechazado no cuenta como pago a ningún efecto (ni salda una cuota, ni cambia el estado de mora) pero queda registrado.
- Una cuota no puede quedar con saldo negativo — la suma de becas y descuentos sobre una cuota nunca puede superar su monto original.
- El recargo por mora es siempre un % simple sobre el monto de la cuota, aplicado una sola vez al entrar en mora — no compone mes a mes (decisión explícita, revisable si el negocio lo pide más adelante). Se calcula siempre sobre lo que el alumno efectivamente sigue debiendo en ese momento (descontando becas, descuentos y cualquier pago parcial ya hecho), nunca sobre el precio de lista completo.
- Los días de gracia son siempre días corridos, no hábiles. Si el vencimiento cae en fin de semana o feriado, la mora se aplica igual ese día — no se difiere (ver pregunta abierta 7 si se quiere reconsiderar más adelante).
- Solo Administrativo y Director operan sobre facturación (alta de planes, registro de pagos, becas, políticas de mora). El Alumno es siempre autoservicio de lectura y de pago sobre lo propio.
- Si la matrícula de una carrera queda impaga y vencida, eso empuja al alumno hacia la suspensión igual que cualquier otra cuota atrasada — y un alumno suspendido no sigue generando cuotas mensuales nuevas (misma regla ya definida, no hace falta una excepción aparte para la matrícula).
- Una beca otorgada con vigencia retroactiva (por ejemplo, aprobada en mayo pero válida desde marzo) ajusta de inmediato las cuotas de ese período que todavía no se pagaron, y genera saldo a favor por la diferencia sobre las que ya se pagaron sin el beneficio.

## Criterios de aceptación

[[#Índice|↑ Volver al índice]]

> 🔷 **[MIGRADO — distribuido en Fases 6.1-6.11]** — cada bloque Dado/Cuando/Entonces de esta sección (base, los 10 puntos de la auditoría, rondas 2/3, promociones, tabla de referencia) ya está citado en su sección "Criterios de aceptación (spec funcional)" correspondiente dentro de cada documento de fase — ver esa sección en cada `Fase 6.X` para el mapeo completo. No se repite acá para no duplicar contenido dos veces con el mismo texto.

- **Dado** un alumno que cursa una carrera de 3 años completos ingresando en marzo cada año, **cuando** pasa cada mes, **entonces** se le generan exactamente las cuotas y matrículas que define la plantilla anual de esa carrera para ese año — sin faltantes ni duplicados.
- **Dado** un alumno que ingresa a una carrera en agosto, **cuando** se calcula lo que le corresponde ese año, **entonces** solo se generan las cuotas y matrículas desde agosto en adelante, nunca las de marzo a julio.
- **Dado** un alumno de una carrera de 2 años y medio que un semestre paga todo junto y el siguiente paga mes a mes, **cuando** se consulta si está al día, **entonces** el resultado es correcto sin importar la combinación de formas de pago usadas.
- **Dado** un curso de 3, 6 o 10 meses, **cuando** el alumno elige pagarlo en 1 sola cuota o en N cuotas, **entonces** se generan exactamente esa cantidad de cuotas, con el medio de pago correspondiente disponible en cada caso (Mercado Pago habilitado para el pago único).
- **Dado** una cuota vencida hace más de 10 días corridos sin pago, **cuando** corre el proceso diario de mora, **entonces** la cuota pasa a vencida y se le aplica el recargo % vigente en ese momento.
- **Dado** un alumno con una cuota vencida hace más de 1 mes, **cuando** corre el proceso diario, **entonces** queda suspendido.
- **Dado** un alumno suspendido que sigue sin pagar 2 meses desde el vencimiento original, **cuando** corre el proceso diario, **entonces** se lo da de baja automáticamente de esa carrera/curso.
- **Dado** un alumno suspendido, **cuando** paga y se pone al día antes de cumplirse los 2 meses, **entonces** vuelve a estar al día y no se lo da de baja.
- **Dado** una beca del 100% otorgada sobre una cuota, **cuando** se genera esa cuota, **entonces** nace saldada sin necesitar ningún pago.
- **Dado** un alumno que paga distintas cuotas con distintos medios de pago, **cuando** se consulta su historial, **entonces** cada pago refleja el medio real usado.
- **Dado** un pago rechazado, **cuando** se consulta la cuota, **entonces** sigue pendiente/vencida y el pago rechazado queda visible en el historial con su motivo.
- **Dado** un alumno que paga matrícula + 5 meses de una carrera en un solo pago, **cuando** se registra, **entonces** las 6 cuotas quedan cada una individualmente en estado pagado.
- **Dado** un alumno que se da de baja voluntariamente a mitad de año, **cuando** se confirma la baja, **entonces** no se genera ninguna cuota futura y las ya generadas pero no vencidas quedan canceladas.
- **Dado** un ajuste de precio a mitad de año, **cuando** se generan cuotas nuevas, **entonces** usan el precio nuevo; las cuotas ya generadas no cambian.
- **Dado** una suscripción anual con descuento, **cuando** se contrata, **entonces** se generan las 12 cuotas mensuales de una, cada una con el descuento aplicado.
- **Dado** un plan de 6 cuotas donde el alumno ya pagó las primeras 2, **cuando** se muestra la lista de cuotas, **entonces** cada una puede identificarse como "cuota N de 6" calculado por su posición en la lista — y si más adelante el alumno cambia de plan (ej. de mensual a pago único para lo que resta), la numeración de lo ya generado no se recalcula ni se rompe, solo se agrega lo nuevo a continuación.
- **Dado** un alumno matriculado a la vez en una carrera y en un curso suelto, **cuando** se generan o se atrasan cuotas de uno de los dos, **entonces** el plan, el estado de mora y la condición de pago del otro no se ven afectados en absoluto.
- **Dado** un curso que se vende tanto por plan de cuotas directo como por suscripción, **cuando** un alumno accede a él por tener una suscripción activa que lo incluye, **entonces** no se le genera ninguna cuota adicional por ese curso puntual — el cobro ya lo cubre la cuota de la suscripción.
- **Dado** una cuota pagada, **cuando** se emite su comprobante fiscal, **entonces** tanto el Administrativo (desde la vista del alumno) como el propio Alumno (desde su autoservicio) pueden ver/descargar esa copia.
- **Dado** una cuota con una beca del 70% más un descuento manual adicional que en conjunto superarían el 100% del monto original, **cuando** se calcula lo que hay que pagar, **entonces** el resultado nunca es negativo — como máximo, la cuota queda en cero.
- **Dado** el reporte de flujo de fondos de un rango de meses, **cuando** se lo consulta, **entonces** distingue claramente tres números separados: lo efectivamente cobrado (pagos confirmados), lo proyectado a cobrar (cuotas pendientes futuras) y lo que falló (pagos rechazados) — nunca mezclados en un solo total.
- **Dado** un mes puntual, **cuando** el Administrativo busca "alumnos morosos de ese mes", **entonces** el resultado refleja la condición de pago que tenían en ese mes, no necesariamente la condición actual.
### Los 10 puntos de la última ronda, con todas sus variantes

**1. Suspendido/dado de baja no debe seguir acumulando deuda**
- **Dado** un alumno suspendido por falta de pago, **cuando** pasa el mes siguiente sin que haya pagado, **entonces** no se le genera ninguna cuota nueva.
- **Dado** un alumno dado de baja por falta de pago, **cuando** pasa cualquier mes siguiente, **entonces** tampoco se le genera nada — ni suspendido ni dado de baja acumulan cuotas nuevas.
- **Dado** un alumno que estuvo suspendido 2 meses y paga la deuda vieja, **cuando** vuelve a estar al día, **entonces** se retoma la generación desde el mes actual — no se le generan retroactivos los meses que se saltearon estando suspendido.
- **Dado** un alumno con una carrera Y un curso al mismo tiempo, **cuando** uno de los dos queda suspendido, **entonces** el otro sigue generando y cobrando con total normalidad.
- **Dado** un Administrativo que da de baja manualmente a un alumno (no por mora), **cuando** pasa el mes siguiente, **entonces** tampoco se le genera nada, sin depender de ningún proceso automático de mora.

**2. Ventana de pago adelantado, prendible/apagable por carrera y por año**
- **Dado** el Director, **cuando** apaga el beneficio de pago adelantado para una carrera y un año, **entonces** esa opción no puede elegirse en absoluto ese año, sin importar la fecha.
- **Dado** una ventana habilitada con fecha mínima y máxima, **cuando** un alumno intenta elegirla antes de la fecha mínima o después de la máxima, **entonces** se rechaza — y exactamente en la fecha mínima o máxima (inclusive), se acepta.
- **Dado** dos carreras distintas con ventanas de fechas distintas, **cuando** se consulta cada una, **entonces** cada una respeta solo su propia ventana, sin interferirse.
- **Dado** el beneficio de pago adelantado apagado o fuera de fecha, **cuando** el alumno igual quiere pagar mes a mes, **entonces** esa opción siempre sigue disponible sin restricción.

**3. Alcance del pago adelantado: semestre, año completo, o cualquier tramo**
- **Dado** un alumno que quiere pagar el año completo de una carrera de una sola vez, **cuando** lo hace en marzo, **entonces** se generan de una todas las cuotas y matrículas de ese año.
- **Dado** un alumno que pide adelantar más meses de los que quedan en el año según el plan de estudios, **cuando** lo intenta, **entonces** se rechaza — no se puede facturar un año que todavía no existe.
- **Dado** un alumno que pagó el año 1 completo de una carrera de una sola vez, **cuando** llega el año 2, **entonces** puede elegir pagar mes a mes sin ningún arrastre del año anterior — y viceversa, si empezó pagando mes a mes puede después decidir adelantar lo que resta del año en un solo pago.

**4. Nunca se duplican cuotas entre pago adelantado y mensual**
- **Dado** un bloque de meses ya pagado por adelantado, **cuando** el proceso mensual automático corre para uno de esos mismos meses, **entonces** no genera una cuota de más — la validación es dura, no depende de que nadie se acuerde de chequear a mano.

**5. Reincorporación de un alumno dado de baja por falta de pago**
- **Dado** un alumno dado de baja por falta de pago que paga toda su deuda vieja, **cuando** quiere reinscribirse, **entonces** se le permite. Si solo paga una parte, **entonces** sigue sin poder reinscribirse hasta cubrir el total.
- **Dado** un pedido de condonar la deuda vieja de un alumno, **cuando** lo pide un Administrativo, **entonces** se rechaza — condonar exige la autorización del Director. Cuando lo autoriza el Director, **entonces** la deuda vieja se da por saldada sin necesidad de pago y queda registrado quién lo autorizó.
- **Dado** un alumno que pasó por dos ciclos distintos de baja por falta de pago en la misma carrera, **cuando** quiere reincorporarse, **entonces** tiene que resolver la deuda de los dos ciclos, no solo del más reciente.

**6. Monitoreo de recurrencia y de altas/bajas múltiples**
- **Dado** un alumno con varios ciclos de baja y alta en el mismo año, **cuando** el Administrativo consulta el reporte correspondiente, **entonces** ve la cantidad exacta de ciclos de ese alumno ese año.
- **Dado** un alumno que combinó formas de pago distintas en distintos tramos del año, **cuando** el Administrativo consulta su historial de plan de pago, **entonces** ve cada tramo con su forma de pago y sus fechas, en orden.

**7. Becas y descuentos: porcentaje o monto fijo, nunca los dos ni ninguno**
- **Dado** una beca o un descuento, **cuando** se intenta cargar con un porcentaje fuera de 0-100% o un monto negativo, **entonces** se rechaza.
- **Dado** una beca o un descuento, **cuando** se intenta cargar con las dos formas a la vez o sin ninguna de las dos, **entonces** se rechaza en los dos casos.

**8. Descripción obligatoria en cada plan de precio y de pago**
- **Dado** un plan de precio o de pago nuevo, **cuando** se intenta guardar sin descripción, **entonces** se rechaza.

**9. ARCA y Mercado Pago no bloquean ni arriesgan el cobro ya hecho**
- **Dado** una cuota recién pagada, **cuando** se intenta emitir su comprobante fiscal, **entonces** el pago ya quedó registrado de todas formas, sin importar si la emisión fiscal todavía está pendiente.
- **Dado** un alumno que paga con Mercado Pago, **cuando** todavía no llegó la confirmación del medio de pago, **entonces** la cuota sigue figurando como pendiente hasta que se confirme — nunca se da por pagada de antemano.
- **Dado** una confirmación de Mercado Pago que nunca llega (el alumno cerró la pantalla, por ejemplo), **cuando** pasa un tiempo razonable, **entonces** el sistema lo detecta y resuelve la situación solo, sin dejarlo colgado para siempre ni requerir que alguien lo note a mano.

**10. Casos borde adicionales**
- **Dado** dos personas del Administrativo cambiando el plan de pago de un mismo alumno casi al mismo tiempo, **cuando** ambas lo intentan, **entonces** solo una de las dos queda aplicada, nunca las dos a la vez de forma contradictoria.
- **Dado** un alumno reincorporado tras una baja por falta de pago, **cuando** tenía una beca en el ciclo viejo, **entonces** esa beca no se traslada sola al ciclo nuevo — hay que otorgarla de nuevo si corresponde.
- **Dado** un curso o carrera con alumnos activos, **cuando** se intenta eliminarlo del catálogo, **entonces** se rechaza mientras tenga cuotas activas asociadas.

### Hallazgos de la auditoría técnica externa

- **Dado** un alumno que pagó 10 meses de una carrera de una sola vez, **cuando** se da de baja en el mes 3, **entonces** los meses ya pagados y no cursados no se pierden ni se cancelan — quedan como saldo a favor utilizable después.
- **Dado** un alumno que nunca pagó adelantado, **cuando** se da de baja, **entonces** no se le genera ningún saldo a favor — solo se cancelan las cuotas futuras que todavía no pagó, como siempre.
- **Dado** un saldo a favor disponible, **cuando** el alumno lo usa para pagar una cuota nueva, **entonces** funciona igual que cualquier otro pago, y el saldo restante queda actualizado.
- **Dado** un alumno dado de baja por falta de pago (no voluntaria), **cuando** se revisa su cuenta, **entonces** nunca se le genera saldo a favor — no pagó nada de más que devolver.
- **Dado** el Administrativo, **cuando** necesita cobrar un derecho de examen, una recursada, un título o un trámite administrativo, **entonces** puede cargarlo como un cobro puntual sin que afecte el plan de cuotas normal del alumno.
- **Dado** dos conceptos puntuales del mismo tipo en el mismo mes para el mismo alumno (ej. dos exámenes), **cuando** se cargan, **entonces** los dos se pueden cobrar sin ningún conflicto.
- **Dado** una cuota con una beca ya aplicada, **cuando** entra en mora, **entonces** el recargo se calcula sobre lo que el alumno realmente debía pagar con la beca ya descontada, no sobre el precio de lista.
- **Dado** una beca o un descuento que deja una cuota exactamente en cero, **cuando** se aplica (al nacer la cuota o después, sobre una ya existente), **entonces** la cuota queda saldada automáticamente sin necesitar ningún pago, y nunca vuelve a recibir un recargo por mora.

### Segunda ronda de la auditoría técnica externa

- **Dado** un alumno que debía $10.000, paga $4.000 el mismo día del vencimiento y al día siguiente entra en mora, **cuando** se calcula el recargo, **entonces** se calcula sobre los $6.000 que efectivamente sigue debiendo, no sobre los $10.000 originales.
- **Dado** una carrera cuya matrícula nunca se paga, **cuando** pasa el tiempo suficiente, **entonces** el alumno queda suspendido igual que por cualquier otra cuota impaga, y deja de generársele cuotas mensuales nuevas.
- **Dado** una beca otorgada con vigencia desde un mes anterior a cuando se cargó, **cuando** ese mes anterior todavía no estaba pagado, **entonces** el descuento se aplica de inmediato a esa cuota. **Cuando** ese mes anterior ya estaba pagado sin el descuento, **entonces** se genera saldo a favor por la diferencia.
- **Dado** el proceso diario que revisa cuotas vencidas, **cuando** una parte del lote de alumnos falla por un problema puntual, **entonces** el resto del lote se sigue procesando igual — un problema con un alumno no frena a los demás.
- **Dado** el Administrativo, **cuando** quiere confirmar que el proceso diario de mora corrió anoche, **entonces** puede consultarlo sin depender de que alguien le pase los logs del servidor.

### Tercera ronda de la auditoría técnica externa ("Gap Analysis")

| Situación | Comportamiento esperado |
|---|---|
| El proceso diario de mora tiene que revisar 400 cuotas vencidas | Revisa las 400, ninguna queda sin procesar por casualidad — antes había un bug real que podía saltear la mitad silenciosamente, ya corregido. |
| Un derecho de examen o una recursada se cobran a un alumno | Puede quedar asociado a la materia o la mesa de examen puntual, no solo como un monto suelto con una descripción de texto. |
| Un alumno pagó el año completo de una carrera y se da de baja el día 3 de un mes | Ese mes cuenta como cursado (no se prorratea por día) — el saldo a favor es por los meses siguientes completos, nunca por una fracción del mes en que se dio de baja. |
| Un alumno tiene una cuota vencida sin pagar y quiere cambiar su forma de pago de mensual a adelantado | Puede hacerlo — elegir cómo pagar de acá en adelante no depende de estar al día con lo de atrás (son dos cosas distintas), aunque el Administrativo ve una advertencia de que tiene deuda pendiente. |
| Se le otorga una beca retroactiva a una cuota que ya está vencida y con recargo aplicado | El recargo ya aplicado no se recalcula — se suma la beca como un descuento más sobre lo que quedó. |
| Dos Administrativos otorgan un descuento a la misma cuota, o dos personas usan el mismo saldo a favor, al mismo tiempo | Nunca se duplica el efecto ni queda un saldo negativo — uno de los dos se procesa primero y el otro ve el estado ya actualizado. |

### Promociones

- **Dado** el Director, **cuando** abre una promoción de una semana sobre una carrera con 10% de descuento en las primeras 3 cuotas, **entonces** cualquier alumno que se inscriba dentro de esa semana se lleva el beneficio sin que nadie tenga que otorgárselo a mano.
- **Dado** un alumno que se inscribe fuera de la ventana de una promoción, **cuando** se genera su plan de cuotas, **entonces** no recibe ningún beneficio de esa promoción.
- **Dado** un alumno que califica para una promoción con dos beneficios (10% en las primeras 3 cuotas, 50% en la matrícula), **cuando** se generan sus cuotas, **entonces** cada una de las primeras 3 cuotas mensuales y la matrícula reflejan su descuento correspondiente en el total a pagar, y a partir de la cuarta cuota mensual ya no hay descuento.
- **Dado** el Director, **cuando** cierra una promoción antes de su fecha de vencimiento, **entonces** deja de otorgar el beneficio a alumnos nuevos, pero no le sacan nada a quien ya había calificado antes del cierre.
- **Dado** dos promociones vigentes que aplican al mismo curso, **cuando** un alumno se inscribe, **entonces** solo califica para una — no se combinan los beneficios de las dos.
- **Dado** un alumno que calificó para una promoción con su forma de pago mensual y todavía le quedaban cuotas con beneficio, **cuando** cambia a pagar adelantado, **entonces** pierde el beneficio restante — las cuotas del nuevo plan no lo tienen.
- **Dado** ese mismo alumno, **cuando** más adelante vuelve a elegir pagar mensual, **entonces** tampoco recupera el beneficio — se evaluó una sola vez, en su primera elección de forma de pago.
- **Dado** el Administrativo o el Director, **cuando** consultan el desglose de una cuota puntual, **entonces** ven cada concepto que compone el precio (base, becas, promociones, descuentos, recargo) con su nombre y quién o qué lo aplicó, no solo el total final.
- **Dado** un alumno, **cuando** consulta el desglose de sus propias cuotas, **entonces** ve la misma información que vería el Administrativo sobre esa cuota puntual.
- **Dado** un alumno con una cuota vencida sin pagar en cualquiera de sus carreras o cursos, **cuando** intenta darse de alta en algo nuevo (sea lo que sea, relacionado o no con la deuda), **entonces** se rechaza hasta que pague o el Director condone lo que debe.
- **Dado** un alumno con una cuota vencida hace muy poco (todavía dentro de los días de gracia), **cuando** intenta darse de alta en algo nuevo, **entonces** se le permite — el bloqueo es para deuda ya vencida de verdad, no para cualquier cuota sin pagar todavía.
- **Dado** un pago único que cubrió varias cuotas con descuentos distintos entre sí, **cuando** se consulta el detalle de ese pago, **entonces** se ve cada cuota por separado con su propio descuento (o la ausencia de él), no solo el total cobrado.
- **Dado** un alumno que perdió cupo de una promoción por cambiar de plan, **cuando** el Administrativo revisa su ficha o el reporte correspondiente, **entonces** puede ver exactamente cuánto beneficio le quedó sin usar y cuándo se cortó.

### Tabla de referencia — situaciones del modelo de promociones y deuda

| # | Situación | Qué pasa |
|---|---|---|
| 1 | El Director abre una promoción del 1 al 7 de marzo con 10% en las primeras 3 cuotas | Cualquier alumno que se matricule en esa semana califica, aunque elija su forma de pago después. |
| 2 | Alumno se matricula el 3 de marzo pero elige su plan de pago recién el 9 de marzo (fuera de la ventana) | Igual califica — lo que cuenta es la fecha de matriculación, no la de elección del plan. |
| 3 | Alumno se matricula el 10 de marzo (fuera de la ventana) | No califica. Sin error, simplemente sin beneficio. |
| 4 | Dos promociones vigentes al mismo tiempo sobre la misma carrera | El alumno solo califica para una — nunca se combinan. |
| 5 | Cuotas 1, 2 y 3 de un alumno calificado | Nacen con el descuento. |
| 6 | Cuota 4 en adelante | Nace sin descuento — se agotó el cupo de 3. |
| 7 | Matrícula del mismo alumno (beneficio sin tope de cantidad) | Nace con su descuento, sin límite de cuántas matrículas se benefician. |
| 8 | Alumno paga matrícula + primeras 3 cuotas de una sola vez (plan adelantado) en vez de mes a mes | Mismo resultado que pagando mes a mes: cada cuota nace con su descuento individual: el pago único solo las junta al cobrar. |
| 9 | Alumno cambia de plan (ej. de mensual a adelantado) con cuotas de descuento todavía sin usar | Pierde el beneficio restante — las cuotas del plan nuevo no lo tienen. |
| 10 | Ese mismo alumno vuelve más adelante a su forma de pago original | No recupera el beneficio — se evaluó una sola vez, en la primera elección de plan. |
| 11 | Alumno de un curso corto (no carrera) | Nunca puede "perder" el beneficio por cambio de plan — su plan es único e inmutable desde el alta. |
| 12 | El Director cierra la promoción antes de tiempo | Nadie que elija su plan después del cierre califica; quien ya calificó antes no pierde nada. |
| 13 | Un cobro puntual (examen, recursada, título) | Nunca lleva descuento de promoción — las promociones solo tocan cuotas y matrícula. |
| 14 | Alumno con una beca otorgada a mano además de calificar para una promoción | Las dos conviven como ajustes independientes sobre la misma cuota, sin pisarse. |
| 15 | Alumno dado de baja por falta de pago que se reincorpora dentro de la ventana de una promoción vigente | Puede volver a calificar — es un enrollment nuevo, no arrastra nada del ciclo anterior (pero antes de reincorporarse, tiene que resolver la deuda vieja — ver situación 17). |
| 16 | Administrativo revisa el desglose de un pago semestral con cuotas mixtas (algunas con descuento, otras no) | Ve cada cuota por separado con su propio detalle, no un total sin explicar. |
| 17 | Alumno con deuda vencida en la carrera A intenta anotarse en el curso B (sin relación con la deuda) | Se rechaza — la deuda en cualquier lado bloquea cualquier alta nueva, hasta que se resuelva. |
| 18 | Alumno paga la deuda de la carrera A | Ya puede anotarse en el curso B — el bloqueo se levanta apenas se resuelve la deuda, sin importar dónde estaba. |
| 19 | Alumno cambia de plan y pierde cupo de una promoción | Queda visible en su ficha y en un reporte general — cuánto le quedó sin usar y cuándo se cortó. |

## Fuera de alcance

[[#Índice|↑ Volver al índice]]

- Integración real y activa con ARCA (WSFE/RG 5824) — se deja preparado el modelo y el punto de extensión (adapter), pero no se conecta de verdad hasta confirmar con el contable si el comprobante va por cuota o agrupado por pago.
- Bloqueo real de acceso/inscripción por estar suspendido — se define el campo y se calcula, pero el alcance exacto de "qué bloquea la suspensión" queda para una iteración siguiente (mismo criterio que la spec anterior dejó `PaymentStanding` sin cablear a ningún bloqueo).
- Control de acceso real de las suscripciones (qué pantallas/contenidos desbloquea cada tier) — se modela el catálogo (`SubscriptionTier` + cursos que desbloquea) pero la verificación de acceso en el resto del sistema es una feature aparte.
- Recargo por mora compuesto (recargo sobre recargo en meses sucesivos) — hoy es simple, un % una sola vez.
- Notificaciones (aviso de vencimiento, de suspensión, de baja) — sin infraestructura de notificaciones todavía, mismo criterio que las specs anteriores.
- Dashboard como pantalla — esta spec expone los datos (endpoints de reporting), no diseña la UI del dashboard del Director.
- **Reembolsos en efectivo** (devolver dinero real ya cobrado, ej. cobro duplicado o error de carga) — **no es lo mismo que el saldo a favor del punto 16**: el saldo a favor cubre el caso específico de "pagó adelantado y se dio de baja", y se resuelve como crédito interno utilizable a futuro, nunca como plata de vuelta. Un reembolso real de dinero sigue sin diseñarse en esta fase.
- Refinanciar o condonar automáticamente los meses en que un alumno estuvo suspendido, si siguió yendo a clase — queda como punto de extensión (un evento que hoy no tiene ningún efecto conectado), no como una feature terminada — depende de una definición de política institucional que todavía no está confirmada (ver pregunta abierta 6).
- **Planes de refinanciación de deuda vencida** (que un alumno moroso con varias cuotas atrasadas pacte pagarlas en cuotas nuevas, posiblemente con condiciones distintas al plan original) — no se diseña en esta fase, es una decisión de política institucional (¿cuántas cuotas admite, lleva interés propio, quién lo autoriza?) que no está confirmada. Ver pregunta abierta 8.
- Diferir la mora al primer día hábil cuando el vencimiento cae en fin de semana o feriado — se decidió no hacerlo por ahora (ver regla de negocio correspondiente y pregunta abierta 7).

## Preguntas abiertas

[[#Índice|↑ Volver al índice]]

1. **ARCA — ¿un comprobante por cuota o uno agrupado por pago?** La RG 5824/2026 dice "por cada cuota, matrícula y servicio adicional cobrado" — hay que confirmar con el contable si un pago que salda 6 cuotas de una debe emitir 6 comprobantes o 1. El modelo ya soporta cualquiera de las dos respuestas sin cambios (ver spec técnica).
2. **Alcance exacto de la suspensión** — ¿bloquea inscripción a nuevas comisiones, acceso a contenido de cursado, ambas, u otra cosa? Se deja el campo y el cálculo, sin cablear el bloqueo todavía.
3. **Tiers de suscripción** — `Standard`/`Premium` son nombres provisorios sin reglas de acceso definidas; se modela el catálogo abierto para poder cargarlos y ajustarlos sin migración.
4. **Valores concretos de "un mes de mora" y "dos meses de mora"** — se diseñó con 30 y 60 días corridos desde el vencimiento original como valores de partida razonables (configurables, editables sin redeploy), pero no fueron confirmados explícitamente por el dueño del producto — a validar antes de poner el sweep en producción.
5. **Reembolsos** — ¿hace falta poder revertir un pago ya confirmado con devolución real de dinero (más allá del saldo a favor del punto 16, que ya está resuelto)? Si sí, ¿quién lo autoriza? No definido, no se implementa en esta fase (ver "Fuera de alcance").
6. **Política de suspensión y meses "hueco"** (hallazgo de la auditoría externa) — si un alumno suspendido por falta de pago sigue yendo a clase durante la suspensión, ¿esos meses se le cobran igual cuando se pone al día, se le condonan, o se refinancian prorrateados en los meses siguientes? Depende de si la institución permite que un suspendido siga cursando o no — no confirmado, se deja el punto de extensión técnico listo pero sin resolver la regla de negocio.
7. **¿La mora debería diferirse cuando el vencimiento cae en fin de semana o feriado?** (hallazgo de la segunda auditoría) — se decidió que no por ahora, entre otras cosas porque implementarlo bien exigiría un calendario de feriados argentino real, que hoy no existe en el sistema y sería una pieza nueva no pedida. Si el negocio lo considera importante, es una mejora chica a futuro una vez que exista ese calendario.
8. **¿Hace falta un plan de refinanciación formal para deuda vencida** (varias cuotas atrasadas que un alumno moroso pacta pagar en cuotas nuevas)? No pedido explícitamente todavía — si se confirma que hace falta, el modelo ya tiene las piezas para soportarlo sin rediseño (cancelar lo vencido con auditoría + generar cuotas ad-hoc nuevas por lo pactado).
9. **¿En qué momento exacto empieza a bloquear la deuda una nueva alta — apenas vence (`OVERDUE`, un día de atraso) o recién cuando ya es sostenida (`SUSPENDED`, un mes de atraso)?** Se implementó con el umbral más literal ("vencida" = `OVERDUE`), pero es más estricto de lo que quizás se quiera en la práctica — un alumno con un día de atraso en una cuota de una carrera ya no podría anotarse en un curso corto sin relación. A confirmar antes de producción.
10. **¿Hace falta poder consultar "todo lo que hizo tal Administrativo/Director en el sistema", cruzando becas, descuentos, promociones cerradas, pagos registrados, etc. en una sola vista?** Hoy cada acción queda auditada (quién, cuándo) pero repartida en su propia tabla — reconstruir el estado de una cuota puntual ya funciona bien así, pero una auditoría transversal *por persona* requeriría una pieza nueva (un log centralizado). No se construye sin confirmar que es un caso de uso real pedido, no solo una posibilidad — ver spec técnica, decisiones 68-69.
