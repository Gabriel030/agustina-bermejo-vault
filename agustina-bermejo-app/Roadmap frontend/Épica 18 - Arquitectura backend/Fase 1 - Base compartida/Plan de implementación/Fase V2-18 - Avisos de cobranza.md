---
proyecto: agustina-bermejo-app
tipo: fase
estado: diseñada
---

# Fase V2-18 — Avisos de cobranza

Fase nueva del Motor de facturación v2 (no estaba en la [[Propuesta - Motor de facturación v2]]; la pidió Gabriel el 10-oct-2026). Le avisa al alumno, por la app y por mail, que tiene algo para pagar: con una cadencia de **cinco avisos por cuota como máximo** (emisión, emisión + 5 días, día antes del vencimiento, vencimiento + 10 días y día antes de la suspensión, D-359) y **un solo recordatorio por alumno por día** que agrupa todas sus facturas en el orden en que se imputa un pago (D-353), **silencio** con la inscripción suspendida (D-336), un **resumen mensual** después de la baja (D-338) y una lista **"Para contactar"** para Secretaría que es el primer segmento de las futuras campañas (D-339). Toda la cadencia vive en un tema versionado nuevo, **"Avisos de cobranza"**, de Configuración de facturación, con el mismo circuito que Mora (D-351). El mail sale por un puerto `TransactionalEmailGateway` con implementación **simulada** por defecto hasta elegir proveedor (D-343).

Obligatorios: [[Arquitectura y patrones - Motor de facturación v2]] (subdominio `billing.collections`, Policies puras, registro de eventos de Spring Modulith, D-178/D-183/D-184) y [[Estrategia de pruebas - Motor de facturación v2]] (categoría "Tiempo": escenarios con `MutableClock`, PIT 90 %, §4 "Definición de hecho"). Convenciones: [[Plan de implementación - Base compartida]]. Reglas: [[Registro de decisiones de facturación]] (manda sobre esta spec; **D-336 a D-359**; D-333, D-334 y D-335 quedaron reemplazadas por D-359). Pantallas: estándares de [[Documento maestro - Stack y sistema de diseño]] §"Estándares de datos y pantallas de cambio". Insumos: propuesta del investigador y respuestas de Gabriel al cuestionario r3 (`scratchpad/orquestacion/PROPUESTA-DASH-Y-COBRANZA.md`, `RESPUESTAS-R3.md`, `preguntas-r3/questions.json`). El tablero mensual que mide estos avisos es [[Fase V2-19 - Tablero mensual de facturación]]. Código citado: `origin/develop` `652d1bad`, rutas relativas a `backend/src/main/java/com/red_escuela/backend/`.

## Entregas

| Paquete | Qué es | Migración | Depende de | Base → ×1,5 |
|---|---|---|---|---|
| **V2-18a** Mockups (N0) | avisos del alumno y mails de ejemplo, preferencias, tema "Avisos de cobranza" en 2 pasos, "Para contactar", buzón de mails simulados **y el tablero mensual de V2-19**; revisión `ux-advisor` | no | D-336…D-359 registradas (hecho) | ~110k → ~165k |
| **V2-18b** Política "Avisos de cobranza" versionada | ámbito `COLLECTION_REMINDERS` en `billing.configuration`, VO `CollectionReminderSettings`, coherencia, vigencia desde el día siguiente (D-350), versión 1 con los valores por defecto, endpoints del tema | sí | V2-06a (mergeado) | ~90k → ~135k |
| **V2-18c** Entrega: puerto de mail simulado y registro de entregas | `TransactionalEmailGateway` + `MockTransactionalEmailGateway`, `notification_delivery`, canales in-app y mail, preferencia de mails previos (D-340), mail verificado, envío en la franja hábil (D-342) con calendario de días hábiles | sí | V2-18b | ~120k → ~180k |
| **V2-18d1** Planificador: avisos (1) a (4) | `billing.collections.reminder`: hechos por cuenta, supresión (D-346, D-354), agrupación (D-353), avisos (1) a (4) de cada cuota con corrimiento por día hábil y colisión (D-359, D-342), topes (D-352, salvaguarda), `collection_reminder`, evento, listener de `notification`, consulta de vigencia para re-verificar | sí | V2-18c, V2-09a (mergeado) | ~130k → ~195k |
| **V2-18d2** Resumen de deuda y contenido | resumen al emitir con deuda (D-344, D-347), línea de recargo diario y de suspensión (D-345), vista previa de impacto de un cambio de configuración (D-350) | no | V2-18d1, V2-09b2 (tasa diaria, D-330), V2-09d (regla de suspensión, D-306) | ~80k → ~120k |
| **V2-18e** Despacho con cupo y prioridad | tope diario (D-343), prioridad, diferimiento, re-verificación antes de enviar (D-354), reintentos técnicos, métricas | no | V2-18d1 | ~80k → ~120k |
| **V2-18f** Suspensión, baja y "Para contactar" | aviso (5), el día antes de la suspensión (D-359), silencio con suspendida (D-336), aviso de transición (D-337, a confirmar), resumen post-baja (D-338), segmento "Para contactar" reutilizable + aviso diario a Secretaría + aviso de riesgo de baja al director (D-339) | no | V2-18d2, V2-09d, V2-09e, V2-03c1 | ~120k → ~180k |
| **V2-18g1** Front: configuración, preferencias y buzón | tema "Avisos de cobranza" en 2 pasos con Hoy / Nuevo / Diferencia e impacto, preferencia del alumno, buzón de mails simulados (perfiles `local`/`demo`) | no | V2-18a, V2-18b, V2-18d2, V2-18e, V2-16 (pantalla de Configuración) | ~110k → ~165k |
| **V2-18g2** Front: "Para contactar" | lista en Cobranza con TanStack Table, filtros por columna, acceso al legajo y a la cuenta | no | V2-18a, V2-18f, V2-15 (pantalla de Cobranza) | ~70k → ~105k |

Total ≈ 910k base → **~1,37M con ×1,5** (la cadencia simplificada de D-359 no cambia las estimaciones: se van las reglas de intervalo y de etapa por día, se suman el corrimiento por día hábil y la colisión entre avisos). No mueve plata (no emite, no imputa, no cancela), así que no lleva la revisión independiente de ~150k de los paquetes de dinero; sí la lleva V2-18d1 (~100k) por la cantidad de reglas de supresión.

## Depende de

- **V2-06a** (mergeado, #174/#186): `ConfigurationVersion` con su circuito (`ProposeBillingConfigurationChangeService` por el `BillingOperationPipeline`, `billing/configuration/usecase/ProposeBillingConfigurationChangeService.java:31-35`), `ConfigurationScope` (`billing/configuration/domain/ConfigurationScope.java:3-12`), `ConfigurationValues` sellada con `@JsonSubTypes` (`ConfigurationValues.java:6-18`), `ConfigurationTopic` (`ConfigurationTopic.java:5-47`), `ConfigurationScopeHandler` (`service/ConfigurationScopeHandler.java:9-15`), `BillingConfigurationReader` (`service/BillingConfigurationReader.java:25-90`), aprobación por `POST /authorization-requests/{id}/approve|reject|withdraw` (`billing/authorization/controller/AuthorizationRequestController.java:27-37`).
- **V2-09a** (mergeado, #193): detección de vencidas con la gracia vigente al vencer (D-288); los hechos del planificador usan la misma regla para saber qué es "vencida".
- **V2-09b2** (para 18d2): la tasa de mora pasa a **diaria** (D-330, D-331, D-332). La línea "corre un recargo de X % por día" no puede salir antes, porque hoy `LatePaymentTerms` tiene `monthlyLateFeeRate` (`billing/configuration/domain/LatePaymentTerms.java:5`) y escribir "mensual" contradiría D-330.
- **V2-09d y V2-09e** (para 18f): `EnrollmentPaymentStanding` con historial, `EnrollmentSuspendedEvent`, regla de suspensión por umbrales (D-306), baja por mora al cierre (`EnrollmentWithdrawnForNonpaymentEvent`).
- **V2-03c1** (para 18f): la operación de baja (también voluntaria con deuda), que dispara el resumen post-baja.
- **V2-15 y V2-16** (para los fronts): las pantallas Cobranza y Configuración donde se enchufan "Para contactar" y el tema nuevo.
- **V2-18a** (mockups aprobados) antes de cualquier código de front, por la regla "todo diseño pasa por `ux-advisor`".

**Lo que completa:** la preferencia `PAYMENT_DUE_SOON` por mail que existe en la base y nadie consulta (`identity/entity/NotificationEvent.java`, `NotificationPreference.java:12-34`) y la parte de mail del paquete **Q4** de [[Fase Q - Paquetes de calidad transversal]] ("o antes si se agrega email de notificaciones"); el canal de mail que la notificación nunca tuvo (`notification/NotificationDispatcher.java` solo conoce `InAppNotificationChannel`); la "lista de riesgo de mora" de la [[Spec funcional - Dashboard financiero del Director]] (Épica 8 F4), que pasa a ser "Para contactar".

**Queda sin resolver** (y quién lo retoma):
- Orquestar la planificación como paso `NOTIFICATION_DISPATCH` del `NightlyBillingJob`: **V2-11a**. Hasta entonces, cron propio a las 03:30 con ShedLock.
- Proveedor real de mail (SMTP de Brevo u otro con API): fase futura, una implementación más del puerto (D-343). El `EmailService` de verificación y cambio de contraseña (`shared/mail/EmailService.java:5-10`) no se toca.
- WhatsApp: backlog (D-348). Aviso 24 h antes del plazo del pago anual: **V2-08** (D-349). Responsable de pago distinto del alumno: mejora futura (D-341).
- Campañas (crear, asignar, registrar acciones, medir): [[Épica 12 - Campañas de cobranza]] y [[Épica 13 - Segmentación y campañas]]; esta fase deja el segmento "Para contactar" reutilizable.
- Panel de avisos del tablero (enviados, suprimidos, diferidos, % que pagó dentro de 72 h): **V2-19e**.

## Decisiones que implementa

| ID | Qué hace esta fase | Paquete |
|---|---|---|
| D-359 (reemplaza D-333, D-334 y D-335) | Cinco avisos por cuota como máximo: emisión (solo app), emisión + 5 días, día antes del vencimiento, vencimiento + 10 días y día antes de la suspensión; todos los días configurables | 18d1 (avisos 1 a 4), 18f (aviso 5) |
| D-336 | Silencio total con la inscripción suspendida | 18f |
| D-337 (a confirmar) | Aviso único al suspenderse con cómo levantarla | 18f (tests `@Disabled("D-337 a confirmar")` hasta confirmar) |
| D-338 | Resumen mensual 6 meses después de la baja | 18f |
| D-339 | "Para contactar", aviso diario a Secretaría, riesgo de baja al director, segmento reutilizable | 18f, 18g2 |
| D-340 | El alumno solo apaga los mails previos al vencimiento | 18c, 18g1 |
| D-341 | Solo el alumno titular | 18c |
| D-342 | Mails en días hábiles, 09–11 h Argentina, configurable; corrimiento por día no hábil (los avisos (3) y (5) se adelantan) | 18c, 18d1 |
| D-343 | Tope diario 250, prioridad, diferimiento; envío simulado | 18c, 18e |
| D-344 | Sin mail al emitir salvo resumen de deuda | 18d1, 18d2 |
| D-345 | Línea informativa de recargo diario y suspensión, sin tono de amenaza | 18d2 |
| D-346 | Comprobante en revisión frena los avisos de esa factura | 18d1 |
| D-347 | Resumen de deuda solo cuando hay impagas; sale aunque el tope mensual esté usado | 18d2 |
| D-350 | La configuración nueva rige desde el día siguiente para todas las facturas | 18b, 18d2 (impacto), 18g1 |
| D-351 | Tema "Avisos de cobranza": el administrativo propone, el director aprueba; pantalla en 2 pasos | 18b, 18g1 |
| D-352 (a confirmar) | Topes por alumno: espaciado mínimo entre mails y máximo por mes, con exentos; salvaguarda con la cadencia de 5 avisos | 18d1 |
| D-353 (derivada) | Un recordatorio por alumno, en orden de imputación, por moneda | 18d1 |
| D-354 (derivada) | Qué facturas reciben recordatorio; re-evaluación diaria y antes de enviar | 18d1, 18e |
| D-097, D-089, D-140, D-235 | Por moneda; más vencida primero; factura antes que su ND | 18d1, 18d2 (suma cobertura) |
| D-095, D-110, D-114, D-116, D-117, D-180, D-111 | Circuito de configuración reutilizado tal cual | 18b (suma cobertura) |
| D-178, D-183, D-184 | Avisos como efecto posterior reintentable por el registro de eventos; nunca revierten nada | 18c, 18d1 |

---

## Flujos (spec funcional)

Ejemplo base de todos los criterios (salvo que diga otra cosa): cuota de marzo de 2027 de **100.000,00 ARS**, emitida el **lunes 1/3**, vence el **jueves 11/3** (T), gracia 0, mora 0,17 % diaria (D-330), suspensión por defecto al cierre del mes con la cuota impaga (D-241, D-306), configuración de avisos por defecto (tabla de F1), sin feriados cargados.

### F1. Configurar la política "Avisos de cobranza" (V2-18b, V2-18g1; D-351, D-350, D-342, D-343, D-352, D-339)

1. En **Configuración de facturación** aparece el tema **"Avisos de cobranza"** (global, como Mora). El administrativo carga los cambios (paso 1 · Cambios) y en el paso 2 · Confirmar ve la tabla **Hoy | Nuevo | Diferencia** por campo, el **impacto** ("N alumnos tienen un aviso programado que cambia") y el motivo; envía la propuesta. El director la aprueba o la rechaza en Aprobaciones con la misma tabla; también puede publicar directo (D-095).
2. **Vigencia:** como mínimo **el día siguiente** a la aprobación o a la publicación (D-350); puede ser más adelante. Una propuesta que llega a su vigencia sin decidir vence sola (D-180).
3. **Alcance:** la versión vigente **el día de la planificación** rige para **todas** las facturas abiertas (no la del vencimiento, a diferencia de la mora).
4. Valores y defaults:

| Campo | Default | Decisión |
|---|---|---|
| Aviso de emisión activado (`emissionReminderEnabled`) | sí | D-359 |
| Días después de la emisión (`daysAfterIssueReminder`) | 5 | D-359 |
| Días antes del vencimiento (`daysBeforeDueReminder`) | 1 | D-359 |
| Días después del vencimiento (`daysAfterDueReminder`) | 10 | D-359 |
| Días antes de la suspensión (`daysBeforeSuspensionReminder`) | 1 | D-359 |
| Aviso al suspenderse | sí | D-337 (a confirmar) |
| Resumen post-baja (meses) | 6 | D-338 |
| Espaciado mínimo entre mails de un alumno (días) | 3 | D-352 (a confirmar) |
| Máximo de mails de recordatorio por mes y alumno | 4 | D-352 |
| Franja de envío de mails (hora Argentina) | 09:00 a 11:00 | D-342 |
| Tope diario de mails de cobranza | 250 | D-343 |
| "Para contactar": días de vencida sin pago ni comprobante | 14 | D-339 |
| "Para contactar": cuotas vencidas | 2 | D-339 |

Validaciones: los cuatro campos `days…` son enteros entre 1 y 60; `emissionReminderEnabled` apaga solo el aviso (1); la franja, el tope y los umbrales siguen como antes.

Criterios:
- Dado un administrativo que propone pasar el tope diario de 250 a 280 con vigencia 4/3, entonces queda una propuesta pendiente, sigue rigiendo 250 y el director recibe un aviso (D-117); cuando el director aprueba el 3/3, entonces desde el 4/3 rige 280.
- Dado una propuesta con vigencia el mismo día en que se aprueba o se publica, entonces se rechaza con `EFFECTIVE_FROM_BEFORE_NEXT_DAY` (D-350).
- Dado una propuesta con `daysBeforeDueReminder = 0`, con `daysAfterIssueReminder = 61`, con franja 11:00–09:00 o con tope 0, entonces 400 con `violations[]` (`INVALID_COLLECTION_REMINDER_SETTINGS`).
- Dado una versión con el aviso (3) un día antes del vencimiento y otra aprobada el 3/3 con dos días antes y vigente desde el 4/3, cuando la cuota vence el 11/3, entonces el aviso (3) sale el 9/3 y no el 10/3 (D-350).
- Dado un preceptor o un alumno, entonces 403; un administrativo que intenta aprobar, 403.

### F2. Avisos (1), (2) y (3): emisión, emisión + 5 días y día antes del vencimiento (V2-18d1; D-359, D-344, D-340, D-342)

1. **Aviso (1), día de emisión:** solo en la app: "Se emitió tu cuota de marzo: 100.000,00, vence el 11/3". **Sin mail** (D-344). Se apaga con `emissionReminderEnabled`.
2. **Aviso (2), emisión + 5 días** (`daysAfterIssueReminder`), **si la cuota sigue impaga**: app + mail con total, vencimiento y cómo pagar.
3. **Aviso (3), el día antes del vencimiento** (`daysBeforeDueReminder`): app + mail con total, vencimiento y cómo pagar, la línea "desde el vencimiento corre un recargo diario de X %" (D-330, D-331, D-345) y "si ya transferiste, subí el comprobante antes del vencimiento para que cuente a tiempo" (D-154, D-243).
4. **Cada aviso se reevalúa el día del envío** y no sale si la cuota ya está pagada, frenada por un comprobante en revisión o con un pedido de cancelación, ni si la inscripción está suspendida (D-346, D-354, D-336).
5. **Colisión:** si el aviso (2) cae el mismo día o después del (3), sale solo el (3).
6. Si el alumno **apagó** los mails previos al vencimiento (`PAYMENT_DUE_SOON` / `EMAIL`), los avisos (2) y (3) le llegan solo por la app (D-340).
7. **Día no hábil (D-342, solo el mail; la in-app sale el día original):** el mail del aviso (2) se corre al hábil siguiente (si ese hábil es posterior al vencimiento, se adelanta al hábil anterior); el del aviso (3) se **adelanta al hábil anterior**.

Criterios (el ejemplo de D-359 usa un calendario sin días no hábiles; los de calendario real lo dicen):
- Dado la cuota base impaga (emisión 1/3, vence 11/3), cuando corre la planificación del 1/3 al 11/3, entonces hay avisos el 1/3 (solo app), el 6/3 y el 10/3 (app + mail) y ninguno otro día; el 21/3 y el 30/3 son los avisos (4) y (5).
- Dado que paga el 8/3, entonces solo salen los del 1/3 y del 6/3.
- Dado el calendario real (el 6/3 es sábado), entonces la in-app del aviso (2) sale el 6/3 y su mail el lunes 8/3; si la cuota se paga el 8/3 antes de las 09:00, el mail queda `SUPPRESSED` con motivo `NO_LONGER_APPLICABLE`.
- Dado una matrícula emitida el 1/3 que vence el sábado 20/3, entonces el aviso (3) sale el viernes 19/3 (día antes del vencimiento).
- Dado una cuota que vence el lunes 13/4/2026 (el día antes es el domingo 12/4), entonces el mail del aviso (3) sale el viernes 10/4; dado además feriado el 10/4, sale el jueves 9/4 (D-342).
- Dado una cuota emitida el 1/3 que vence el 7/3 (el aviso (2) coincide con el (3) el 6/3) o el 5/3 (el aviso (2) del 6/3 sería posterior al (3) del 4/3), entonces sale solo el aviso (3).
- Dado `PAYMENT_DUE_SOON`/`EMAIL` apagado, entonces el 6/3 y el 10/3 hay in-app y el registro de entregas marca el mail `SUPPRESSED` con motivo `OPTED_OUT`.

### F3. Aviso (4): vencimiento + 10 días, y topes (V2-18d1; D-359, D-352)

1. **Aviso (4), vencimiento + 10 días** (`daysAfterDueReminder`), si la cuota sigue impaga: app + mail con el saldo vencido actualizado (incluye las ND de recargo emitidas) y la línea del recargo diario. Cuenta desde el **vencimiento**, no desde el fin de la gracia; la gracia solo cambia desde cuándo corre el recargo.
2. No hay más avisos de esa cuota después del (4) salvo el (5) de F7 (inscripciones con regla de suspensión). Si el aviso (4) cae el mismo día o después del (5), sale solo el (5).
3. **Día no hábil:** el mail se corre al hábil siguiente; la in-app sale el día original (D-342).
4. **Topes por alumno (D-352, a confirmar; salvaguarda):** con cinco avisos fijos por cuota, el espaciado de 3 días y el máximo de 4 mails por mes quedan redundantes para una sola cuota; solo actúan cuando se acumulan varias cuotas o inscripciones. Un solo recordatorio por alumno por día; entre dos mails de recordatorio, como mínimo 3 días; como máximo 4 por mes calendario. No cuentan el resumen de deuda (D-347), el aviso (5) ni el aviso de suspensión (D-337). Un mail que no entra por espaciado se corre al primer día que lo cumpla, si todavía corresponde.

Criterios:
- Dado la cuota base impaga, cuando corre la planificación del 11/3 al 31/3, entonces el 21/3 hay app + mail con el saldo vencido y ningún aviso de esa cuota el 22/3 ni los días siguientes (hasta el (5) del 30/3).
- Dado gracia 5, entonces el aviso (4) sigue saliendo el 21/3.
- Dado el calendario real (el 21/3 es domingo), entonces la in-app sale el 21/3 y el mail el lunes 22/3.
- Dado la cuota base y una matrícula que vencen el 11/3, entonces cada día hay a lo sumo una notificación y un mail, que nombran las dos; en marzo no hay más de 4 mails de recordatorio ni dos con menos de 3 días de diferencia.

### F4. Qué se recuerda y qué no; agrupación (V2-18d1; D-346, D-353, D-354, D-341, D-097)

1. **Un recordatorio por alumno** (cuenta corriente, D-144) agrupa todas sus facturas impagas en el **orden de imputación**: la más vencida primero, cada ND de recargo debajo de su factura (D-089, D-140). La etapa del alumno es la de su factura más severa. Dos monedas, dos bloques, nunca sumados (D-097).
2. **Se recuerda:** factura emitida (`ISSUED`) con cobro `PENDING` u `OVERDUE` que sea cuota mensual o matrícula; las ND de recargo solo aparecen **dentro** del recordatorio, sin cadencia propia (D-149).
3. **No se recuerda nunca:** borrador (D-052), pago anual esperando pago (D-131/D-132; su aviso es D-349, V2-08), descartada, pagada (incluida la de $ 0 por beca, D-150), cancelada, con pedido de nota de crédito o de cancelación pendiente (D-247), en revisión o con comprobante en revisión aunque esté vencida (D-346, D-186), cargos sueltos (D-242). En el recordatorio, la factura con comprobante en revisión figura como "comprobante en revisión".
4. **Se re-evalúa cada día** y **otra vez antes de enviar cada mail** (V2-18e): una factura pagada a las 02:00 no recibe el mail de las 09:00. Una reversión que la vuelve impaga la devuelve a la cadencia.
5. **Solo al titular** (D-341). Sin mail verificado: solo in-app y el envío queda `SUPPRESSED` con motivo `NO_VERIFIED_EMAIL`.
6. Saldo a favor que no alcanza (D-139): el recordatorio lo muestra ("tenés 30.000,00 a favor; te faltan 70.000,00 para la cuota de marzo").

Criterios:
- Dado un alumno con marzo `PENDING`, un derecho de examen impago, un borrador de abril en modo revisión y mayo con pedido de cancelación pendiente, entonces el recordatorio nombra solo marzo.
- Dado marzo vencida desde el 12/3 y un comprobante subido el 15/3 en revisión, cuando corre la planificación del 16/3 al 25/3, entonces el aviso (4) del 21/3 no sale (y no se recupera después) y el recordatorio de otras facturas la lista "comprobante en revisión"; cuando se rechaza el 26/3, entonces el aviso (5) del 30/3 la incluye (D-346).
- Dado marzo `OVERDUE` en ARS y una cuota de curso en USD `PENDING`, entonces un solo recordatorio con dos bloques y dos totales, sin sumar monedas.
- Dado marzo pagada y revertida por contracargo el 20/3 (vuelve a `OVERDUE`), entonces el 21/3 le toca el aviso (4).

### F5. Cuota nueva con deuda: resumen (V2-18d2; D-347, D-344, D-345)

1. Si el día de emisión de una cuota el alumno ya tiene facturas **impagas** (vencidas o por vencer), no arranca una segunda cadencia: sale **"Resumen de tu deuda"** por in-app **y por mail**, aunque el tope mensual esté usado: lo más vencido primero (con su recargo debajo), lo por vencer, el saldo a favor y "Los pagos se aplican primero a lo más vencido" (D-089, D-235).
2. La etapa sigue siendo la de la más vieja; la cuota nueva se menciona como "además, vence el 11/4" y no tiene sus avisos (2) y (3) propios mientras quede la anterior impaga.
3. Si la cuota anterior está **pagada**, la nueva sigue su cadencia normal (sin resumen).
4. **Contenido** (D-345): una línea informativa del recargo **diario** con la tasa de la versión de mora que rige para esa factura (D-288, D-330, D-331) y de la regla de suspensión vigente (D-306). Sin montos en el asunto; sin "intimación", "estudio jurídico" ni "acciones legales" (Ley 24.240 art. 8 bis).

Criterios:
- Dado marzo (una matrícula) vencida e impaga y abril emitida el 1/4, entonces el 1/4 hay un único mail "Resumen de tu deuda" con marzo (y su ND) primero y abril después, y no se planifican los avisos (2) y (3) de abril (6/4 y 10/4); si marzo se paga el 3/4, entonces abril tiene sus mails el 6/4 y el 9/4 (el 10/4 es sábado y el mail se adelanta).
- Dado un alumno con 4 mails de recordatorio en abril, cuando el 1/5 hay deuda, entonces el resumen sale igual.
- Dado mora 0,17 % diaria y gracia 5, cuando sale el mail del aviso (3) de la cuota base (10/3), entonces el cuerpo dice "si se paga después del 16/3, corre un recargo de 0,17 % por día desde el 11/3 (170,00 por día)" y el asunto no tiene montos ni palabras de reclamo judicial.

### F6. Envío de mails: franja, cupo, prioridad (V2-18c, V2-18e; D-342, D-343, D-340)

1. Los mails salen solo en **días hábiles** (sin sábados, domingos ni feriados de la tabla existente, D-321) entre **09:00 y 11:00 hora Argentina** (configurable, D-342). La in-app no tiene franja.
2. **Tope diario** de mails de cobranza (250, configurable). Si no entran todos, salen por **prioridad**: aviso de suspensión > aviso (5) > aviso (3) > aviso (4) > resumen de deuda > aviso (2) > post-baja. Lo que no entra se **difiere** al hábil siguiente si todavía corresponde; un aviso (2) o (3) que quedaría posterior al vencimiento, o un (5) posterior a la suspensión, se **descarta** (queda la in-app) (D-343).
3. Antes de cada envío se **re-verifica** que el recordatorio siga vigente (D-354).
4. Mientras no haya proveedor, el envío es **simulado** (`SENT_SIMULATED`), respeta el mismo tope y queda en el buzón de mails simulados (perfiles `local`/`demo`).

Criterios:
- Dado 300 mails planificados para el 10/3 (40 del aviso (5) y 260 del aviso (3)) y tope 250, entonces salen 40 + 210; los 50 restantes del aviso (3) quedan `DEFERRED` y salen el 11/3 (día del vencimiento, todavía no posterior).
- Dado esos 50 del aviso (3) y que el 11/3 tampoco entran, entonces el 12/3 se descartan (`DISCARDED`, motivo `NO_LONGER_TIMELY`).
- Dado un mail del 9/3 y el reloj a las 08:59, entonces no sale; a las 09:00 sí; a las 11:00 ya no.
- Dado la cuota pagada a las 08:30 del 10/3, entonces el mail del aviso (3) queda `SUPPRESSED` con motivo `NO_LONGER_APPLICABLE`.

### F7. Suspensión y baja (V2-18f; D-359, D-336, D-337, D-338)

1. **Aviso (5), el día antes de la suspensión** (`daysBeforeSuspensionReminder`; la fecha prevista sale de la regla vigente de mora, D-306): mail + in-app "si al cierre del mes sigue impaga, la inscripción se suspende" (D-359). Solo para cuotas de inscripciones con regla de suspensión. Exento del espaciado y del máximo mensual (D-352); el mail del día no hábil se **adelanta al hábil anterior** (D-342).
2. **Suspendida:** **silencio total** de cobranza para esa inscripción (D-336). Las facturas de otras inscripciones no suspendidas siguen su cadencia (D-065, D-307). Los avisos al staff (F8) siguen.
3. **Al suspenderse** (D-337, **a confirmar**): un único aviso (in-app + mail) ese día con qué implica (no se emiten cuotas, D-066) y cómo levantarla (dejar en 0 lo vencido de esa inscripción, D-241, D-307). Configurable (se puede apagar).
4. **Después de la baja con deuda** (por mora o voluntaria): **resumen mensual** (in-app + mail) el día 1 de cada mes durante **6 meses**; se corta antes si salda; después solo queda visible en la app y el bloqueo de reinscripción (D-142) (D-338).

Criterios:
- Dado la cuota base impaga y suspensión prevista al cierre del 31/3, entonces el 30/3 hay mail + in-app del aviso (5), aunque el 21/3 haya salido el (4); si la cuota se paga el 29/3, no sale.
- Dado una carrera suspendida el 1/4 con marzo impaga, cuando corre la planificación del 2/4 al 30/4, entonces el alumno no recibe ninguna notificación ni mail de cobranza de esa carrera; dado además un curso con su cuota de abril impaga, entonces la cuota del curso sigue su cadencia.
- (D-337, `@Disabled` hasta confirmar) Dado la carrera que pasa a suspendida el 1/4, entonces ese día hay un aviso y un mail "Tu inscripción a la carrera X está suspendida: para levantarla, pagá 100.000,00 vencidos" y ninguno del 2/4 en adelante.
- Dado una baja por mora el 31/7 con 120.000,00 vencidos, entonces hay resumen el 1/8, 1/9, 1/10, 1/11, 1/12 y 1/1 y ninguno el 1/2; si paga todo el 15/9, entonces no hay más desde el 1/10.

### F8. Lista "Para contactar" (V2-18f, V2-18g2; D-339)

1. Entra un alumno con **una factura vencida hace 14 días o más sin pago ni comprobante en revisión**, o con **2 o más cuotas vencidas**. Sale cuando deja de cumplirlo. Es una **vista viva** (no una foto).
2. La ven **administrativo y director** en **Cobranza → Para contactar**, con antigüedad, monto vencido por moneda, cuotas vencidas, último aviso enviado y acceso al legajo y a la cuenta.
3. **Una** notificación diaria a Secretaría (`ENROLLMENT_SECRETARIAT`) con el conteo ("12 alumnos para contactar, 3 nuevos"), solo si hay alguno; nunca una por alumno.
4. Aviso al **director** cuando una inscripción suspendida está a 15 días o menos del cierre que la daría de baja (D-147, D-123): riesgo de baja.
5. Es el **primer segmento reutilizable** de las campañas: el criterio se expresa como un `StudentSegment` (Specification) que la Épica 12 usará para "Generar campaña" (foto congelada, asignación a un administrativo, objetivo y medición, como pidió Gabriel). **Las campañas no se implementan acá.**

Criterios:
- Dado A con marzo vencida desde el 12/3 sin pago, C igual pero con comprobante en revisión y D con una cuota vencida desde el 20/3, cuando corre la planificación el 25/3, entonces A está en la lista, C y D no, y Secretaría recibe una sola notificación "1 alumno para contactar".
- Dado E con la cuota de marzo de su carrera y la de su curso vencidas desde el 12/3, sin comprobante, entonces el 13/3 está en la lista por el segundo criterio (2 cuotas vencidas), aunque ninguna lleve 14 días.
- Dado A que paga el 26/3, entonces el 26/3 ya no aparece.
- Dado una inscripción suspendida y el cierre del cuatrimestre el 31/7, entonces el 16/7 el director recibe "riesgo de baja: 1 inscripción".

### F9. Preferencias y buzón simulado (V2-18g1; D-340, D-343)

1. En **Mi perfil → Notificaciones**, el alumno ve "Recordatorios de pago antes del vencimiento por mail" con interruptor; los demás avisos de cobranza aparecen como "siempre activos" con su explicación (D-340).
2. En perfiles `local` y `demo`, staff ve **Mails simulados**: lista del registro de entregas con destinatario enmascarado, asunto, cuerpo, estado y motivo; sirve de buzón para QA.

Criterios:
- Dado un alumno que apaga los recordatorios previos, entonces `PAYMENT_DUE_SOON`/`EMAIL` queda en falso y el siguiente aviso (2) no sale por mail; no existe interruptor para los avisos (4) y (5).
- Dado el perfil `prod` (sin `local`/`demo`), entonces `GET /notification-deliveries/simulated` responde 404.

---

## Patrón de diseño usado

- **Versión inmutable con vigencia + Strategy por ámbito (reutilizados de V2-06a tal cual)** — "Avisos de cobranza" es un ámbito más de `ConfigurationVersion`: un `ConfigurationScope` nuevo (`COLLECTION_REMINDERS`), su record de valores en la interfaz sellada `ConfigurationValues` y su `ConfigurationScopeHandler` (`CollectionReminderScopeHandler`, como `LatePaymentScopeHandler.java:12-33`). El flujo de propuesta/aprobación/publicación/vencimiento es el común; no se escribe otro circuito.
- **Value Object** — `CollectionReminderSettings` (forma válida en el constructor: listas sin repetidos, franja coherente) y `ReminderCalendar` (día hábil siguiente/anterior y corrimiento de los mails con la regla de D-342: hábil siguiente o, para los avisos (3) y (5), hábil anterior, puro, con los feriados inyectados).
- **Specification / Policy** — supresión (`ReminderEligibleInvoicePolicy`, `ReceiptUnderReviewSuppressesReminderPolicy`, `PendingCancellationSuppressesReminderPolicy`, `SuspendedEnrollmentSilencesRemindersPolicy`), topes (`ReminderEmailSpacingPolicy`, `ReminderEmailMonthlyCapPolicy`) y coherencia de la configuración, todas puras sobre `shared.domain.policy` como las de V2-00b.
- **Tabla declarativa para la etapa** — `ReminderStage` (`UPCOMING`, `OVERDUE`, `SUSPENDED`, `WITHDRAWN_DEBT`) se **resuelve** cada día desde los hechos (`ReminderStageResolver`, la más severa gana) y sirve para el silencio y para describir la decisión; no se persiste una máquina porque la etapa es una función del estado real de facturas e inscripciones (D-354: re-evaluación diaria).
- **Strategy por aviso** — `ReminderTrigger` (`EmissionTrigger`, `AfterIssueTrigger`, `BeforeDueTrigger`, `AfterDueTrigger`, `BeforeSuspensionTrigger`) calcula la fecha programada de su aviso para una cuota dados los parámetros y el calendario; `ReminderCadencePlanner` evalúa los triggers de cada factura recordable, resuelve la colisión (2)/(3) y (4)/(5) y decide qué toca hoy. Agregar un aviso = un trigger, sin `if/else` en el caso de uso.
- **Template de paso nocturno (reutilizado de V2-09)** — `CollectionReminderPlanningStep` recorre cuentas por página, procesa cada una en su propia transacción y registra el resultado; listo para ser el paso `NOTIFICATION_DISPATCH` de V2-11a.
- **Domain Events + registro de Spring Modulith + Idempotent Receiver** — billing publica `CollectionReminderPlannedEvent` (ids y valores, nunca entidades); `notification` lo consume con `@ApplicationModuleListener` + `ProcessedEffectGuard` (como `notification/BillingOperationNotificationListener.java`); clave única `(student_current_account_id, business_date)` en `collection_reminder` y `(dedup_key, channel)` en `notification_delivery`. No hay outbox propio (D-178).
- **Ports and Adapters** — `TransactionalEmailGateway` en `shared.mail` con `MockTransactionalEmailGateway` como adaptador por defecto (`app.mail.transactional.provider=mock`); un proveedor real es otro adaptador. `academicstructure.api.BusinessDayCalendar` (puerto de lectura de feriados) y `identity.api.NotificationPreferenceQuery` (preferencias) son APIs públicas de módulo.
- **Priority queue con diferimiento** — `EmailDispatchPlanner` (puro) ordena los envíos del día por `ReminderEmailPriority`, aplica el tope y devuelve `send / defer / discard`; el job solo ejecuta esa decisión.
- **Specification reutilizable para segmentos** — `StudentSegment` (interfaz) con `OverdueContactSegment` como primera implementación: criterio con nombre, parámetros y consulta paginada; la Épica 12 la toma para congelar la lista de una campaña.

## Decisiones de diseño (técnicas, con su motivo)

1. **Planificar en billing, entregar en notification.** Quién, cuándo y qué etapa necesita facturas, comprobantes, pedidos de cancelación, estado de cobranza y cuenta: todo billing (D-185). Cómo y por dónde necesita preferencias, mail verificado, plantillas y canales: notification, que está arriba en las capas (`docs/context/modules.md:9`) y puede leer `billing.events`, `billing.api` e `identity.api`.
2. **La etapa se calcula, no se guarda.** Guardar una máquina de etapa obligaría a sincronizarla con cada pago, reversión, comprobante y suspensión; recalcular cada día desde los hechos cumple D-354 por construcción. `collection_reminder` guarda la **decisión** de cada día (auditoría), no un estado vivo.
3. **Corrimiento por día no hábil en el planificador; franja y cupo en el despacho.** El planificador decide el **día** (y así el tope por espaciado ve la fecha real); el despacho decide la **hora** y quién entra en el cupo. Así un mail diferido por cupo no cambia la decisión de negocio, solo su entrega.
4. **Versión de configuración del día de planificación** (D-350), leída con `BillingConfigurationReader.findCollectionReminderSettingsEffectiveOn(businessDate)`; la de mora para el texto del recargo es la del vencimiento de cada factura (D-288).
5. **Vigencia mínima "día siguiente" como Policy del ámbito**, sumada a `EffectiveDateNotRetroactivePolicy` (D-111): `CollectionReminderEffectiveFromNextDayPolicy` en el momento `COLLECTION_REMINDER_SETTINGS`, re-evaluada al aprobar (como `ProposalNotExpiredPolicy`).
6. **Sin motor de plantillas nuevo.** No hay Thymeleaf ni similar en `backend/pom.xml` (solo `spring-boot-starter-mail`, `:114`); cada tipo de aviso tiene un `ReminderMessageComposer` en Java que arma asunto, texto plano y HTML simple con `formatMoney` de servidor. Evita una dependencia para 8 plantillas.
7. **El tope diario cuenta solo mails de cobranza.** Los de verificación y cambio de contraseña siguen por `EmailService` (Brevo) y no pasan por el registro de entregas; el default 250 deja margen dentro de los ~300 diarios del plan gratuito.
8. **Endpoints del tema.** En `652d1bad` el caso de uso genérico existe pero **no está expuesto por REST** (solo `POST /late-payment-settings` y `PATCH /year-billing-templates/{id}/configuration`, `billing/controller/LatePaymentSettingsController.java:27-38`, `ProgramYearBillingTemplateController.java:100`). V2-18b expone `POST /billing-configuration/{scope}/topics/{topicKey}/changes` y `…/validation` y `GET …/versions` como describe [[Fase V2-06 - Configuración versionada]] §Endpoints **si V2-16 todavía no lo hizo**; si ya existen, solo suma el ámbito.

## Diseño técnico

### Paquetes

```
billing/configuration/        (+ CollectionReminderSettings, CollectionReminderScopeHandler, policies del ámbito)
billing/collections/reminder/
  domain/      ReminderStage, ReminderKind, ReminderFacts, ReminderInvoiceFact, ReminderDecision, ReminderCalendar, ReminderTrigger + estrategias, ReminderEmailPriority
  policy/      supresión, topes, CollectionReminderPolicySetsConfiguration
  step/        CollectionReminderPlanningStep (+ cron provisorio CollectionReminderPlanningJob)
  service/     ReminderFactsLoader, ReminderCadencePlanner, CollectionReminderImpactCalculator (18d2), OverdueContactSegment (18f)
  repository/  CollectionReminderRepository
  usecase/     GetCollectionReminderImpactUseCase (18d2), ListOverdueContactsUseCase (18f)
  controller/ dto/
billing/api/   CollectionReminderApplicabilityQuery, CollectionReminderSettingsQuery, StudentSegment
billing/events/ CollectionReminderPlannedEvent, OverdueContactListUpdatedEvent, EnrollmentWithdrawalRiskDetectedEvent
notification/delivery/
  domain/      NotificationDelivery, DeliveryChannel, DeliveryStatus (+ tabla de transiciones), EmailDispatchPlanner, DispatchDecision
  service/     NotificationDeliveryService, InAppDeliveryChannel, EmailDeliveryChannel, EmailDeliveryDispatchJob, ReminderMessageComposer (uno por ReminderKind)
  listener/    CollectionReminderNotificationListener, OverdueContactListNotificationListener
  controller/  SimulatedEmailController (perfiles local/demo)
shared/mail/   TransactionalEmailGateway, TransactionalEmail, EmailDeliveryReceipt, MockTransactionalEmailGateway
identity/api/  NotificationPreferenceQuery
academicstructure/api/ BusinessDayCalendar
```

PIT (`backend/pom.xml:287-306`) suma `billing.collections.reminder.domain.*`, `billing.collections.reminder.policy.*` y `notification.delivery.domain.*`; `MutationTestingConfigurationTest` exige que sean paquetes puros (sin Spring). `V2_BILLING_PACKAGES` de ArchUnit suma `billing.collections.reminder..`.

### Configuración (18b)

```java
public record CollectionReminderSettings(boolean emissionReminderEnabled, int daysAfterIssueReminder, int daysBeforeDueReminder,
        int daysAfterDueReminder, int daysBeforeSuspensionReminder, boolean suspensionNoticeEnabled,
        int postWithdrawalSummaryMonths, int minDaysBetweenEmails, int maxReminderEmailsPerMonth,
        LocalTime emailWindowStart, LocalTime emailWindowEnd, int dailyEmailCap,
        int contactListDaysOverdue, int contactListOverdueInstallments) implements ConfigurationValues {
    public static CollectionReminderSettings initial()   // true, 5, 1, 10, 1, true, 6, 3, 4, 09:00, 11:00, 250, 14, 2
    public ConfigurationScope scope()                    // COLLECTION_REMINDERS
}
```

Cambios en lo existente: `ConfigurationScope` suma `COLLECTION_REMINDERS`; `ConfigurationValues` suma el record a `permits` y a `@JsonSubTypes` (`ConfigurationValues.java:7-18`); `ConfigurationTopic` lo trata como global en el `switch` del constructor y de `key()` (`ConfigurationTopic.java:9-14`, `:41-46`); `BillingConfigurationReader` suma `findCollectionReminderSettingsEffectiveOn(LocalDate)` y `collectionReminderSettingsEffectiveOn(LocalDate)` (con `initial()` si no hay versión).

### Avisos y cadencia por defecto (18d1, 18d2, 18f)

| Aviso | `ReminderKind` | Cuándo (default) | In-app | Mail |
|---|---|---|---|---|
| (1) Emisión | `ISSUANCE_NOTICE` | día de emisión | sí | no (D-344) |
| (2) Emisión + 5 días | `AFTER_ISSUE_REMINDER` | `emisión + 5` si sigue impaga; solo el (3) si cae el mismo día o después | sí | sí (opt-out, D-340) |
| (3) Día antes del vencimiento | `BEFORE_DUE_REMINDER` | `vencimiento − 1`; el cuerpo avisa que desde el vencimiento corre el recargo diario | sí | sí (opt-out, D-340); el día no hábil se adelanta |
| (4) Vencimiento + 10 días | `AFTER_DUE_REMINDER` | `vencimiento + 10` (no depende de la gracia) | sí | sí |
| (5) Día antes de la suspensión | `BEFORE_SUSPENSION_REMINDER` | `fecha prevista de suspensión − 1` (D-306); solo inscripciones con regla de suspensión | sí | sí (exento de topes); el día no hábil se adelanta |
| Emisión con impagas | `DEBT_SUMMARY` | día de emisión de una cuota y hay otra impaga; reemplaza al (1) | sí | sí (exento de topes, D-347) |
| Inscripción `SUSPENDED` | `SUSPENSION_NOTICE` | solo el día de la transición (D-337, a confirmar); después **nada** (D-336) | sí | sí (exento) |
| Baja con deuda | `POST_WITHDRAWAL_SUMMARY` | día 1 de cada mes, 6 meses | sí | sí |

Los avisos son por cuota, pero se entregan como un único recordatorio por alumno por día (D-353). El corrimiento por día no hábil (D-342) mueve solo el mail; la in-app sale el día original. Cada aviso se reevalúa el día del envío (D-354). El "día de atraso" de F7/F8 sigue siendo `businessDate − (dueDate + gracia de la versión de mora vigente en dueDate)`, y el primero es el que V2-09a marca `OVERDUE`; la cadencia no lo usa.

### Tablas (borrador)

`collection_reminder` (billing, 18d1): `id, student_current_account_id, business_date, stage, kinds (jsonb), in_app boolean, email_kind, configuration_version_id, invoice_ids (jsonb, en orden de imputación), suppressed (jsonb: invoiceId + motivo), overdue_amount, upcoming_amount, unallocated_credit_amount, currency, created_at`; `unique (student_current_account_id, business_date)`.

`notification_delivery` (notification, 18c): `id, dedup_key, channel (IN_APP|EMAIL), category (COLLECTION_REMINDER|…), kind, priority, recipient_person_id, related_entity_type, related_entity_id, status (QUEUED|SENT|SENT_SIMULATED|SUPPRESSED|DEFERRED|DISCARDED|FAILED), status_reason, scheduled_for (date), not_before (timestamptz), attempts, provider_message_id, subject, body_text, body_html, sent_at, created_at`; `unique (dedup_key, channel)`; índice `(channel, status, scheduled_for)`; `status_reason` obligatorio para `SUPPRESSED`, `DEFERRED`, `DISCARDED`, `FAILED`.

`notification` (existente, `notification/entity/Notification.java:13-40`): suma `dedup_key varchar(120)` con índice único parcial (`where dedup_key is not null`); `NotificationType` suma `COLLECTION_REMINDER`, `OVERDUE_CONTACT_LIST`, `ENROLLMENT_WITHDRAWAL_RISK`.

### Operaciones, pasos y servicios

| Pieza | Paquete | Qué hace | Eventos |
|---|---|---|---|
| `CollectionReminderPlanningStep` | 18d1 | por cuenta con facturas abiertas: carga hechos, resuelve etapa, aplica Policies y cadencia, guarda `collection_reminder` | `CollectionReminderPlannedEvent(reminderId, accountId, personId, businessDate, stage, kinds, inApp, emailKind, priority)` |
| `CollectionReminderPlanningJob` | 18d1 | `@Scheduled(cron = "0 30 3 * * *", zone = "${app.timezone}")` + `@SchedulerLock(name = "CollectionReminderPlanningJob")`, después de los barridos de 03:00/03:01; se borra en V2-11a | — |
| `CollectionReminderNotificationListener` | 18d1 | `@ApplicationModuleListener` + `ProcessedEffectGuard`: arma el mensaje y llama a `NotificationDeliveryService` | — |
| `NotificationDeliveryService.enqueue(DeliveryRequest)` | 18c | in-app: crea `Notification` y la entrega `SENT`; mail: `QUEUED` para `scheduledFor` o `SUPPRESSED` (opt-out, sin mail verificado) | — |
| `EmailDeliveryDispatchJob` | 18c (franja), 18e (cupo) | `0 */10 9-11 * * MON-FRI` en `app.timezone`, ShedLock; solo días hábiles; toma `QUEUED`/`DEFERRED` de hoy, re-verifica, aplica `EmailDispatchPlanner`, envía por el puerto | — |
| `ReminderStageResolver.resolveStage(ReminderFacts, LocalDate)` | 18d1 | etapa más severa | — |
| `ReminderCadencePlanner.planToday(ReminderFacts, CollectionReminderSettings, ReminderHistory, ReminderCalendar, LocalDate) → ReminderDecision` | 18d1 | qué toca hoy (in-app, mail, kind), con corrimiento y topes | — |
| `CollectionReminderApplicabilityQuery.isStillApplicable(reminderId, LocalDate)` | 18d1 | ¿sigue habiendo algo recordable hoy en esa cuenta para ese kind? | — |
| `CollectionReminderImpactCalculator.countStudentsWithChangedSchedule(current, proposed, LocalDate)` | 18d2 | simula los próximos 30 días con las dos versiones y cuenta alumnos con algún aviso distinto | — |
| `OverdueContactSegment.findMembers(LocalDate, Pageable)` | 18f | criterio de D-339 | `OverdueContactListUpdatedEvent(businessDate, count, newCount)` |
| `WithdrawalRiskDetector` | 18f | suspendidas a ≤ 15 días del cierre | `EnrollmentWithdrawalRiskDetectedEvent` |

Consume (para cerrar o adelantar, no para la cadencia): `EnrollmentSuspendedEvent` (09d, aviso D-337), `EnrollmentWithdrawnForNonpaymentEvent` (09e) y la baja voluntaria de V2-03c1 (inicio del post-baja).

### Policies

| Policy | Momento | Regla | Violación / motivo | D |
|---|---|---|---|---|
| `CollectionReminderSettingsCoherencePolicy` | `COLLECTION_REMINDER_SETTINGS` | los cuatro `days…` entre 1 y 60; franja inicio < fin; tope ≥ 1; espaciado ≥ 1; máximo mensual ≥ 1; meses ≥ 0; umbrales ≥ 1 | `INVALID_COLLECTION_REMINDER_SETTINGS` | D-351 |
| `CollectionReminderEffectiveFromNextDayPolicy` | ídem (al proponer y al aprobar) | `effectiveFrom ≥ hoy + 1` | `EFFECTIVE_FROM_BEFORE_NEXT_DAY` | D-350 |
| `ReminderEligibleInvoicePolicy` | `REMINDER_PLANNING` | `ISSUED`, cobro `PENDING`/`OVERDUE`, tipo cuota o matrícula (ND solo listada) | motivo `NOT_REMINDABLE` | D-354, D-242, D-149 |
| `ReceiptUnderReviewSuppressesReminderPolicy` | ídem | sin comprobante `PENDING_REVIEW` ni `PAYMENT_UNDER_REVIEW` | `RECEIPT_UNDER_REVIEW` | D-346, D-186 |
| `PendingCancellationSuppressesReminderPolicy` | ídem | sin `AuthorizationRequest` pendiente de NC o cancelación sobre la factura | `PENDING_CANCELLATION_REQUEST` | D-247 |
| `SuspendedEnrollmentSilencesRemindersPolicy` (18f) | ídem | la inscripción de la factura no está `SUSPENDED` | `ENROLLMENT_SUSPENDED` | D-336 |
| `ReminderEmailSpacingPolicy` | ídem | último mail de recordatorio hace ≥ `minDaysBetweenEmails` (salvo exentos: el aviso (5), el resumen de deuda y el aviso de suspensión) | `SPACING` (se corre) | D-352 |
| `ReminderEmailMonthlyCapPolicy` | ídem | < `maxReminderEmailsPerMonth` en el mes (salvo exentos) | `MONTHLY_CAP` | D-352 |
| `PreDueEmailOptOutPolicy` | entrega (18c) | avisos (2) y (3) y preferencia apagada → no mail | `OPTED_OUT` | D-340 |
| `VerifiedEmailRequiredPolicy` | entrega (18c) | `Person.emailVerified` (`identity/entity/Person.java:101`) | `NO_VERIFIED_EMAIL` | D-354 |

### Endpoints

| Método y ruta | Rol | Paquete | Notas |
|---|---|---|---|
| `POST /billing-configuration/COLLECTION_REMINDERS/topics/COLLECTION_REMINDERS/changes` `{ values, effectiveFrom, changeReason }` | ADMINISTRATIVO (202 + `authorizationRequestId`), DIRECTOR (201) | 18b | ver decisión 8 |
| `POST /billing-configuration/COLLECTION_REMINDERS/topics/COLLECTION_REMINDERS/validation` | ADMINISTRATIVO, DIRECTOR | 18b | `violations[]` |
| `GET /billing-configuration/COLLECTION_REMINDERS/topics/COLLECTION_REMINDERS/versions` | ADMINISTRATIVO, DIRECTOR | 18b | historial |
| `POST /collection-reminders/impact` `{ values, effectiveFrom }` | ADMINISTRATIVO, DIRECTOR | 18d2 | `{ studentsWithChangedSchedule }` para el paso 2 |
| `GET /collection-reminders/contact-list?page=&size=&currency=` | ADMINISTRATIVO, DIRECTOR | 18f | "Para contactar" |
| `GET /me/notification-preferences` / `PUT` (existen en identity) | ALUMNO | 18g1 | se usa solo `PAYMENT_DUE_SOON`/`EMAIL` para cobranza |
| `GET /notification-deliveries/simulated?page=` | ADMINISTRATIVO, DIRECTOR; solo perfiles `local`/`demo` | 18c | buzón |

### Front (18g1, 18g2)

- **Componentes a usar** (contra `docs/context/components.md`): `Stepper` (`frontend/src/components/Stepper.jsx`) para los 2 pasos; el componente de comparación único Hoy / Nuevo / Diferencia que define V2-16 (si no existe al llegar acá, se crea en `components/` y V2-16 lo reutiliza); `StatCard`, `Table` + TanStack Table v8 8.21.3 con `SortableColumnHeader` (hoy en `components/alumno/`), el `ColumnFilter` único que D-220 sube a `components/` (hoy hay variantes en `components/alumno/AnioColumnFilter.jsx`, `EstadoColumnFilter.jsx`) y `StablePageHeight` para "Para contactar"; `checkbox` de shadcn (sumado en el piloto de mockups) para la preferencia; `EmptyState`, `Skeleton`.
- Montos con la tipografía del cuerpo y `tabular-nums`, nunca `font-mono`; 2 decimales.
- `frontend/src/lib/notificaciones.js` suma la traducción de `COLLECTION_REMINDER`, `OVERDUE_CONTACT_LIST`, `ENROLLMENT_WITHDRAWAL_RISK` (en 18d1, mismo PR que el tipo).

### Repositorios y excepciones

`CollectionReminderRepository` (`existsByAccountIdAndBusinessDate`, `findEmailHistory(accountId, from)`), `NotificationDeliveryRepository` (`findDispatchableForUpdate(date)` con `for update skip locked`, `countSentToday(category)`), `NotificationRepository` suma `existsByDedupKey`. Excepciones: `InvalidCollectionReminderSettingsException` (400), `EffectiveFromBeforeNextDayException` (400), `IllegalNotificationDeliveryStatusTransitionException` (409). Una violación de índice único al planificar o encolar se traduce a "ya hecho" (sin 500).

### Observabilidad

`info` por cuenta planificada (`cuenta, etapa, kinds, mail, motivos de supresión`), por envío (`entrega, kind, prioridad, estado, destinatario enmascarado`) y por diferimiento/descarte; `warn` si la planificación termina con fallas por fila, si el despacho llega a las 11:00 con pendientes, y por cada `FAILED` tras 3 intentos. Métricas: `billing.reminders.planned{stage,kind}`, `billing.reminders.suppressed{reason}`, `notification.emails{status,kind}`, `notification.emails.deferred` (dato para pasar a plan pago, D-343), gauge `billing.reminders.contact_list.size`. El resultado del paso queda en `BatchExecutionLog` hasta V2-11a. Soporte ve, por alumno, sus `collection_reminder` (qué se decidió y por qué) y sus `notification_delivery` (qué salió por cada canal).

## Migración

Número: **tomar el siguiente libre de `origin/develop` y `origin/master` al crear cada PR**; hoy `develop` llega a V103 y **V104–V107 están reservadas** (#194, #191, #196 y siguiente).

- **18b:** `alter table configuration_version` reemplazando los `check` de `scope` y de `ck_configuration_version_topic` (`V94__configuration_version.sql:3`, `:28-32`) para sumar `COLLECTION_REMINDERS` (global); `insert` de la versión 1 `EFFECTIVE` con `CollectionReminderSettings.initial()` y vigencia `current_date`, con el actor de migración del mismo modo que `V99__configuration_cutover.sql:31-37` (`migration_default_actor`; si ya no existe, el primer director activo) y `direct_publication = true`.
- **18c:** `create table notification_delivery (…)` con sus `check` e índices; `alter table notification add column dedup_key varchar(120)` + `create unique index … where dedup_key is not null`.
- **18d1:** `create table collection_reminder (…)` con `unique (student_current_account_id, business_date)` y FK a `student_current_account` y a `configuration_version`.

## Tests

Defaults de F1 y ejemplo base de los Flujos salvo que diga otra cosa. "Temporal" = integración con `MutableClock` que avanza día a día, corre los barridos reales (03:00, 03:01) y la planificación (03:30) y, en días hábiles, el despacho (09:00–11:00), con `BillingInvariantChecker.assertAllBillingInvariantsHold()` después de cada paso y también con `TZ=UTC`. Cada test lleva `@Tag("D-xxx")`. Las filas "a confirmar" van `@Disabled("D-xxx a confirmar")` hasta que Gabriel confirme. Invariantes nuevas (se suman a la [[Estrategia de pruebas - Motor de facturación v2]] en 18d1): **I-R1** a lo sumo un `collection_reminder` por cuenta y día; **I-R2** ningún mail de cobranza enviado por una factura `PAID`, `CANCELLED`, en revisión o con comprobante en revisión ese día; **I-R3** ningún mail enviado fuera de la franja ni en día no hábil; **I-R4** nunca más mails de cobranza enviados en un día que el tope vigente.

### V2-18a — Mockups

| # | Decisión | Dado | Cuando | Entonces | Herramienta |
|---|---|---|---|---|---|
| a01 | D-351, D-350 | tema "Avisos de cobranza" | se recorre el mockup | paso 1 con todos los campos de F1; paso 2 con tabla Hoy / Nuevo / Diferencia, impacto "N alumnos" y vigencia mínima mañana | revisión `ux-advisor` |
| a02 | D-359, D-345 | campanita y mails de ejemplo | se ven los avisos (1) a (5), el resumen de deuda, post-baja y suspensión (D-337) | textos en castellano, sin montos en el asunto, tono informativo; el aviso (3) menciona el recargo diario | revisión `ux-advisor` + Gabriel |
| a03 | D-339 | "Para contactar" en Cobranza | se filtra y ordena | TanStack Table con `ColumnFilter`, montos por moneda, acceso al legajo | revisión `ux-advisor` |
| a04 | D-355, D-357, D-358 | tablero de V2-19 en Financiero | se recorre | paneles con Recharts, "Ver como tabla", metas, delta mes a mes, mismos datos para director y administrativo | revisión `ux-advisor` |
| a05 | — | todos | claro/oscuro y 375 px | sin scroll horizontal; componentes reales (`mockups.html` de Vite), publicado como Artifact multiarchivo y nota en `Pantallas/` | checklist del skill `vidrio-liquido-mockup` |

### V2-18b — Política versionada

| # | Decisión | Dado | Cuando | Entonces | Herramienta |
|---|---|---|---|---|---|
| b01 | D-351, D-114, D-117 | administrativo | propone tope 280 vigente 4/3 | 202, versión `PROPOSED`, rige 250, aviso al director | Testcontainers + MockMvc |
| b02 | D-351, D-095 | director | aprueba el 3/3 / publica directo el 3/3 con vigencia 4/3 | `SCHEDULED`; con `MutableClock` el 4/3 `findCollectionReminderSettingsEffectiveOn` devuelve 280 | MutableClock + Testcontainers |
| b03 | D-350 | propuesta con vigencia = hoy; aprobada el mismo día de su vigencia | se envía / se aprueba | 400 `EFFECTIVE_FROM_BEFORE_NEXT_DAY` / 409 y sigue `PROPOSED` (o `EXPIRED` por D-180) | JUnit (Policy) + MockMvc |
| b04 | D-351 | `daysBeforeDueReminder` 0, `daysAfterIssueReminder` 61, franja 11–09, tope 0, espaciado 0 | validación | `violations[]` con cada campo | JUnit parametrizado + PIT |
| b05 | D-116 | propuesta pendiente | otra del mismo tema | 409 `PROPOSAL_ALREADY_OPEN`; convive con una de Mora | MockMvc |
| b06 | — | migración | se aplica sobre una base con V103 | existe la versión 1 `EFFECTIVE` con `initial()`; los `check` aceptan `COLLECTION_REMINDERS` y rechazan un tema con `program_id` | Testcontainers (migración) |
| b07 | D-110 | PRECEPTOR, ALUMNO, DOCENTE | proponen o consultan | 403 | MockMvc matriz |
| b08 | — | `CollectionReminderSettings` | JSON con tipo `COLLECTION_REMINDERS` | ida y vuelta por `ConfigurationValuesCodec` sin pérdida | JUnit |

### V2-18c — Entrega

| # | Decisión | Dado | Cuando | Entonces | Herramienta |
|---|---|---|---|---|---|
| c01 | D-343 | sin propiedad de proveedor | se envía un mail | lo toma `MockTransactionalEmailGateway`, no abre SMTP, `SENT_SIMULATED` con id `mock-…`, cuerpo guardado, log `info` con destinatario enmascarado | Testcontainers |
| c02 | D-340 | `PAYMENT_DUE_SOON`/`EMAIL` apagado | aviso (2) o (3) / aviso (4) | in-app `SENT` y mail `SUPPRESSED` `OPTED_OUT` / mail `QUEUED` | Testcontainers |
| c03 | D-354 | `emailVerified = false` | cualquier mail | `SUPPRESSED` `NO_VERIFIED_EMAIL`; in-app igual | Testcontainers |
| c04 | D-341 | recordatorio de una cuenta | se encola | único destinatario: el titular de la cuenta | Testcontainers |
| c05 | idempotencia | el mismo `CollectionReminderPlannedEvent` entregado dos veces | se procesa | una `Notification` y un mail (`unique (dedup_key, channel)`) | Testcontainers + registro de eventos |
| c06 | D-342 | mail para el martes 9/3 | despacho a las 08:59, 09:00 y 11:00 | no sale / sale / no sale | MutableClock + `TZ=UTC` |
| c07 | D-342, D-321 | sábado, domingo y un feriado cargado | despacho | no corre ningún envío | MutableClock |
| c08 | — | `DeliveryStatus` × eventos | cada par | tabla literal válidas e inválidas; inválida → 409 sin cambio | JUnit parametrizado exhaustivo + PIT |
| c09 | D-184 | el puerto falla | se envía | la entrega queda `FAILED` tras 3 intentos; nada de billing cambia | Testcontainers |
| c10 | — | perfil `prod` / `demo` | `GET /notification-deliveries/simulated` | 404 / 200 con la lista | MockMvc |
| c11 | — | `notification` y `shared.mail` | — | `shared` sin dependencias de features; `notification` solo usa `billing.events`/`billing.api`/`identity.api` | ArchUnit + `ModularityTest` |

### V2-18d1 — Planificador

| # | Decisión | Dado | Cuando | Entonces | Herramienta |
|---|---|---|---|---|---|
| d1-01 | D-359, D-344 | cuota base impaga; calendario de prueba sin días no hábiles | temporal 1/3 → 31/3 | avisos 1/3 (solo app), 6/3, 10/3 y 21/3 (los (1) a (4); el (5) es f01); mails 6/3, 10/3 y 21/3; ningún mail el 1/3; ningún aviso otro día | Temporal |
| d1-02 | D-359, D-346 | paga el 8/3 | temporal hasta 31/3 | solo los avisos del 1/3 y del 6/3 | Temporal |
| d1-03 | D-359 | matrícula emitida el 1/3 que vence el sábado 20/3 (sin regla de suspensión); calendario real | temporal | in-app 1/3, 6/3, 19/3 y 30/3; mails 8/3 (el 6/3 es sábado), 19/3 y 30/3; ningún aviso (5) | Temporal |
| d1-04 | D-342, D-359 | vence el lunes 13/4/2026 (día antes: domingo 12/4); con y sin feriado el 10/4 | se planifica | mail del aviso (3) el viernes 10/4 / el jueves 9/4; in-app el 12/4 | JUnit (`ReminderCalendar`) + MutableClock |
| d1-05 | D-359, D-342 | cuota base; calendario real (6/3 sábado, 21/3 domingo) | temporal | in-app 6/3 y 21/3; mails 8/3 y 22/3 | Temporal |
| d1-06 | D-359, D-288 | gracia 5 | temporal | el aviso (4) sale el 21/3 (vencimiento + 10, sin depender de la gracia) | Temporal |
| d1-07 | D-353, D-352 | cuota y matrícula que vencen el 11/3 | temporal marzo | ≤ 1 notificación y ≤ 1 mail por día, que nombran las dos; ≤ 4 mails de recordatorio en marzo; ninguno a < 3 días de otro | Temporal + I-R1 |
| d1-08 | D-354, D-242, D-052, D-247 | marzo `PENDING`, derecho de examen impago, borrador de abril, mayo con pedido de cancelación pendiente | se planifica | recordatorio solo con marzo; suprimidas con su motivo en `collection_reminder.suppressed` | Testcontainers |
| d1-09 | D-346, D-186 | marzo vencida, comprobante del 15/3 en revisión, rechazado el 26/3 | temporal 16/3 → 31/3 | sin aviso (4) el 21/3 y sin recuperarlo; listada "comprobante en revisión"; el aviso (5) del 30/3 la incluye | Temporal |
| d1-10 | D-097 | marzo ARS `OVERDUE` y curso USD `PENDING` | se planifica | un recordatorio, dos bloques, sin suma | Testcontainers |
| d1-11 | D-354, D-094 | marzo pagada y revertida el 20/3 | temporal | el 21/3 sale el aviso (4) | Temporal |
| d1-12 | D-089, D-140 | marzo con su ND, abril | se arma el recordatorio | orden: marzo, ND de marzo, abril | JUnit (`ReminderFacts`) |
| d1-13 | D-139 | 30.000,00 a favor y marzo 100.000,00 | se arma | "te faltan 70.000,00" | JUnit |
| d1-14 | D-350 | versión con el aviso (3) un día antes y otra con dos días antes vigente desde el 4/3 | temporal | aviso (3) el 9/3, no el 10/3 | MutableClock |
| d1-15 | idempotencia | la planificación corre dos veces el 5/3 | — | un `collection_reminder` y un evento por cuenta | Testcontainers |
| d1-16 | concurrencia | dos instancias del job | a la vez | ShedLock: una corre; I-R1 | hilos reales |
| d1-17 | D-354 | `isStillApplicable` | la cuota se paga después de planificar | devuelve falso para ese kind | Testcontainers |
| d1-18 | I-R1, I-R2, D-352 | secuencias aleatorias (emitir, pagar, subir comprobante, rechazar, revertir, cambiar configuración) durante 60 días | después de cada día | I-R1, I-R2; ≤ máximo mensual salvo exentos; espaciado salvo exentos | jqwik + MutableClock |
| d1-19 | — | `billing.collections.reminder` | — | Policies puras, sin `if` en el caso de uso, paso sin cron propio salvo el provisorio marcado | ArchUnit |
| d1-20 | — | PIT | `billing.collections.reminder.domain..`, `.policy..` | ≥ 90 % y fila en `docs/testing/local-test-log.md` | PIT local |
| d1-21 | D-359 | emisión 1/3 y vencimiento 7/3 / 5/3 | `ReminderCadencePlanner` | el aviso (2) coincide con el (3) el 6/3 / sería posterior al (3) del 4/3: sale solo el (3) | JUnit parametrizado + PIT |
| d1-22 | D-359 | `emissionReminderEnabled = false` | temporal 1/3 → 11/3 | sin aviso el 1/3; siguen el (2) y el (3) | Temporal |

### V2-18d2 — Resumen de deuda y contenido

| # | Decisión | Dado | Cuando | Entonces | Herramienta |
|---|---|---|---|---|---|
| d2-01 | D-347, D-344 | marzo (matrícula) vencida e impaga, abril emitida el 1/4 | se planifica el 1/4 | un mail `DEBT_SUMMARY` con marzo y su ND primero, abril después, saldo a favor y "Los pagos se aplican primero a lo más vencido"; sin los avisos (2) y (3) de abril | Temporal |
| d2-02 | D-347 | marzo pagada el 3/4 | temporal abril | abril con mails 6/4 y 9/4 (el 10/4 es sábado) | Temporal |
| d2-03 | D-347, D-352 | 4 mails de recordatorio en abril | 1/5 con deuda | el resumen sale | Temporal |
| d2-04 | D-344 | alumno al día | emisión 1/4 | in-app sin mail | Temporal |
| d2-05 | D-345, D-330, D-331, D-288 | mora 0,17 % diaria, gracia 5, cuota de 100.000,00 | mail del aviso (3) (10/3) | cuerpo con "después del 16/3 … 0,17 % por día desde el 11/3 (170,00 por día)"; la tasa es la de la versión vigente al vencimiento | JUnit (`ReminderMessageComposer`) + Testcontainers |
| d2-06 | D-345 | todos los `ReminderKind` | se componen | asunto sin montos; ninguno contiene "intimación", "estudio jurídico", "acciones legales" ni "último aviso" | JUnit parametrizado |
| d2-07 | D-345, D-306 | umbrales de suspensión cambiados a 2 facturas | mail de vencida | la línea de suspensión describe la regla vigente | Testcontainers |
| d2-08 | D-350 | 40 alumnos con cuota que vence el 11/3, propuesta con el aviso (3) dos días antes vigente 4/3 | `POST /collection-reminders/impact` el 2/3 | `studentsWithChangedSchedule = 40`; con propuesta igual a la vigente, 0 | Testcontainers + MockMvc |

### V2-18e — Despacho con cupo y prioridad

| # | Decisión | Dado | Cuando | Entonces | Herramienta |
|---|---|---|---|---|---|
| e01 | D-343 | 300 mails el 10/3 (40 del aviso (5), 260 del aviso (3)), tope 250 | despacho | 40 + 210 `SENT_SIMULATED`; 50 `DEFERRED` que salen el 11/3 | Temporal + I-R4 |
| e02 | D-343 | 50 del aviso (3) diferidos que no entran el 11/3 | 12/3 | `DISCARDED` `NO_LONGER_TIMELY`; la in-app ya se entregó | Temporal |
| e03 | D-343 | tope 1 y un mail de cada `ReminderKind` | `EmailDispatchPlanner` | sale el de mayor prioridad según el orden de F6 | JUnit parametrizado + PIT |
| e04 | D-354 | cuota pagada a las 08:30 del 10/3 | despacho 09:00 | `SUPPRESSED` `NO_LONGER_APPLICABLE` | MutableClock |
| e05 | — | el puerto falla 2 veces y después responde | despacho | `SENT_SIMULATED` en el 3.er intento dentro de la franja; con 3 fallas, `FAILED` y `warn` | Testcontainers |
| e06 | concurrencia | dos instancias del despacho | a la vez | `for update skip locked` + ShedLock: ningún mail enviado dos veces; I-R4 | hilos reales + Postgres |
| e07 | D-343 | tope cambiado de 250 a 280 aprobado el 3/3 | despacho del 4/3 | usa 280 | MutableClock |
| e08 | — | PIT | `notification.delivery.domain..` | ≥ 90 % | PIT local |

### V2-18f — Suspensión, baja y "Para contactar"

| # | Decisión | Dado | Cuando | Entonces | Herramienta |
|---|---|---|---|---|---|
| f01 | D-359, D-306, D-352 | cuota base impaga, suspensión prevista al cierre del 31/3 | temporal | aviso (5) el 30/3 (mail + in-app, exento de topes) aunque el (4) haya salido el 21/3; si paga el 29/3, no sale | Temporal |
| f02 | D-336, D-065 | carrera suspendida el 1/4 y curso con abril impaga | temporal 2/4 → 30/4 | nada de la carrera; el curso sigue su cadencia | Temporal + I-R2 |
| f03 | D-337 (a confirmar) | la carrera pasa a suspendida el 1/4 | `EnrollmentSuspendedEvent` | un aviso y un mail ese día; nada del 2/4 en adelante; con `suspensionNoticeEnabled = false`, nada | Temporal, `@Disabled("D-337 a confirmar")` |
| f04 | D-338, D-142 | baja por mora el 31/7 con 120.000,00 vencidos | temporal agosto → febrero | resúmenes 1/8 … 1/1; ninguno el 1/2 | Temporal |
| f05 | D-338 | la misma baja, paga todo el 15/9 | temporal | ningún resumen desde el 1/10 | Temporal |
| f06 | D-339 | A, C y D de F8 | planificación del 25/3 | lista = {A}; una notificación a Secretaría "1 alumno para contactar" | Testcontainers |
| f07 | D-339 | E con la cuota de marzo de la carrera y la del curso vencidas desde el 12/3 | consulta el 13/3 | E en la lista (2 cuotas vencidas) | Testcontainers |
| f08 | D-339 | A paga el 26/3 | consulta el 26/3 | A no está | Testcontainers |
| f09 | D-339, D-147 | suspendida, cierre del cuatrimestre 31/7 | 16/7 | aviso de riesgo de baja al director; una sola notificación aunque haya varias | Temporal |
| f10 | D-339 | lista vacía | planificación | ninguna notificación a Secretaría | Testcontainers |
| f11 | D-339 | `StudentSegment` | — | `OverdueContactSegment` implementa la interfaz pública de `billing.api` con nombre, parámetros y consulta paginada; ninguna clase de campañas existe | ArchUnit + JUnit |
| f12 | D-110 | PRECEPTOR, ALUMNO | `GET /collection-reminders/contact-list` | 403 | MockMvc matriz |
| f13 | D-359 | el aviso (4) cae el mismo día o después del (5) (suspensión próxima) | `ReminderCadencePlanner` | sale solo el (5) | JUnit + PIT |

### V2-18g1 — Front: configuración, preferencias y buzón

| # | Decisión | Dado | Cuando | Entonces | Herramienta |
|---|---|---|---|---|---|
| g1-01 | D-351 | administrativo en el tema | carga cambios y pasa al paso 2 | tabla Hoy / Nuevo / Diferencia solo con los campos cambiados resaltados; impacto "40 alumnos" | Vitest + RTL (MSW) |
| g1-02 | D-350 | fecha de vigencia | elige hoy | el selector no lo permite; mínimo mañana | Vitest + RTL |
| g1-03 | D-351 | director en Aprobaciones | abre la propuesta | la misma tabla comparativa; aprobar/rechazar con motivo | Vitest + RTL |
| g1-04 | D-340 | alumno en Mi perfil | apaga "Recordatorios antes del vencimiento por mail" | `PUT` con `PAYMENT_DUE_SOON`/`EMAIL = false`; los demás figuran "siempre activos" sin interruptor | Vitest + RTL |
| g1-05 | D-343 | perfil `demo` | abre Mails simulados | lista con estado, motivo y cuerpo | Vitest + RTL |
| g1-06 | — | pantalla | claro/oscuro y 375 px | sin scroll horizontal; montos sin `font-mono` | Playwright (si Q14 está) o verificación manual |

### V2-18g2 — Front: "Para contactar"

| # | Decisión | Dado | Cuando | Entonces | Herramienta |
|---|---|---|---|---|---|
| g2-01 | D-339 | lista con 3 alumnos ARS y 1 USD | se abre | columnas: alumno, días de vencida, cuotas vencidas, monto vencido por moneda, último aviso; montos `tabular-nums` | Vitest + RTL |
| g2-02 | D-220 | filtro por moneda y por cuotas vencidas | se filtra | `ColumnFilter` único, la tabla no salta (`table-fixed` + `colgroup`, `StablePageHeight`) | Vitest + RTL |
| g2-03 | D-339 | click en un alumno | — | navega al legajo / cuenta corriente | Vitest + RTL |
| g2-04 | D-339 | lista vacía | — | `EmptyState` "Nadie para contactar hoy" | Vitest + RTL |

## Partición en paquetes (estimación de la spec × 1,5; tope 150–200k)

| Orden | Paquete | Alcance | Tests | Depende de | Base → ×1,5 |
|---|---|---|---|---|---|
| 1 | **V2-18a** Mockups | F1–F9 + tablero de V2-19, `ux-advisor`, aprobación de Gabriel | a01–a05 | registro D-336…D-359 | ~110k → **~165k** |
| 2 | **V2-18b** Política versionada | ámbito, VO, Policies, handler, endpoints, migración | b01–b08 | V2-06a ✅ | ~90k → **~135k** |
| 3 | **V2-18c** Entrega | puerto + mock, `notification_delivery`, canales, preferencias, mail verificado, franja hábil, `BusinessDayCalendar`, `NotificationPreferenceQuery`, buzón (endpoint) | c01–c11 | 18b | ~120k → **~180k** |
| 3b | **Corte de 18c (15-oct, ~180k > 100k)** | **18c1:** puerto `TransactionalEmailGateway` + `MockTransactionalEmailGateway`, `identity.api` (`EmailRecipientLookup`, `NotificationPreferenceQuery`), `notification_delivery` + `Notification.dedup_key` (una migración), `DeliveryStatus` con su tabla, `NotificationDeliveryService.enqueue` (in-app y mail), `PreDueEmailOptOutPolicy` (criterio D-372 por fecha de envío) y `VerifiedEmailRequiredPolicy`, envío de una entrega por el puerto con 3 intentos. **18c2:** `BusinessDayCalendar` (`academicstructure.api`), `EmailDeliveryDispatchJob` (franja 09–11 y días hábiles, ShedLock), buzón `GET /notification-deliveries/simulated`. **c04** (único destinatario = titular de la cuenta) pasa a 18d1, porque necesita el `CollectionReminderPlannedEvent` y su listener. | 18c1: c01, c02, c03, c05 (a nivel de `enqueue`), c08, c09, c11 · 18c2: c06, c07, c10 | 18b | 18c1 ~100k · 18c2 ~70k |
| 4 | **V2-18d1** Planificador | hechos, avisos (1) a (4), corrimiento, colisión, supresión, agrupación, topes, `collection_reminder`, evento, listener, consulta de vigencia, I-R1/I-R2 | d1-01–d1-22 | 18c, V2-09a ✅ | ~130k → **~195k** (+~100k revisión) |
| 5 | **V2-18e** Despacho | cupo, prioridad, diferimiento, re-verificación, reintentos, I-R3/I-R4 | e01–e08 | 18d1 | ~80k → **~120k** |
| 6 | **V2-18d2** Resumen y contenido | resumen de deuda, línea de recargo diario y suspensión, impacto | d2-01–d2-08 | 18d1, V2-09b2, V2-09d | ~80k → **~120k** |
| 7 | **V2-18f** Suspensión, baja, "Para contactar" | aviso (5), etapas restantes, segmento, avisos al staff | f01–f13 | 18d2, V2-09d, V2-09e, V2-03c1 | ~120k → **~180k** |
| 8 | **V2-18g1** Front configuración, preferencias, buzón | | g1-01–g1-06 | 18a, 18b, 18d2, 18e, V2-16 | ~110k → **~165k** |
| 9 | **V2-18g2** Front "Para contactar" | | g2-01–g2-04 | 18a, 18f, V2-15 | ~70k → **~105k** |

Orden: 18a ∥ 18b → 18c → 18d1 → (18e ∥ 18d2 cuando estén V2-09b2/09d) → 18f (con V2-09e y V2-03c1) → 18g1 / 18g2. 18a, 18b, 18c y 18d1 no esperan nada del camino crítico del motor y pueden arrancar ya.

## Verificación

- `./mvnw clean verify` (y con `TZ=UTC`); PIT ≥ 90 % en `billing.collections.reminder.domain`, `billing.collections.reminder.policy`, `billing.configuration.policy` (las Policies nuevas) y `notification.delivery.domain`; fila en `docs/testing/local-test-log.md`.
- `BillingDecisionCoverageTest` exige los `@Tag` de D-336…D-359; filas nuevas en `docs/billing/decision-registry.md` con su columna Implementación; catálogo de Policies regenerado.
- Estrategia de pruebas actualizada con I-R1…I-R4 (en 18d1 y 18e).
- QA endpoint por endpoint (configuración, impacto, "Para contactar", buzón) y Karate.
- Demo (perfil `demo`, base del puerto 5433): emitir marzo → avanzar el reloj día a día → ver la campanita y el buzón de mails simulados el 1/3, 6/3, 10/3, 21/3 y 30/3; subir un comprobante el 15/3 → los avisos de esa cuota se frenan; aprobar un cambio de configuración → rige al día siguiente; dejar pasar el cierre del mes → silencio; ver "Para contactar" el 25/3.
- Front: `npm run lint` y `npm test`; revisión visual claro/oscuro y 375 px contra el mockup aprobado.

## Definición de hecho (además de §4 de la Estrategia de pruebas)

1. Tabla de tests del paquete completa y validada por el orquestador **antes** del código; cada fila con su test y su `@Tag`.
2. **PIT ≥ 90 %** en los paquetes de decisión de avisos (`billing.collections.reminder.domain`, `.policy`, `notification.delivery.domain`) y en las Policies nuevas de `billing.configuration.policy`; las exclusiones por mutante equivalente, con motivo.
3. Escenarios temporales adjuntos en el PR (línea de tiempo, jobs, resultado), con `TZ=UTC`.
4. I-R1…I-R4 corriendo después de cada paso de los escenarios del paquete.
5. Ningún mail real: el perfil por defecto usa el adaptador simulado; `git grep "JavaMailSender" -- backend/src/main/java/com/red_escuela/backend/notification` = 0.
6. `ModularityTest` sin violaciones nuevas (la línea base de `modulith-baseline/` no sube).
7. Front (18g1/18g2): mockup aprobado, componentes reales, lint y tests en verde, sin `font-mono` en montos.
8. Reporte de consumo de tokens y gaps a "Deuda técnica y gaps de QA".

## Riesgos y mitigaciones

| # | Riesgo | Mitigación |
|---|---|---|
| R-01 | El planificador lee el estado de cobranza viejo (`EnrollmentPaymentStatus` en enrollment) y V2-09d lo mueve | 18d1 no usa suspensión ni baja; todo lo que depende del estado de cobranza está en 18f, después de 09d |
| R-02 | Texto del recargo "mensual" contra D-330 | la línea de recargo entra en 18d2, que espera a V2-09b2 |
| R-03 | Cupo de mail insuficiente el día pico | tope + prioridad + diferimiento + métrica de diferidos medida con el simulado antes de elegir proveedor |
| R-04 | Aviso a quien ya pagó (pago imputado entre la planificación y el envío) | re-verificación por `CollectionReminderApplicabilityQuery` antes de cada mail (e04) |
| R-06 | Con cinco avisos fijos por cuota, los topes por alumno de D-352 (1 mail cada 3 días, 4 por mes) quedan redundantes salvo cuando se acumulan varias cuotas o inscripciones | D-352 queda como salvaguarda (a confirmar): un solo recordatorio por alumno por día (D-353), exentos el aviso (5), el resumen de deuda y el aviso de suspensión; si Gabriel la descarta se borran las dos Policies sin tocar la cadencia |
| R-07 | Endpoints genéricos de configuración inexistentes en `652d1bad` | 18b los crea si V2-16 no lo hizo (decisión técnica 8); coordinar con quien tome V2-16 |
| R-08 | `BusinessDayCalendar` duplicado con el que necesita la alerta de 3 días hábiles (D-268, V2-04) | uno solo en `academicstructure.api`; el primero que llega lo crea y el otro lo reutiliza |

## Preguntas abiertas

- **D-337 (a confirmar):** ¿sale el aviso único al suspenderse, con cómo levantar la suspensión, y después silencio? Recomendado: sí. *Bloquea:* solo f03 (va `@Disabled`).
- **D-352 (a confirmar):** con la cadencia de D-359 (5 avisos fijos por cuota) el tope de 1 mail cada 3 días y 4 por mes es redundante para una sola cuota y queda como salvaguarda para varias cuotas o inscripciones; exentos: aviso (5), aviso de suspensión y resumen de deuda. ¿Se mantiene o se descarta? *Bloquea:* nada (default implementado; tests de topes `@Tag("D-352")` con la caracterización).
- **Q18-1 — Rango de feriados.** La tabla de feriados existente (`academicstructure/entity/Holiday.java`) la carga el instituto; si un año no tiene feriados cargados, los mails salen en feriados nacionales. ¿Se precarga el calendario nacional? Recomendado: avisar en Configuración cuando el año siguiente no tiene feriados. *No bloquea.*

## Cambio del 16-oct-2026: se descartan los topes de D-352 (D-391, D-403)

Gabriel descartó los topes por alumno de D-352 (1 mail cada 3 días, 4 por mes). Quedan sin sustento: F3.4, las policies `ReminderEmailSpacingPolicy` y `ReminderEmailMonthlyCapPolicy`, el recorte `ReminderEmailCapTrimmer`, los campos `minDaysBetweenEmails` y `maxReminderEmailsPerMonth` de la política versionada y de los overrides, y el «topes por alumno» de D-351. Reemplazo (D-403): sin tope por cuota, pero **un único resumen diario por alumno** que reúne lo que vence o está vencido ese día; el resumen de deuda (D-347), el aviso previo y el aviso de suspensión siguen exentos. Corte: **V2-18h1** elimina los topes (migración que dropea las columnas) y **V2-18h2** implementa el resumen dentro del planificador de avisos (V2-18d1, que todavía no existe). Preguntas de producto abiertas para 18h2 (a llevar al cuestionario): ¿el resumen lista las cuotas con aviso programado ese día o toda la deuda impaga (D-353)?; con varias monedas o inscripciones, ¿un mail con bloques o varios?; si ese día solo toca un aviso, ¿sale el mail normal o un resumen de una línea?; ¿el aviso (3) «día antes del vencimiento» queda exento como el (5)?; ¿"activado o no" es un setting nuevo?

## Partición y DoR (21-oct)

Revisión previa (regla 7 del [[Protocolo de agentes]]) de **V2-18d1** (planificador que lee la lista libre por grupo de [[Fase V2-18b2 - Lista libre de avisos por grupo]]) y **V2-18h-2** (resumen diario único por alumno, D-403/D-391). Cruce contra el [[Registro de decisiones de facturación]] (D-336…D-408), las [[Lecciones de agentes (errores recurrentes)]] A–J y el código de `origin/develop` `f74f6f49` (PRs hasta #254; rutas relativas a `backend/src/main/java/com/red_escuela/backend/`). **Prevalece sobre las secciones F2–F4, "Avisos y cadencia por defecto", "Policies", "Tablas" y la tabla d1-xx de arriba donde las contradiga.**

### Decisión de orden: se fusionan 18d1 y 18h-2

D-353 ya exige un recordatorio por alumno y por día; D-403 solo cambia qué contiene y qué queda exento. Hacer 18d1 con la agrupación de D-353 y después reescribirla en 18h-2 sería pagar dos veces el mismo código (planificador, tabla y evento). **18h-2 desaparece como paquete:** sus reglas entran en 18d1b (dominio del resumen) y 18d1c (persistencia por alumno). La fusión supera los 100k, así que se parte en cinco subpaquetes.

### Estado real del código (verificado)

- **Configuración lista (#202, #218, #222, #253):** `BillingConfigurationReader.reminderScheduleFor(target, date)` (`billing/configuration/service/BillingConfigurationReader.java:122-131`) devuelve `ResolvedReminderSchedule` con lista ordenada, ids de las tres versiones y ajustes resueltos (`billing/configuration/domain/ResolvedReminderSchedule.java:5-6`). Plantilla D-359 en `ReminderSchedule.initial()` (`ReminderSchedule.java:17-25`).
- **Latentes que deja #253:** `ReminderNotice.firstDateFor` / `isBeforeDueDate` (`ReminderNotice.java:29-39`) y `ReminderMilestoneDates` (`ReminderMilestoneDates.java:6-20`), que **exige `suspensionDate` no nula** (`:11`). Nadie los usa en `main`; solo `ReminderScheduleResolverTest.java:153-159`. La expansión de repeticiones vivía en el `ReminderEmailCapTrimmer` borrado (`git show 54362cfc^:…/ReminderEmailCapTrimmer.java:38-55`): repetía `first + k·everyDays` mientras fuera **anterior** (`isBefore`) al hito `until`, por aviso y no por ocurrencia del alumno.
- **Validación de repeticiones:** `until = DUE_DATE` solo desde emisión o desde vencimiento con días < 0; `until = SUSPENSION` desde cualquier hito salvo suspensión (`billing/configuration/policy/ReminderNoticeRules.java:116-120`).
- **Entrega lista (#228, #231):** `NotificationDeliveryService.enqueue(DeliveryRequest)` con dedup `(dedup_key, channel)` (`V113__notification_delivery.sql:26`); `DeliveryRequest` lleva **un solo** `emailPrecedesDueDate` por pedido (`notification/delivery/service/DeliveryRequest.java:9-10`), que `PreDueEmailOptOutPolicy` usa para el opt-out (`notification/delivery/policy/PreDueEmailOptOutPolicy.java:17`). `DeliveryCategory` solo tiene `COLLECTION_REMINDER` (`DeliveryCategory.java:4`); `NotificationType.COLLECTION_REMINDER` ya existe (`notification/entity/NotificationType.java:37`) pero **no tiene traducción** en `frontend/src/lib/notificaciones.js`. Despacho solo en días hábiles 09–11 con franja fija `EmailDispatchWindow.STANDARD` (`notification/delivery/service/EmailDeliveryDispatchJob.java:32,42`; franja configurable = deuda #47, 18e).
- **No existe nada de `billing.collections.reminder`**, ni `collection_reminder`, ni evento, ni listener, ni arnés temporal día a día (los ITs con `MutableClock` fijan fechas; no hay un bucle que corra barridos + planificación).
- **Horarios de los jobs:** barrido de vencidas 03:00 (`billing/service/InvoiceOverdueSweepService.java:49`), estado de inscripción 03:01 (`billing/service/EnrollmentBillingComplianceSweepService.java:61`), **emisión de cuotas a las 04:00 de los días 1 a 5** (`billing/service/MonthlyInstallmentIssuanceJob.java:72`). El cron de 03:30 de esta spec corre **antes** de que existan las cuotas del día.
- **Suspensión:** no existe la fecha prevista de V2-09d (D-306). Hoy suspende el legado por umbrales `suspensionAfterDays` / `suspensionAfterInvoiceCount` de `LatePaymentTerms` (`billing/service/EnrollmentBillingComplianceRowProcessor.java:85-92`), con el estado en `billing/entity/EnrollmentPaymentStatus.java`.
- **Inscripción de la factura:** por línea, `InvoiceLine.programEnrollmentId` / `courseEnrollmentId` (`billing/invoice/domain/InvoiceLine.java:64,67`). `BillingEnrollmentFacts` tiene `programId` pero **no `courseId`** (`enrollment/api/BillingEnrollmentFacts.java:8`; `enrollment/service/RepositoryBillingEnrollmentLookup.java:38` pasa `null`), así que hoy no se puede resolver la excepción por curso. La modalidad pago único / mensual del curso (D-361) sigue sin existir (`academicstructure/entity/Course.java`): todos los cursos se tratan como mensuales (R-1 de 18b2).
- **Comprobantes y pedidos:** `bank_transfer_receipt.status = 'PENDING_REVIEW'` (`billing/entity/BankTransferReceipt.java:17,29,40`), `invoice.payment_status = 'PAYMENT_UNDER_REVIEW'` (`billing/invoice/domain/InvoicePaymentStatus.java`) y pedidos abiertos por factura en `authorization_request_invoice` (`V121__authorization_request_invoice.sql:1-5`). Titular: `InvoiceCreditAccessService.findAccountOwnerPersonId` (`billing/invoice/service/InvoiceCreditAccessService.java:42`).
- **Guardarraíles que muerden acá:** `billing.collections` es paquete v2 (`architecture/ArchitectureRules.java:54`) y `billingV2DoesNotDependOnLegacyBilling` le prohíbe `billing.entity/repository/service` (`ArchitectureRules.java:369-377`): **no se puede usar `BankTransferReceiptRepository` ni `EnrollmentPaymentStatus`** desde el planificador (consulta nativa propia o puerto). `NotificationDeliveryBoundaryTest.java:43-47` prohíbe que `notification.delivery..` importe `billing..`: el listener va en `notification/` (como `LateFeeNotificationListener`), no en `notification/delivery/`.
- **Registro del repo** (`docs/billing/decision-registry.md`): **faltan las filas D-336, D-346, D-347 y D-353** (están en Obsidian). Lección A: se copian en el primer PR que las cite en un `@Tag`, no se inventan.

### Contradicciones detectadas y cómo se resuelven

| # | Contradicción | Resolución |
|---|---|---|
| K-1 | `collection_reminder` con `unique (student_current_account_id, business_date)` (§Tablas) vs D-353 "un recordatorio por alumno… dos monedas, dos bloques": la cuenta es **por moneda** (D-144), así que la clave de la spec manda dos mails a quien debe en ARS y USD | **Por registro (D-353, D-097):** clave `(student_id, business_date)`; los bloques por moneda van dentro de la fila |
| K-2 | Cron 03:30 vs emisión a las 04:00 de los días 1–5: el aviso (1) "día de emisión" y el resumen de deuda del día no tienen camino; además la matrícula y las cuotas de alta se emiten durante el día | Técnica: el planificador corre a las **05:00** (`0 0 5 * * *`, ShedLock). Para lo emitido después de la corrida, pregunta **4h** |
| K-3 | `ReminderMilestoneDates` exige `suspensionDate` y 18d1 no tiene fecha de suspensión (V2-09d no existe; R-01 dice que 18d1 no usa suspensión) | Técnica: `suspensionDate` pasa a opcional; un aviso con hito `SUSPENSION` sin fecha no genera ocurrencias (el aviso (5) sigue en 18f). La repetición "hasta la suspensión" sin fecha es la pregunta **4g** |
| K-4 | F3.4, `ReminderEmailSpacingPolicy`, `ReminderEmailMonthlyCapPolicy`, d1-07 ("≤ 4 mails… ninguno a < 3 días") y d1-18 ("≤ máximo mensual") | **Por registro (D-391, D-403):** sin topes; d1-07 y d1-18 se reescriben (abajo). No se crea ninguna de las dos policies |
| K-5 | Diseño con `ReminderTrigger` por kind (`EmissionTrigger`, `AfterIssueTrigger`…) y `ReminderKind` fijo vs la lista libre de D-368 (tipo de mensaje independiente del hito, repeticiones) | **Por registro (D-368):** el planificador recorre `ResolvedReminderSchedule.notices()`; un solo expansor de ocurrencias por aviso, sin una estrategia por tipo. `ReminderMessageType` reemplaza a `ReminderKind` (como dice 18b2) |
| K-6 | F2.7 y d1-04: el mail del aviso (3) del domingo 12/4 (vence lunes 13/4) se **adelanta** al viernes 10/4. D-342 dice: "se corre al hábil siguiente; si ese hábil es **posterior** al vencimiento, se adelanta al hábil anterior", y su ejemplo manda el mail el día del vencimiento (13/4) y solo con feriado el 13/4 el viernes 10/4 | **Por registro (D-342):** regla única para todo aviso: hábil siguiente; si queda posterior al vencimiento, hábil anterior. d1-04 pasa a: sin feriado el mail sale el **lunes 13/4**; con feriado el 13/4, el viernes 10/4. Se le informa a Gabriel (cambia una regla escrita en la spec) |
| K-7 | Colisión "(2) el mismo día o después del (3) → solo el (3)" y "(4)/(5)" (F2.5, F3.2, d1-21, f13): estaba escrita para los 5 avisos fijos de D-359; con D-368 hay N avisos de cualquier tipo y con D-403 los del mismo día ya se juntan en un resumen | Pregunta **4i** |
| K-8 | `DeliveryRequest.emailPrecedesDueDate` es un booleano por pedido; un resumen diario mezcla ocurrencias previas y posteriores al vencimiento, y D-372 juzga **cada ocurrencia** por su fecha (lección D) | Pregunta **4f** |
| K-9 | Una sola versión de configuración por fila (`configuration_version_id`) vs `ResolvedReminderSchedule` con tres ids y una lista distinta por factura (lección C, #218) | Técnica: cada ítem del resumen guarda `scheduleVersionId`, `exceptionVersionId`, `groupVersionId` y `globalSettingsVersionId` de su factura |
| K-10 | D-343 fija la prioridad por tipo de aviso; un resumen tiene varios | Técnica (para 18e): la prioridad del resumen es la mayor de sus ítems; se guarda en el sobre |
| K-11 | D-347 (vigente) suprime los avisos (2) y (3) de la cuota nueva mientras la anterior siga impaga; la spec lo deja en 18d2. Entre 18d1 y 18d2 la cuota nueva tendrá sus propios avisos (juntados en el resumen) | Se mantiene el corte de la spec (18d2). Sin datos productivos (al 9-oct todo es local/demo) el desfasaje es aceptable; d1-xx no lo prueban y d2-01 lo cubre |
| K-12 | La spec ubica `CollectionReminderNotificationListener` en `notification/delivery/listener/` | Por guardarraíl: en `notification/` (`NotificationDeliveryBoundaryTest.java:43-47`) |
| K-13 | §Migración habla de V104–V107 | Ver "Migraciones" abajo |

### Decisiones técnicas que fija esta DoR (sin pregunta de producto)

1. **Ocurrencia = (factura, `noticeKey`, fecha)**, calculada por elemento: primera fecha = hito + días; repeticiones `first + k·everyDays` mientras sean **anteriores** al hito `until` (mismo criterio que el código revisado de #218). Una ocurrencia anterior a la emisión no sale (decisión técnica 5 de 18b2).
2. **El planificador del día D** junta, por alumno: las ocurrencias **in-app** con fecha D y las ocurrencias de **mail** cuya fecha corrida por D-342 es D (solo si D es hábil). Así un aviso del sábado corrido al lunes y los del lunes salen en **un** mail (D-403), y el resumen se re-evalúa con los hechos del día del envío (D-354). Lo suprimido no se recupera (D-346).
3. **"Previo al vencimiento"** se calcula por ocurrencia con la fecha **del envío** del mail (corrida), no con la del aviso (D-372, lección D).
4. **Configuración:** la del día de planificación (D-350), una resolución por factura según su inscripción (`PROGRAMS` + `programId` o `MONTHLY_COURSES` + `courseId`).
5. **Lectura:** consultas nativas o JPQL propias en `billing.collections.reminder.repository` sobre `invoice`, `invoice_line`, `bank_transfer_receipt`, `authorization_request_invoice`/`authorization_request`; inscripciones por un puerto nuevo en lote `enrollment.api.EnrollmentReminderTargetLookup` (`programId`/`courseId` y, según 4g, estado de suspensión), sin N+1. Nunca `billing.entity`/`billing.repository`.
6. **Evento** `billing.events.CollectionReminderPlannedEvent(reminderId, studentPersonId, businessDate, inAppItems, emailItems, emailPriority)` con valores (números de factura, conceptos, `Money` por moneda, vencimiento, tipo de mensaje, `precedesDueDate` por ítem); nunca entidades.
7. **Calendario:** el dominio recibe los días no hábiles como dato (puro, PIT); el paso los lee de `academicstructure.api.BusinessDayCalendar`.
8. **Sin endpoints nuevos** en 18d1: el contrato OpenAPI (`config/OpenApiSnapshotTest`) no cambia, salvo lo que diga 4e. Cualquier otro cambio del snapshot es un defecto: se frena y se pregunta (solo `POST /payments`, #253 y 07b2b4 tienen `contract-break-approved`).

### Subpaquetes

| Orden | Paquete | Alcance exacto | Tests (inglés, con `@Tag`) | Depende de | Migración | Base → ×1,5 |
|---|---|---|---|---|---|---|
| 1 | **V2-18d1a** Ocurrencias por factura (dominio puro) | `billing/collections/reminder/domain/`: `ReminderInvoiceFact` (tipo, estados, fechas, moneda, saldo, inscripción, comprobante en revisión, pedido abierto), `ReminderOccurrence`, `ReminderOccurrenceExpander` (decisión técnica 1, por elemento), `ReminderEmailDateShifter` (D-342 según K-6), `ReminderImputationOrder` (D-089/D-140: más vencida primero, ND debajo de su factura). `billing/collections/reminder/policy/`: `ReminderEligibleInvoicePolicy` (D-354, D-242, D-052, D-149, D-131: solo `MONTHLY_INSTALLMENT` y `ENROLLMENT_FEE` emitidas con cobro `PENDING`/`OVERDUE`; `LATE_FEE` solo listada), `ReceiptUnderReviewSuppressesReminderPolicy` (D-346, D-186), `PendingCancellationSuppressesReminderPolicy` (D-247). Cambio en `billing/configuration/domain/ReminderMilestoneDates.java:6-12` (suspensión opcional, K-3) y `ReminderNotice.java:29-39` (ocurrencias). PIT: sumar `billing.collections.reminder.domain.*` y `.policy.*` a `targetClasses` del `pom.xml`. Catálogo de policies regenerado (lección J). Filas D-346 y D-353 copiadas al registro del repo | `expandsEachRepetitionUntilTheMilestoneExclusive`, `repetitionCrossingTheDueDateIsJudgedPerOccurrence` (lección D), `suspensionMilestoneWithoutDateYieldsNoOccurrence`, `occurrenceBeforeIssueDateIsDropped`, `emailOnSaturdayMovesToMonday`, `emailMovingPastTheDueDateGoesBackToThePreviousBusinessDay` (d1-04 corregido por K-6, con y sin feriado), `inAppNeverMoves`, `mostOverdueFirstAndDebitNoteBelowItsInvoice` (d1-12), `onlyIssuedInstallmentsAndEnrollmentFeesAreRemindable` (parametrizado por `InvoiceType` × estados, d1-08 puro), `receiptUnderReviewSuppresses`, `paymentUnderReviewSuppresses`, `pendingCancellationSuppresses`, `afterDueNoticeIgnoresGrace` (d1-06 puro). **Sabotajes:** cambiar `isBefore` por `!isAfter` en la repetición, invertir el corrimiento, quitar `PAYMENT_UNDER_REVIEW`: cada uno debe romper un test. PIT ≥ 90 % | — (todo mergeado) | no | ~45k → **~68k** |
| 2 | **V2-18d1b** Resumen diario por alumno (D-353 + D-403, dominio puro) | `DailyReminderDigest` y `DailyReminderDigestPlanner.planFor(studentFacts, resolvedSchedules, businessDate, nonBusinessDays)`: junta ocurrencias del día por canal (decisión técnica 2), arma el contenido según **4a/4c**, bloques por moneda sin sumar (D-097), saldo a favor que no alcanza (D-139), "comprobante en revisión" (D-346), exentos según **4d**, opt-out por ítem según **4f**, colisión según **4i**, prioridad del resumen (K-10), interruptor según **4e**. `CollectionReminderPlannedEvent` y sus ítems en `billing/events/`. Filas D-403/D-391 citadas; D-353 del registro del repo | `oneDigestPerStudentPerDayWithAllItsInvoices` (d1-07 reescrito: "un alumno con cuota y matrícula que vencen el 11/3 recibe a lo sumo una in-app y un mail por día, que nombran las dos; sin tope mensual ni espaciado", D-353/D-391/D-403), `twoCurrenciesTwoBlocksNeverSummed` (d1-10), `shortCreditShowsWhatIsMissing` (d1-13), `saturdayAndMondayOccurrencesShareOneMondayEmail`, `noDigestOnADayWithoutOccurrences`, `digestPriorityIsTheHighestOfItsItems`, más los de 4a–4i según las respuestas. **Sabotajes:** clave por cuenta en vez de alumno; ordenar por emisión; sumar monedas | 18d1a; **respuestas 4a, 4c, 4d, 4e, 4f, 4i** | no | ~35k → **~53k** |
| 3 | **V2-18d1c** Hechos, persistencia y paso nocturno | `CollectionReminderFactsLoader` (decisión técnica 5, por página de alumnos), `enrollment.api.EnrollmentReminderTargetLookup` + implementación en `enrollment/service/` (aditivo; suma `courseId`), `CollectionReminder` (entidad) + `CollectionReminderRepository`, `CollectionReminderPlanningStep` (una transacción por alumno, una violación de índice único = "ya hecho"), `CollectionReminderPlanningJob` (05:00, ShedLock, K-2; provisorio hasta V2-11a), publicación del evento, `info`/`warn` y métricas de §Observabilidad sin los motivos de tope. Si 4e = A: campo `dailyDigestEnabled` en `CollectionReminderSettings` / `ReminderSendingOverrides` + DTOs + backfill en la misma migración | `planningTwiceTheSameDayKeepsOneReminderAndOneEvent` (d1-15), `twoJobInstancesRunOnce` (d1-16, hilos reales), `suppressedInvoicesKeepTheirReason` (d1-08 IT: marzo, derecho de examen, borrador de abril, mayo con pedido abierto), `courseInvoiceResolvesTheCourseException`, `programInvoiceResolvesTheProgramException`, `courseEnrollmentFactsCarryTheCourseId`, `plannerRunsAfterTheMonthlyIssuance`, `oneRowPerStudentAcrossCurrencies` (K-1), `migrationCreatesTheTableWithItsConstraints`. Con 4e = A: `settingsRoundTripKeepsDailyDigestFlag` y snapshot OpenAPI con el campo opcional. **Sabotaje:** quitar el `unique (student_id, business_date)` debe romper d1-15 | 18d1b | **sí** (`collection_reminder`, ver abajo) | ~55k → **~83k** |
| 4 | **V2-18d1d** Entrega del resumen | `notification/CollectionReminderNotificationListener` (`@ApplicationModuleListener` + `ProcessedEffectGuard`, como `notification/LateFeeNotificationListener.java`), `CollectionReminderMessageComposer` básico en castellano (asunto sin montos, D-345 parcial; la línea del recargo diario y la de suspensión siguen en 18d2), `DeliveryRequest` con dedup `collection-reminder:{studentId}:{fecha}` y prioridad; `billing.api.CollectionReminderApplicabilityQuery.isStillApplicable(reminderId, date)` para 18e; traducción `COLLECTION_REMINDER` en `frontend/src/lib/notificaciones.js` (texto y severidad, mismo PR) | `onlyTheAccountHolderReceivesTheReminder` (c04, D-341), `sameEventTwiceCreatesOneNotificationAndOneEmail` (c05 a nivel de listener), `optedOutPreDueItemsFollowTheAnswerTo4f` (D-340/D-372), `subjectNeverContainsAmounts`, `stillApplicableIsFalseOncePaid` (d1-17), test de Vitest de la traducción. **Sabotaje:** dedup por factura en vez de por alumno y día | 18d1c (evento publicado); puede ir en paralelo a 18d1c si el evento de 18d1b ya está mergeado y se prueba con eventos publicados a mano | no | ~40k → **~60k** |
| 5 | **V2-18d1e** Escenarios temporales e invariantes | Arnés `ReminderTimelineHarness` (test): `MutableClock` día a día, corre 03:00, 03:01, emisión 04:00 (días 1–5), planificación 05:00 y despacho 09:00–11:00 en hábiles, con `BillingInvariantChecker.assertAllBillingInvariantsHold()` tomando la línea base **antes** del escenario (lección B) y también con `TZ=UTC`; invariantes **I-R1** (≤ 1 `collection_reminder` por **alumno** y día) e **I-R2** (ningún mail por factura pagada, cancelada, en revisión o con comprobante en revisión ese día) en el checker y en la Estrategia de pruebas; jqwik | `baseInstallmentTimeline` (d1-01 sin el (5)), `paidOnTheEighthStopsAfterTheSixth` (d1-02), `enrollmentFeeDueOnSaturdayRealCalendar` (d1-03), `realCalendarMovesOnlyTheEmail` (d1-05), `graceDoesNotMoveTheAfterDueNotice` (d1-06), `receiptUnderReviewSilencesWithoutRecovery` (d1-09; la parte del (5) del 30/3 pasa a f01), `chargebackBringsBackTheAfterDueNotice` (d1-11), `nextDayVersionChangesTheBeforeDueDate` (d1-14), `issuanceNoticeCanBeDisabledByRemovingIt` (d1-22: con D-368 no hay `emissionReminderEnabled`; se quita el aviso de emisión de la lista), `exceptionScheduleAppliesOnlyToItsProgram`, `repeatedNoticeMergesIntoTheDailyDigest` (repetición cada 7 días + otra cuota el mismo día), jqwik `randomDaysKeepOneDigestPerStudentAndNoEmailForSettledInvoices` (d1-18 sin topes: emitir, pagar, subir y rechazar comprobante, revertir, cambiar configuración, 60 días). Clases con `@SlowTest` si pasan de 30 s (guardarraíl 6); procesos globales siempre acotados por alumno (lección I, `testsDoNotRunGlobalProcessesUnscoped`) | 18d1c, 18d1d | no | ~55k → **~83k** |

Total ≈ 230k base → **~347k con ×1,5** (la spec estimaba 18d1 en ~195k sin el resumen ni el arnés temporal, que no existe). Presupuesto por la regla del 10-oct: (base + 100k de lectura de billing) × 1,5 por subpaquete, pero el encargo de cada uno lista los archivos de arriba para no recorrer billing entero (regla de eficiencia 2). No mueve plata: revisión Sonnet; la de ~100k por las reglas de supresión se hace en 18d1b y 18d1c con Opus acotado al diff. Modelo de los implementadores: Sonnet medio.

**Orden de merge:** 18d1a → 18d1b → 18d1c → (18d1d ∥ 18d1e arranca cuando 18d1d mergea) → 18e, 18d2. 18d1a es el único lanzable ya.

### Migraciones

- Solo **18d1c** migra. En `develop` la última es V127 (V122, V124 y V125 son huecos; V125 permanente) y **07b2b4 reserva V128** (drop de `Scholarship`). 18d1c toma **V129** (o el siguiente libre al abrir el PR). Sin `outOfOrder`, el número tiene que ser mayor que todo lo aplicado: si 18d1c mergea antes que 07b2b4, 07b2b4 queda con V128 detrás de V129 y no puede mergear sin renumerar. **El orden de merge decide:** el segundo renumera antes de mergear (nunca una migración mergeada).
- Borrador: `create table collection_reminder (id bigserial primary key, student_id bigint not null references student (id), business_date date not null, in_app_items jsonb not null, email_items jsonb not null, email_scheduled_for date, email_priority int, suppressed jsonb not null default '[]', created_at timestamptz not null default now(), constraint uq_collection_reminder_student_day unique (student_id, business_date), constraint ck_collection_reminder_email check ((jsonb_array_length(email_items) = 0) = (email_scheduled_for is null)))`. Los ids de versión van por ítem (K-9), sin FK a `configuration_version` (versiones inmutables; una FK obligaría a limpiar esta tabla en los tests que borran versiones). Con 4e = A, en la misma migración: `update configuration_version set config_values = config_values || '{"dailyDigestEnabled": true}' where scope = 'COLLECTION_REMINDERS'`.

### Consumidores y sembradores a revisar (lecciones H, I, J)

- **H:** tests que borran filas que la tabla nueva referencia: `billing/operation/BillingOperationPipelineIntegrationTest.java:133-134`, `billing/reporting/service/BillingDashboardGoalsCircuitIT.java:94-95`, `billing/reporting/service/AbstractMonthlyMetricsIT.java:62`, y los que borran alumnos (`grep -rn "delete from student"` en `src/test`). `BillingInvariantChecker` (I-R1/I-R2) corre en muchos ITs: tiene que pasar con la tabla vacía. `BillingTestFixtures` no siembra la tabla. El cambio de `ReminderMilestoneDates` toca `ReminderScheduleResolverTest.java:153-159`. El puerto de inscripción nuevo no modifica `BillingEnrollmentFacts` (sus 2 `new` en `RepositoryBillingEnrollmentLookup.java` quedan igual).
- **I:** antes de empujar, toda la carpeta `src/test/java/com/red_escuela/backend/architecture/` (`ArchitectureTest` con `billingV2DoesNotDependOnLegacyBilling`, `NotificationDeliveryBoundaryTest`, `QualityRulesTest`, `TestSuiteRulesTest`, `UseCaseBranchingTest`, `SurefireDiscoversEveryTestClassTest`, `StateTransitionCoverageTest`) con `allowStoreUpdate=false`, más `ModularityTest` (línea base sin subir).
- **J:** cada policy nueva regenera `docs/billing/policy-catalog.md` (`billing/catalog/PolicyCatalogTest`); correr `billing/catalog/` y `billing/invoice/domain/` completos. **No** se agregan métodos públicos a `Invoice` (choca con `IssuedInvoiceImmutabilityTest`): los hechos salen de consultas. `MutationTestingConfigurationTest` exige que `reminder.domain` y `reminder.policy` sean puros. `BillingDecisionCoverageTest` exige que cada `@Tag("D-xxx")` exista en el registro del repo.

### Decisiones de producto que faltan (cuestionario para Gabriel)

Las 4a–4f de la nota de V2-18h, reformuladas, más tres nuevas (4g–4i). **4b** se resuelve con el registro y solo se confirma.

- **4a. ¿Qué lista el resumen diario?** D-403 dice "reúne todo lo que vence o está vencido ese día"; D-353 dice "agrupa todas sus facturas impagas en orden de imputación".
  - A) Solo las facturas con un aviso programado ese día.
  - B) **Recomendada:** toda la deuda recordable del alumno en orden de imputación, con las del día destacadas. Cumple D-353 y D-089: el pago va a lo más vencido y no conviene invitar a pagar solo la del aviso.
  - C) Las del día y una línea con el total de lo demás.
  - En los tres casos, un día sin ningún aviso programado no sale nada.
- **4b. Varias monedas o inscripciones.** A) **Recomendada, ya resuelta por D-353 y D-097:** un mail y una in-app, con un bloque por moneda y sin agrupar por inscripción (manda el orden de imputación). B) Un mail por moneda. C) Un mail por inscripción.
- **4c. Si ese día toca un solo aviso.** A) **Recomendada:** sale el mensaje propio de ese tipo (p. ej. "por vencer"), con el formato de siempre. B) Siempre el formato de resumen. C) Un resumen de una línea. Con varios avisos, el asunto es el del aviso más severo.
- **4d. ¿Qué es "el aviso previo" que D-403 deja exento, y qué quiere decir exento?**
  - A) **Recomendada:** es el aviso previo a la suspensión, el (5), como en D-343 y D-352. Exento quiere decir que sale en su propio mail aunque ese día haya resumen. No afecta a 18d1 (llega con 18f).
  - B) Es el aviso (3), previo al vencimiento: sale aparte del resumen, y ese día puede haber dos mails.
  - C) Los dos.
- **4e. El interruptor de D-403 ("activado o no").**
  - A) **Recomendada:** un campo nuevo en el tema global "Avisos de cobranza" (`dailyDigestEnabled`, activado por defecto). Apagado, cada aviso de cada cuota sale en su propio mail, como dice D-391. Es un campo opcional nuevo en el contrato (aditivo, sin rotura) y se carga en la misma migración de 18d1c.
  - B) También por grupo y por excepción (D-369). Choca con que el resumen mezcla grupos: no hay una sola respuesta para un alumno de carrera y de curso.
  - C) Sin interruptor: siempre activo, y D-403 se corrige.
- **4f. Mails apagados (D-340) y un resumen que mezcla avisos previos y posteriores al vencimiento** (D-372 juzga cada envío por separado).
  - A) **Recomendada:** el mail sale sin los ítems previos al vencimiento. Si no queda ninguno, el mail se suprime con motivo `OPTED_OUT`. La in-app los lista todos.
  - B) El mail sale completo, porque tiene algo que no se puede apagar.
  - C) Dos mails ese día.
  - (A) se resuelve en el listener sin tocar `DeliveryRequest`, con `emailPrecedesDueDate` verdadero solo si todos los ítems son previos.
- **4g. Repetición "hasta la suspensión" mientras no exista la fecha de suspensión de V2-09d** (el aviso (5) queda en 18f en todos los casos).
  - A) **Recomendada:** se repite mientras la inscripción no esté suspendida, según el estado actual por umbrales que leerá el puerto. El silencio de D-336 entra así en 18d1 y V2-09d solo cambia la fuente del dato.
  - B) Se proyecta una fecha con los umbrales viejos de `LatePaymentTerms`.
  - C) Hasta 18f no se repite nada que tenga hito o `until` suspensión.
- **4h. Facturas emitidas después de la corrida del día** (la matrícula al inscribirse, las cuotas de alta, una reemisión).
  - A) **Recomendada:** la corrida siguiente recupera solo el aviso de emisión (hito emisión + 0) de lo emitido el día anterior después de la corrida, y lo manda con un día de atraso.
  - B) Se pierde. Solo cuentan los avisos de los días siguientes.
  - C) Aviso de emisión inmediato por evento al emitir, fuera del resumen.
- **4i. Colisión entre avisos** (K-7).
  - A) **Recomendada:** no hay regla de colisión. Los avisos del mismo día se juntan en el resumen (D-403). Un aviso que cae después de otro "más tardío" sale igual, y el texto se arma con el estado real del día (si ya venció, dice vencida).
  - B) Se mantiene la regla: si un aviso de tipo "recordatorio" cae el mismo día o después de uno "por vencer" de la misma factura, se descarta. Lo mismo para "vencida" frente a "antes de suspender".
  - C) Se descarta cualquier ocurrencia de tipo previo que caiga después del vencimiento.

*Bloquean:* 4a, 4c, 4d, 4e, 4f e 4i bloquean 18d1b. 4e y 4h bloquean 18d1c. 4g bloquea 18d1c (la consulta de inscripciones). **Ninguna bloquea 18d1a.**

### ¿Se puede lanzar el primer subpaquete?

**Sí, 18d1a ya está en condiciones:** dominio puro, sin migración, sin endpoints, sin contrato, con las dependencias mergeadas, y las reglas que usa ya salen del registro (D-342 por K-6, D-354, D-346, D-247, D-372, D-368). Antes de lanzarlo, el orquestador avisa a Gabriel del cambio de K-6 (el mail del aviso (3) el día del vencimiento cuando el día anterior es domingo); si lo rechaza, en 18d1a solo cambia `ReminderEmailDateShifter` y sus tests. 18d1b recién se lanza con 4a–4i contestadas y registradas como D-409 en adelante.

### Notas de la revisión de 18d1b (22-oct) para 18d1c, 18d1d y 18e
- **Evento y tabla (18d1c):** `CollectionReminderPlannedEvent` lleva `inAppMessages` y `emailMessages` (listas): D-410 permite 2 mails el mismo día (resumen y aviso (5) exento). La tabla `collection_reminder` NO puede tener un solo `email_items`/`email_priority int` por alumno y día: guardar la lista de mensajes con su prioridad, formato (OWN_NOTICE/DAILY_DIGEST) y `precedesDueDate` por mensaje.
- **Dedup (18d1d):** la clave `collection-reminder:{studentId}:{fecha}` chocaría con el unique `(dedup_key, channel)` de `V113__notification_delivery.sql` y perdería el mail del aviso (5): la clave debe incluir el ordinal o el tipo del mensaje.
- **Mail exento del aviso (5):** lista solo las facturas con ese aviso, pero el faltante y la «próxima factura» se calculan sobre TODA la deuda del alumno en orden de imputación (el crédito cubre primero lo más vencido).
- **Aislamiento por alumno (18d1c):** un hecho recordable sin esquema resuelto lanza `IllegalArgumentException` en el planificador: la transacción por alumno no debe cortar el barrido de los demás.
- **18e:** la prioridad actual es el ranking de severidad por tipo (1 a 5) y no reproduce D-343 dentro de un mismo tipo (14 días vencida queda sobre T−2): decidir en 18e.
- **Exención del aviso (5):** vale para el mail; la in-app única del día sí lo incluye (D-410, D-403 limita mails).

## Mockups de V2-18g1 (28-oct-2026, en revisión de Gabriel)

- [[Gestión · Avisos de cobranza — Configuración]]: https://claude.ai/artifact/WVKmSo4cAXqTtosSVTH9Gu
- [[Gestión · Avisos de cobranza — Para contactar y mails simulados]]: https://claude.ai/artifact/6yyNLDvAsxpmJ3qt6axkQN
- [[Alumno · Avisos de cobranza]]: https://claude.ai/artifact/UNdGhdQ9ctzhHftYNoPw9U

Cada nota trae "Revisión ux-advisor", "Componentes a usar", "Endpoints que consume" y "Preguntas abiertas para Gabriel". Ninguno está aprobado; no se escribe código de front hasta que Gabriel lo apruebe.
