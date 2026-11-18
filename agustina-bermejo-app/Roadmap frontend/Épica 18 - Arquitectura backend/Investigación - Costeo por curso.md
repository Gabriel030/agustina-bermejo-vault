---
proyecto: agustina-bermejo-app
tipo: investigación
estado: propuesta, pendiente de respuestas de Gabriel
fecha: 2026-10-12
relacionado: "[[Fase V2-05 - Pasarela multi-proveedor y pago único de cursos]] (P2), [[Resumen de facturación]], [[Investigación - Tratamiento fiscal de facturación (Argentina)]]"
---

# Investigación — Costeo por curso (cobro único, devengamiento y autosuficiencia)

**Pedido (Gabriel, 12-oct):** si se cobra un curso de una vez (30 alumnos que pagaron el total), poder identificar que esa plata corresponde a los próximos 4 meses de ese curso; imputar el pago mensual del docente al centro de costos de cursos y, en particular, a lo cobrado por ese curso, para controlar que cada curso sea autosuficiente. Más adelante habrá una fase de horas docentes para liquidar sueldos.

**Decisiones de partida:** D-361 (pago único por curso, elegido por la institución), D-362 (cuotas del medio de pago, financiación absorbida por el instituto), D-309 y D-236 (el pago adelantado no se devuelve en la baja), P2 de V2-05 aprobada (una factura `COURSE_SINGLE_PAYMENT` con un renglón por mes y `charge_key` por período).

> Esto es investigación orientativa, no asesoramiento contable ni impositivo. Todo lo marcado **[contador]** lo tiene que validar el estudio contable del instituto antes de implementarse.

---

## Resumen en una pantalla

| Pregunta | Respuesta corta |
|---|---|
| ¿La plata cobrada al inicio es "ingreso" del mes del cobro? | **Contablemente no.** Es un **pasivo** ("ingresos cobrados por adelantado" o "anticipos de clientes"): el instituto todavía le debe 4 meses de clase al alumno. Se convierte en ingreso **mes a mes** a medida que se dicta el curso (devengamiento). En **caja** sí entra toda el día del cobro. |
| ¿Pagar al docente cada mes "con lo recaudado al inicio" es correcto? | **Sí, conceptualmente es exactamente eso.** Cada mes se devenga ¼ del ingreso y se devenga el costo del docente de ese mes; el margen del mes es la diferencia. La caja cobrada al inicio "financia" los pagos mensuales; no hace falta una cuenta bancaria separada, pero sí conviene ver cuánto de la caja ya está comprometido. |
| ¿Y si el alumno abandona? | Con D-309 no se devuelve nada. Si hay **baja registrada**, la obligación de dar clase se extingue y el saldo diferido de ese alumno pasa a ingreso **en el mes de la baja**. Si deja de venir sin baja, se sigue devengando normal (podría volver). |
| ¿Hay que cambiar la lógica contable del sistema? | **No hay que convertir el sistema en contabilidad general.** La facturación fiscal (`billing`) queda igual. Hace falta un **módulo de gestión ("costing")** que: (1) sepa a qué curso y edición pertenece cada renglón, (2) arme el plan de devengamiento (sale casi gratis de "un renglón por mes"), (3) reciba costos imputados a curso + edición + mes, y (4) muestre el resultado por curso en dos vistas: devengado y caja. Exporta al contador; no lleva libro diario. |
| ¿Impacto fiscal? | La factura se emite **al cobrar** (RG 1415: lo que ocurra primero, fin de la prestación o cobro). Si el curso está gravado en IVA, el IVA del total **se paga en el mes del cobro**, aunque el ingreso contable se reparta en 4 meses: hay que reservarlo en la caja. Ganancias (si la entidad tributa en tercera categoría) sigue lo devengado. **[contador]** |

---

## 1. Percibido vs. devengado

### 1.1 Los dos criterios

| Criterio | Qué mira | Cuándo es ingreso un curso de 4 meses cobrado en marzo | Para qué sirve |
|---|---|---|---|
| **Percibido (caja)** | Cuándo entra y sale el dinero | Todo en marzo | Liquidez: ¿me alcanza la plata para pagar? |
| **Devengado** | Cuándo nace el derecho o la obligación por haber prestado el servicio | ¼ en marzo, ¼ en abril, ¼ en mayo, ¼ en junio | Resultado: ¿el curso gana o pierde plata en cada período? |

Las normas contables profesionales argentinas y las NIIF usan **devengado** para el resultado. El percibido sirve para el flujo de fondos, que es otro estado distinto.

### 1.2 Norma aplicable hoy en Argentina

- **RT 54 de la FACPCE ("Norma Unificada Argentina de Contabilidad")**, con sus modificaciones (RT 56, y el texto ordenado RT 59 adoptado por el CPCE de CABA), es la norma vigente para los estados contables de ejercicios iniciados desde 2024/2025 según la jurisdicción. Unifica y **reemplaza** a las RT 16, 17, 41 y demás normas anteriores. Por eso, la referencia correcta hoy no es "RT 16/17" sino la RT 54. [1][2][3]
- La RT 54 define el **pasivo** como la obligación de entregar activos **o prestar servicios** a terceros por hechos ya ocurridos, e incluye entre los pasivos ciertos la **obligación de prestar servicios** (pasivo "en especie"). Un cobro anticipado por clases todavía no dictadas encaja ahí. [4]
- Para servicios prestados a lo largo del tiempo, la RT 54 contempla medir el ingreso según el **grado de avance** de la prestación. [3]
- No pudimos leer el texto oficial del capítulo de ingresos de la RT 54 (los PDF disponibles no se pudieron extraer). La lógica coincide con NIIF 15 y con la práctica de otros países (España, Colombia), pero **la redacción exacta y la cuenta a usar las confirma el contador**. **[contador]**

### 1.3 NIIF 15 como referencia (lo que hace "el estándar internacional")

| Concepto NIIF 15 | Aplicado al curso |
|---|---|
| **Pasivo por contrato** (contract liability) | Al cobrar los 405.860 del alumno antes de dar las clases, se reconoce un pasivo por la obligación de prestar el servicio. [5][6] |
| **Obligación de desempeño satisfecha a lo largo del tiempo** | El alumno recibe y consume el beneficio de las clases a medida que se dictan → el ingreso se reconoce durante los 4 meses. [7] |
| **Medida del avance** | Lo más simple y defendible para un curso mensual: **tiempo transcurrido (mes calendario)**. Alternativas: clases dictadas sobre clases totales, horas dictadas. |
| **Derechos no ejercidos ("breakage", B44–B47)** | Pago no reembolsable y el cliente no usa todos sus derechos. Si la entidad espera que parte no se use, ese importe se reconoce en proporción al patrón de uso; si no lo espera, se reconoce cuando la probabilidad de que el cliente ejerza sus derechos es remota. [5][6] |

### 1.4 Qué pasa con el alumno que abandona (D-309, D-236, r2-03-q1)

El pago adelantado **no se devuelve**. Hay dos situaciones distintas:

| Situación | Obligación del instituto | Tratamiento recomendado |
|---|---|---|
| **Baja registrada** (el alumno pide la baja, o baja por mora) | Se extingue: ya no hay que darle clases | El saldo todavía diferido de ese alumno (meses no dictados) se reconoce como ingreso **en el mes de la baja**. Contablemente es la regla de "probabilidad remota" de NIIF 15 llevada al caso más claro: la obligación desapareció. |
| **Deja de venir sin baja** | Sigue existiendo: puede volver | Se sigue devengando normal, mes a mes, hasta el final del curso. No hace falta estimar deserción. |

Para la gestión del curso **el margen total no cambia**: la plata ya estaba cobrada y el docente cuesta lo mismo con 30 o con 27 alumnos. Lo único que cambia es **en qué mes** aparece el ingreso. **[contador]**: confirmar que la cuenta del ingreso por baja sea la misma de ingresos por cursos o una separada ("ingresos por bajas sin reintegro").

### 1.5 Respuesta a "¿le pago al docente con lo recaudado al inicio?"

Sí. La plata cobrada en marzo queda como pasivo (lo que el instituto "le debe" a los alumnos en clases). Cada mes:

1. se dicta el curso → un cuarto del pasivo pasa a ingreso;
2. se devenga el sueldo del docente de ese mes → costo;
3. a principios del mes siguiente se paga el sueldo con la caja que entró en marzo.

Lo que el sistema tiene que mostrar es que la caja cobrada al inicio **no es toda libre**: una parte ya está comprometida con los sueldos de los meses que faltan y, si corresponde, con el IVA. Ver el ejemplo de la sección 4.

---

## 2. Aspectos fiscales (orientativos)

Ya hay una investigación fiscal más amplia: [[Investigación - Tratamiento fiscal de facturación (Argentina)]]. Acá solo lo que toca al cobro anticipado y al costeo.

| Tema | Qué dice la norma o la práctica | Impacto en el diseño | Certeza |
|---|---|---|---|
| **Momento de emisión de la factura** | En servicios, la factura se emite cuando **termina la prestación o se percibe el precio, total o parcialmente, lo que ocurra primero** (RG 1415). Con cobro anticipado: **al cobrar**. [8] | La factura única de V2-05 (P2) por el total, emitida al cobrar, es correcta. Los renglones por mes son un detalle de la factura; no cambian el momento. | Norma citada |
| **IVA: cuándo nace el débito** | Art. 5 de la Ley de IVA: en servicios, al terminar la prestación o al percibir el precio, lo anterior. [8] | Si el curso está gravado, **todo el IVA del curso se declara el mes del cobro**, aunque el ingreso contable se reparta en 4 meses. La vista de caja tiene que restarlo. | Norma citada |
| **IVA: enseñanza exenta vs. cursos libres** | Exentos los servicios de establecimientos privados **incorporados a los planes de enseñanza oficial** (art. 7 inc. h ap. 3). Los cursos libres con programa propio, en principio, **gravados al 21 %**. [8][9] | Las carreras incorporadas probablemente exentas y los cursos probablemente gravados. El costeo tiene que trabajar con el **ingreso neto de IVA** cuando el curso está gravado. | Norma citada; el encuadre del instituto **[contador]** |
| **Condición del instituto** | Exento → Factura C; responsable inscripto (RI) → Factura B a consumidores finales, renglón exento y gravado por separado. [8] | Define si las comisiones de la pasarela (que llevan IVA) generan **crédito fiscal** (RI: el costo es el neto) o son costo completo (exento). | **[contador]** |
| **RG 5866/2026** | Habilita a ciertas instituciones educativas privadas un **comprobante de liquidación electrónica mensual** por alumno. [8] | Si el instituto la usa, hay que ver cómo convive con la factura única del curso. | Incierto **[contador]** |
| **Ganancias** | Para rentas de empresa (tercera categoría) la ley aplica el criterio de **lo devengado**. [10] | Un curso que cruza el cierre del ejercicio reparte su ingreso entre dos ejercicios. Si el instituto es una **asociación civil o fundación exenta**, no aplica. El sistema solo tiene que poder dar el devengado por mes. | Norma general; encuadre **[contador]** |
| **Ingresos Brutos** | Exención de IIBB en CABA para establecimientos **incorporados** a la enseñanza oficial (Código Fiscal, art. 295 inc. 4, según AGIP Res. 136/2022), con inscripción obligatoria igual. Los cursos libres, en principio, no entrarían. [11] | Si los cursos pagan IIBB, la alícuota es un **costo directo** del curso (porcentaje del ingreso). Configurable, no fijo en código. | Interpretación **[contador]** |
| **Retenciones de la pasarela** | Desde septiembre de 2024 se eliminaron las retenciones de **IVA y Ganancias** sobre cobros electrónicos (Res. MECON 780/2024, RG 5554/2024). Quedan las de **IIBB** (SIRTAC en tarjetas, SIRCUPA en billeteras, padrón COMARB, hasta 5 %). [12][13] | Las retenciones de IIBB son **pagos a cuenta** del impuesto, no un costo del curso (salvo que el instituto esté exento y queden saldos a favor que no recupera). Guardarlas en el pago para conciliar, **no** imputarlas como costo por defecto. | Fuentes periodísticas 2024–2025; verificar en el panel del proveedor |
| **Costo de las cuotas "sin interés"** | Lo descuenta el proveedor del cobro (D-362). En la práctica contable se registra como gasto (comercial o financiero). | Para la gestión es **costo directo del curso**. La cuenta contable la elige el contador. | Práctica habitual **[contador]** |
| **Docente** | En relación de dependencia el costo real es **bruto + contribuciones patronales + SAC y vacaciones proporcionales**; si factura como monotributista, el costo es la factura. | El costo a imputar al curso es el **costo total para el instituto**, no el neto que cobra el docente. | **[contador]**, porcentajes de cargas configurables |

---

## 3. Costeo por curso y por edición

### 3.1 Centros de costo

Un **centro de costo** es una etiqueta de análisis (no una cuenta contable) que dice "a qué parte del negocio pertenece este ingreso o este gasto". Los ERP lo resuelven con **dimensiones analíticas** separadas del plan de cuentas:

- **Odoo** usa *planes analíticos* (por ejemplo, "Departamento" y "Proyecto") con *cuentas analíticas* (cada curso). Cada renglón de factura de venta o de proveedor lleva una **distribución analítica** en porcentajes y puede tener *modelos de distribución* que la completan solos. [14]
- Para el cobro anticipado, Odoo pone **fecha de inicio y fin en el renglón**, manda el importe a una cuenta de **ingresos diferidos** (pasivo corriente) y genera asientos mensuales que lo pasan a ingresos; el cálculo puede ser por meses, meses completos o días. Ejemplo de la documentación: 1.200 diferidos en 12 meses → a fin de agosto 800 reconocidos y 400 en diferidos. [15] Con analítica en el modelo de diferimiento, cada asiento mensual cae en el curso correcto. [16]

Jerarquía propuesta (solo la parte de cursos por ahora):

| Nivel | Ejemplo | Para qué |
|---|---|---|
| Unidad de negocio | Cursos | Separar cursos de carreras |
| Curso | "Maquillaje profesional" | Comparar cursos entre sí |
| **Edición (cohorte)** | "Maquillaje profesional — marzo a junio 2027" | **La unidad que tiene que ser autosuficiente**: tiene sus alumnos, su cobro, su docente y su calendario |
| Mes | 2027-04 | Margen mensual y acumulado |

### 3.2 Qué costos se imputan y cómo

| Tipo | Ejemplos | Cómo se imputa a la edición | Mes |
|---|---|---|---|
| **Directo docente** | Sueldo o factura del docente, cargas, SAC proporcional | Hoy: costo mensual fijo cargado por edición. Futuro: **horas registradas × tarifa** (fase de horas) | Mes en que se dictó |
| **Directo de cobro** | Comisión del proveedor, costo financiero de cuotas sin interés | Automático desde el pago (V2-05, `GatewaySettlement`): cada pago va a la edición de la factura que pagó | **Recomendado:** prorrateado en los meses del curso, igual que el ingreso (así el margen mensual no se distorsiona). En caja: el día del cobro |
| **Directo de materiales** | Kits, insumos, apuntes | Carga manual por edición | Mes de entrega |
| **Impuestos sobre ingresos** | IIBB si corresponde | % configurable del ingreso devengado | Igual que el ingreso |
| **Indirectos (opcional, fase posterior)** | Alquiler, administración, marketing, plataforma | Prorrateo con una base: alumno-mes, horas de aula o ingreso | Mes |

**Contribución vs. margen:** el reporte muestra primero la **contribución marginal** (ingreso − costos directos). Si es negativa, el curso no se sostiene ni siquiera sin cargarle estructura. El prorrateo de indirectos es opcional y siempre discutible; conviene agregarlo después, con la base elegida explícitamente.

### 3.3 Reporte de autosuficiencia (por edición)

| Vista | Columnas por mes | Pregunta que responde |
|---|---|---|
| **Devengado (resultado)** | Ingreso devengado · costos directos por tipo · contribución del mes · contribución acumulada · pasivo diferido pendiente | ¿El curso gana plata? ¿En qué mes empieza a ganar? |
| **Caja** | Cobrado neto (bruto − comisión − financiación, según fecha de liberación) · pagado (docente, materiales, IVA) · saldo de caja del curso · compromisos pendientes · **caja libre** = saldo − compromisos pendientes | ¿Puedo usar esta plata para otra cosa o ya está comprometida? |
| **Semáforo** | Contribución acumulada proyectada al cierre ≥ 0 | ¿La edición es autosuficiente? |

---

## 4. Ejemplo numérico

**Supuestos** (ilustrativos, no tasas reales):

- Curso de 4 meses, marzo a junio, precio 405.860, **30 alumnos**, pago único → bruto **12.175.800**.
- Medio de pago: 10 alumnos en 1 cuota, 10 en 6 cuotas y 10 en 12 cuotas sin interés. Comisión 6 %; costo de financiación 19 % (6 cuotas) y 32 % (12 cuotas). Son del orden de las cifras publicadas por terceros para Mercado Pago (V2-05, investigación de proveedores).
- Docente: **costo total para el instituto 1.600.000/mes** (por ejemplo, 1.200.000 bruto + cargas y SAC proporcional), se paga a mes vencido.
- Materiales: 15.000 por alumno = 450.000, entregados en marzo.
- Curso **exento de IVA** (luego se ve el caso gravado). Sin IIBB ni indirectos.

**Costo de cobro:**

| Grupo | Bruto | Comisión 6 % | Financiación | Neto |
|---|---|---|---|---|
| 10 × 1 cuota | 4.058.600 | 243.516 | 0 | 3.815.084 |
| 10 × 6 cuotas | 4.058.600 | 243.516 | 771.134 | 3.043.950 |
| 10 × 12 cuotas | 4.058.600 | 243.516 | 1.298.752 | 2.516.332 |
| **Total** | **12.175.800** | **730.548** | **2.069.886** | **9.375.366** |

Costo de cobro total 2.800.434 (23 % del bruto), prorrateado: **700.108,50 por mes**.

### 4.1 Vista devengada

| Mes | Ingreso devengado | Costo de cobro | Docente | Materiales | Contribución del mes | Acumulada | Pasivo diferido al cierre |
|---|---|---|---|---|---|---|---|
| Marzo | 3.043.950 | 700.108,50 | 1.600.000 | 450.000 | 293.841,50 | 293.841,50 | 9.131.850 |
| Abril | 3.043.950 | 700.108,50 | 1.600.000 | 0 | 743.841,50 | 1.037.683,00 | 6.087.900 |
| Mayo | 3.043.950 | 700.108,50 | 1.600.000 | 0 | 743.841,50 | 1.781.524,50 | 3.043.950 |
| Junio | 3.043.950 | 700.108,50 | 1.600.000 | 0 | 743.841,50 | **2.525.366,00** | 0 |
| **Total** | **12.175.800** | **2.800.434** | **6.400.000** | **450.000** | **2.525.366** | | |

Margen sobre bruto: 20,7 %. **La edición es autosuficiente.** Punto de equilibrio con estos costos: el costo fijo es el docente (6.400.000); cada alumno aporta ~312.512 neto de pasarela (9.375.366 / 30) menos 15.000 de materiales = ~297.512 → hacen falta **22 alumnos**.

### 4.2 Vista de caja

| Momento | Entra | Sale | Saldo de caja del curso | Compromisos pendientes | Caja libre |
|---|---|---|---|---|---|
| Marzo (cobro y materiales) | 9.375.366 | 450.000 | 8.925.366 | 6.400.000 (4 sueldos) | 2.525.366 |
| Abril (paga sueldo de marzo) | | 1.600.000 | 7.325.366 | 4.800.000 | 2.525.366 |
| Mayo (paga abril) | | 1.600.000 | 5.725.366 | 3.200.000 | 2.525.366 |
| Junio (paga mayo) | | 1.600.000 | 4.125.366 | 1.600.000 | 2.525.366 |
| Julio (paga junio) | | 1.600.000 | 2.525.366 | 0 | 2.525.366 |

Supuesto simplificador: el neto se libera en marzo. Si el proveedor libera a N días, el ingreso de caja se corre a la fecha de liberación (`moneyReleaseDate` de V2-05).

**Lectura:** en marzo hay 8,9 M en caja, pero solo 2,5 M son "libres". Usar más que eso deja al curso sin fondos para pagar al docente en junio.

### 4.3 Variante: 3 alumnos se dan de baja el 15 de abril

| Mes | Devengado normal | Reconocido por baja (D-309) | Ingreso del mes |
|---|---|---|---|
| Marzo | 3.043.950 | 0 | 3.043.950 |
| Abril | 3.043.950 | 3 × 2 meses × 101.465 = 608.790 | 3.652.740 |
| Mayo | 27 × 101.465 = 2.739.555 | 0 | 2.739.555 |
| Junio | 2.739.555 | 0 | 2.739.555 |
| **Total** | | | **12.175.800** |

El total y la contribución final (2.525.366) no cambian. Solo se adelanta el ingreso de los meses que no se van a dictar a esos 3 alumnos.

### 4.4 Variante: curso gravado en IVA (instituto responsable inscripto)

- Ingreso neto de IVA: 12.175.800 / 1,21 = **10.062.644,63**; IVA débito **2.113.155,37**, que se **paga con la declaración del mes del cobro** (abril, por marzo).
- Si la comisión y la financiación incluyen IVA y el instituto lo computa como crédito fiscal: 2.800.434 × 21/121 = 486.025,74 menos de costo.
- Contribución total: 2.525.366 − 2.113.155,37 + 486.025,74 = **898.236,37** (7,4 % del bruto), contra 2,5 M exento. Con este IVA el equilibrio sube a ~27 alumnos.
- **Conclusión:** el encuadre de IVA de los cursos puede decidir si un curso es autosuficiente. Es la primera pregunta para el contador.

---

## 5. Propuesta para el sistema (alto nivel, sin código)

### 5.1 Principio rector

**Separar la facturación fiscal de la contabilidad de gestión.** `billing` sigue siendo la verdad de lo facturado y cobrado (inmutable, D-036). Un módulo nuevo **`costing`** (contabilidad de gestión) **lee** esos hechos por eventos y arma sus propias proyecciones: devengamiento, costos imputados y resultado por edición. `billing` no se entera de que existe `costing`.

- Capa Modulith: `costing` va **arriba de `billing`** (depende de `billing.events`, `billing.api` y `academicstructure.api`), y abajo de los módulos de aviso. Nadie inferior depende de él.
- **Por qué no `billing.reporting`:** el tablero de facturación mide facturación y cobranza (bruto, morosidad). El costeo mezcla costos que no son de facturación (sueldos, materiales, horas). Meterlo en billing lo acopla a la futura liquidación de sueldos y viola el límite que acabamos de construir en V2-03.

### 5.2 Datos a guardar

| Dato | Dónde | Detalle |
|---|---|---|
| **Edición del curso** | `CourseEnrollment` → edición; y copia inmutable en el renglón de la factura (o en la proyección de `costing` al emitirse) | Hoy `CourseEnrollment` apunta a `Course` (que tiene `term`, `durationMonths`, ventana de inscripción) y existe `AcademicOfferingCycle` (curso + término). **Hay que decidir qué es "una edición"** (pregunta Q2). El evento `InvoiceIssuedEvent` tiene que llevar el id de edición para que `costing` no tenga que consultarlo. |
| **Plan de devengamiento** | `costing`: una fila por renglón de factura y mes (`editionId, invoiceLineId, serviceMonth, amount`) | Sale directo de la P2: cada renglón ya es un mes del curso con su `charge_key` por período. Para cursos mensuales (D-361 "pago mensual") es el mismo modelo, por eso el reporte sirve para ambas modalidades. |
| **Reconocimientos** | `costing`: movimientos **append-only** por mes (`SCHEDULED`, `WITHDRAWAL_ACCELERATED` por baja D-309, `CREDIT_NOTE_REVERSAL` si una NC anula un renglón) | Mismo estilo que la cuenta corriente: nada se edita, una corrección es otro movimiento. Un job mensual reconoce el mes; la baja reconoce lo pendiente en ese momento. |
| **Neto de la pasarela** | Ya lo guarda V2-05 (`GatewaySettlement`: bruto, comisión, financiación, neto, fecha de liberación, `REPORTED/ESTIMATED`) | `costing` lo asigna a la edición por la factura que ese pago saldó (factura completa, D-136, así que el reparto es directo). Si el neto informado difiere del estimado, se registra un ajuste. |
| **Costos imputados** | `costing`: `CostEntry(editionId, category, serviceMonth, amount, accrualDate, paymentDate, source, sourceReference)` | Categorías: `TEACHING, PAYMENT_PROCESSING, INSTALLMENT_FINANCING, MATERIALS, TURNOVER_TAX, OTHER_DIRECT, INDIRECT`. `source`: `MANUAL`, `RECURRING_TEMPLATE` (docente X por mes), `GATEWAY_SETTLEMENT`, `TEACHING_HOURS` (fase futura). Montos `NonNegativeMoney`; correcciones como movimiento compensatorio. |
| **Costo recurrente** | `costing`: plantilla por edición ("docente 1.600.000 por mes, marzo a junio") que genera un `CostEntry` por mes | Puente hasta la fase de horas docentes. |
| **Cierre de mes** | `costing`: mes cerrado por edición o global | Después del cierre, solo ajustes con fecha del mes abierto. Así el reporte que vio el contador no cambia. |
| **Parámetros** | Configuración versionada (mismo circuito propone/aprueba, D-095) | Tratamiento de IVA por curso (exento/gravado), alícuota de IIBB, % de cargas sociales, base de prorrateo de indirectos. |

### 5.3 Salidas

1. **Pantalla "Resultado por curso"**: lista de ediciones con semáforo de autosuficiencia, contribución acumulada y caja libre; detalle por mes con las dos vistas (devengado y caja) y "Ver como tabla" (estándar de gráficos con Recharts). Pasa por `vidrio-liquido-mockup` + `ux-advisor` antes de codificarse.
2. **Exportación mensual para el estudio contable** (CSV/XLSX): devengado por edición y mes, pasivo diferido al cierre, costos imputados por categoría, cobros netos y retenciones informadas. El estudio hace los asientos en su sistema.

### 5.4 Qué NO hacer

- **No** llevar libro diario, plan de cuentas, asientos de partida doble ni balances: eso es del estudio contable.
- **No** liquidar sueldos (recibos, F.931, aportes): eso es de un sistema de sueldos o del estudio. El sistema solo **imputa el costo** al curso.
- **No** tocar la factura ni la cuenta corriente para reflejar el devengamiento: lo emitido es inmutable (D-036) y el devengamiento es una proyección.
- **No** tratar las retenciones de IIBB como costo del curso por defecto.
- **No** estimar deserción para reconocer ingresos por adelantado: solo la baja registrada adelanta el reconocimiento.
- **No** mezclar el prorrateo de indirectos en la primera versión: primero contribución con costos directos.

### 5.5 Conexión con la fase de horas docentes

`CourseSubjectSectionInstructor` ya tiene `hoursPerWeek`, `startAt` y `endAt` por docente y comisión. La fase de horas agregaría el **registro de horas dictadas** (por docente, comisión y fecha) y la **tarifa** del docente. `costing` recibiría un evento `TeachingHoursApproved(instructorId, editionId, month, hours, cost)` y crearía un `CostEntry` con `source = TEACHING_HOURS`, que **reemplaza** al costo recurrente de la plantilla para esa edición y mes. Para que el reemplazo sea limpio, la plantilla y las horas no pueden convivir en el mismo mes (Policy). La liquidación del sueldo en sí sigue afuera; el sistema le pasa al liquidador las horas aprobadas.

---

## 6. Preguntas para Gabriel

| # | Pregunta | Opciones | Recomendada |
|---|---|---|---|
| Q1 | ¿Forma jurídica y condición fiscal del instituto (SA/SRL/asociación civil; RI/exento/monotributo)? ¿Los cursos están gravados en IVA e IIBB? | Respuesta del contador | **Preguntarle al contador antes de V2-05a**: cambia el margen (ver 4.4) y la letra de la factura. |
| Q2 | ¿Qué es "una edición" de un curso? | (A) cada edición es un `Course` nuevo · (B) el mismo `Course` con un `AcademicOfferingCycle` por período · (C) un concepto nuevo `CourseEdition` | **(B)**: ya existe curso + término; `CourseEnrollment` pasa a referenciar la edición. Confirmar con el código de V2-04/V2-05 antes de decidir. |
| Q3 | ¿Cómo se mide el avance del curso? | (A) mes calendario completo (un renglón = un mes) · (B) días · (C) clases dictadas | **(A)**: coincide con P2 y es lo que acepta la práctica; si un curso arranca el 15, se define el primer mes como mes 1. |
| Q4 | Baja sin devolución: ¿cuándo se reconoce el ingreso restante? | (A) en el mes de la baja · (B) se sigue devengando hasta el final del curso | **(A)**: la obligación se extingue con la baja. **[contador]** |
| Q5 | Comisión y costo de cuotas: ¿cómo se imputan en la vista devengada? | (A) prorrateados en los meses del curso · (B) todo en el mes del cobro | **(A)**: el margen mensual es comparable; en la vista de caja van el día del cobro. |
| Q6 | Docente: ¿relación de dependencia o factura? ¿Qué costo se imputa? | (A) costo total empleador (bruto + cargas + SAC y vacaciones proporcionales) · (B) solo bruto | **(A)**, con % de cargas configurable. |
| Q7 | ¿Indirectos en el reporte? | (A) no al principio, solo contribución · (B) prorrateo desde el inicio | **(A)**; prorrateo en una fase posterior con base elegida (alumno-mes recomendada). |
| Q8 | ¿Quién carga los costos y con qué control? | (A) administrativo carga, sin aprobación, mes cerrado no se edita · (B) director aprueba cada costo | **(A)**: los costos no mueven plata del alumno; el control es el cierre de mes. |
| Q9 | ¿Los cursos de pago mensual también entran al reporte? | Sí / No | **Sí**: mismo modelo (renglón = mes). |
| Q10 | ¿Quién cierra el mes? | Director · contador (rol nuevo de solo lectura + cierre) · automático el día N | **Director**, con exportación para el contador. |
| Q11 | ¿La vista de caja usa la fecha de liberación del dinero del proveedor? | Sí / No (fecha del pago) | **Sí** (`moneyReleaseDate` de V2-05): con cuotas puede haber diferencias de semanas. |
| Q12 | ¿Hace falta un aviso si una edición proyecta contribución negativa (por ejemplo, al cerrar la inscripción con menos alumnos que el equilibrio)? | Sí / No | **Sí**, al director, al cerrar la inscripción: es el momento en que todavía se puede decidir no abrir la edición. |

---

## 7. Corte en paquetes (≤100k, base ×1,5)

| Orden | Paquete | Contenido | Depende de | Estimado |
|---|---|---|---|---|
| 0 | **CST-0** Mockups | "Resultado por curso" (lista + detalle con vistas devengado/caja), carga de costos y plantilla del docente; `vidrio-liquido-mockup` + `ux-advisor` | Respuestas Q1–Q12 | ~60k |
| 1 | **CST-1** Edición en la inscripción y en la factura | Edición en `CourseEnrollment` (según Q2), id de edición en `InvoiceIssuedEvent` y en el renglón, migración con backfill | V2-05a (o como agregado a V2-05a si entra en su presupuesto) | ~70k |
| 2 | **CST-2** Módulo `costing` y devengamiento | Módulo nuevo en Modulith, plan por renglón, reconocimientos append-only, job mensual, baja (D-309) y NC, cierre de mes; escenarios temporales | CST-1, V2-03c1 (evento de baja) | ~95k |
| 3 | **CST-3** Neto de la pasarela por edición | Listener del pago aprobado con `GatewaySettlement` → `CostEntry` de cobro y financiación, prorrateo (Q5), ajuste informado vs. estimado | CST-2, V2-05d | ~55k |
| 4 | **CST-4** Costos imputados | `CostEntry` manual, plantilla recurrente del docente, categorías, parámetros versionados (IVA, IIBB, cargas) | CST-2 | ~85k |
| 5 | **CST-5a** Reporte (backend) | Consultas devengado/caja por edición y mes, caja libre, semáforo, aviso Q12 | CST-3, CST-4 | ~70k |
| 6 | **CST-5b** Reporte (front) | Pantalla según CST-0, Recharts con "Ver como tabla" | CST-0 aprobado, CST-5a | ~90k |
| 7 | **CST-6** Exportación al contador | CSV/XLSX mensual | CST-5a | ~40k |
| 8 | **CST-7** (fase futura) Horas docentes → costo | Evento de horas aprobadas → `CostEntry TEACHING_HOURS`, reemplazo de la plantilla | Fase de horas docentes, CST-4 | ~50k |
| 9 | **CST-8** (opcional) Indirectos | Prorrateo con base configurable | CST-5a | ~60k |

Total CST-0 a CST-6 ≈ **565k**. Paralelos: CST-0 desde ya; CST-3 ∥ CST-4 tras CST-2. Camino crítico: V2-05a → CST-1 → CST-2 → CST-4 → CST-5a → CST-5b. **Lo único que conviene meter en V2-05 desde ya** es que la edición viaje en la factura (CST-1): agregarlo después obliga a hacer backfill de facturas emitidas.

---

## Fuentes

1. RePro — "RT 54: qué cambia en la preparación de los estados contables 2025": https://reprodigital.com.ar/nota/1155/rt_54_que_cambia_en_la_preparacion_de_los_estados_contables_2025
2. Tristán y Asociados — "RT 54 (T.O. RT 59). Novedades en los requerimientos de presentación": https://tristanyasociados.com/2025/09/rt-54-t-o-rt-59-novedades-en-los-requerimientos-de-presentacion-de-los-estados-contables/
3. CPCE Santa Fe — Estructura RT 54: https://www.cpcesfe2.org.ar/wp-content/uploads/2026/01/1-Estructura-RT-54.pdf ; FACPCE — Informe CENCyA N° 27 (modelo de EECC RT 54): https://www.facpce.org.ar/wp-content/uploads/2024/04/Informe-del-CENCyA-N-27-Modelo-EECC-RT-54.pdf
4. Consejo Salta — "Previsiones y otros pasivos contingentes. RT 54 T.O. RT 56": https://www.consejosalta.org.ar/wp-content/uploads/Previsiones-y-otros-pasivos-contingentes.-RT-54-T.-O.-RT-56.pdf
5. IFRScommunity — "Revenue from Customers' Unexercised Rights, or 'Breakage' (IFRS 15)": https://ifrscommunity.com/knowledge-base/revenue-from-customers-unexercised-rights-breakage/
6. BDO — "IFRS 15 in the spotlight: Accounting for vouchers": https://www.bdo.co.uk/en-gb/insights/business-edge/business-edge-2017/ifrs-15-in-the-spotlight
7. PwC México — "Reconocimiento de ingresos a través del tiempo": https://www.pwc.com/mx/es/actualizaciones-regulatorias-contables/archivo/2021/reconocimiento-ingresos-a-traves-del-tiempo-09102021.pdf
8. [[Investigación - Tratamiento fiscal de facturación (Argentina)]] (RG 1415, Ley de IVA art. 5 y art. 7 inc. h ap. 3, RG 5866/2026) y Ley 23.349 en InfoLEG: https://servicios.infoleg.gob.ar/infolegInternet/anexos/40000-44999/42701/texact.htm
9. Blog del Contador — cursos extracurriculares (consulta 74.124/2025): https://siap.blogdelcontador.com.ar/rubro_normativa/cursos-extracurriculares/
10. Marval O'Farrell Mairal — "El concepto de devengado en el impuesto a las ganancias": https://www.marval.com/Publicacion/el-concepto-de-devengado-en-el-impuesto-a-las-ganancias-5808?lang=es
11. AGIP — Resolución 136/2022 (exención IIBB de establecimientos educacionales privados): https://boletinoficial.buenosaires.gob.ar/normativaba/norma/602067
12. Noticias NQN — "Mercado Pago ya no cobrará retenciones de IVA y Ganancias" (Res. 780/2024, RG 5554/2024): https://www.noticiasnqn.com.ar/noticias/2024/09/02/302847-mercado-pago-ya-no-cobrara-retenciones-de-iva-y-ganancias-desde-cuando
13. iProfesional — "Ingresos Brutos: qué retenciones aplican cuando cobrás por Mercado Pago": https://www.iprofesional.com/impuestos/441279-ingresos-brutos-que-retenciones-aplican-cuando-cobras-por-mercado-pago ; Diario de Cuyo — SIRCUPA en billeteras (2025): https://www.diariodecuyo.com.ar/argentina/billeteras-virtuales-retienen-ingresos-brutos-por-hasta-5-a-quienes-alcanza-y-desde-cuando-1769071.html
14. Odoo 18 — Analytic accounting: https://www.odoo.com/documentation/18.0/applications/finance/accounting/reporting/analytic_accounting.html
15. Odoo 18 — Deferred revenues: https://www.odoo.com/documentation/18.0/applications/finance/accounting/customer_invoices/deferred_revenues.html
16. Hibou (Odoo 14) — Deferred revenues con cuenta analítica en el modelo: https://hibou.io/docs/accounting-3/deferred-revenues-1566/ver/14-0-21

**Limitaciones de esta investigación:** no se pudo leer el texto oficial del capítulo de ingresos de la RT 54 (PDF no extraíble); las tasas de pasarela son ilustrativas; el encuadre fiscal (IVA, IIBB, Ganancias) depende de la forma jurídica y de si los cursos son oficiales, cosa que define el contador. Del código solo se confirmó (en `origin/develop`) que `CourseEnrollment` referencia `Course` sin edición, que `Course` tiene `term` y `durationMonths`, que existe `AcademicOfferingCycle` (curso + término) y que `CourseSubjectSectionInstructor` tiene `hoursPerWeek`.

## Respuestas de Gabriel (2026-10-12): aprobado
- **Q1, encuadre fiscal:** depende de si el curso está **aprobado por el Ministerio de Educación**. Hay que soportar los dos casos, y se configura por curso:
  - aprobado: exento de IVA;
  - no aprobado: gravado.

  El contador valida el detalle.
- **Q2 a Q12:** con la opción recomendada.
- **Q6, docentes:** son **monotributistas** y prestan un servicio; no están en relación de dependencia. El costo del docente es lo que facturan (honorarios), sin cargas sociales.
- **Q7, costos indirectos:** por ahora no se prorratean. Lo que sí entra son los **costos asignados por curso**: ítems configurables de monto fijo por edición que se reparten entre los meses del curso. Por ejemplo:
  - la plataforma;
  - un impuesto;
  - un costo futuro;
  - un aporte a un fondo de capacitación.

  Se cargan como plantilla y se ajustan por edición. Esto se suma a CST-4.
