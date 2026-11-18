---
proyecto: agustina-bermejo-app
tipo: spec funcional
estado: decidida por Gabriel el 16-nov-2026; lista para implementar
fecha: 2026-11-14
---

# Comunicación masiva segmentada y base para WhatsApp — spec funcional

Plan técnico y fases: [[Comunicación masiva - Plan de implementación]]. Épicas relacionadas: [[Épica 13 - Segmentación y campañas]] (segmentos y seguimiento de contacto), [[Épica 12 - Campañas de cobranza]], [[Épica 5 - Integraciones institucionales nuevas]] (Fase 2 WhatsApp, hoy bloqueada por proveedor y costo), [[Épica 29 - Salida a producción y operación real]] (I1 correo real, C4 textos legales).

> Nota de proceso: los precios y límites de proveedores salen de las páginas citadas, consultadas el 14-nov-2026. Todo lo que no se pudo confirmar en la fuente oficial está marcado **no verificado**. No se inventó ningún precio. Esto no es asesoramiento legal.

## 1. Qué resuelve y para quién

Hoy el instituto solo puede avisar de a una comisión (Avisos del docente) o por eventos automáticos (recordatorios de cobranza, notificaciones de la campana). No hay forma de que la Dirección o Administración le escriba a **un grupo armado por criterio** ("alumnos de la carrera X que cursan la materia Y", "alumnos con riesgo de quedar libres por faltas", "alumnos con cuotas vencidas") ni de dejar registro de qué se mandó y a quién.

Además no hay un proveedor **gratuito** que permita mandar más de unos cientos de mensajes: el correo real todavía no está conectado (solo existe el gateway simulado) y WhatsApp no tiene ninguna integración. Gabriel pidió "por lo menos la base": que la aplicación quede preparada para varios canales intercambiables, y que lo que se pueda hacer sin costo ya funcione.

Quién la usa: **Director** y **Administrativo** (quién más: ver pregunta P4). Quien recibe: alumnos y, con otro segmento, personal.

## 2. Qué se entrega en la primera tanda ("base sin costo") y qué queda para después

| Capacidad | Primera entrega (costo 0) | Futuro |
|---|---|---|
| Puerto de canales intercambiables (`MessageChannel`) | Sí | Se agregan canales sin tocar el resto |
| Correo masivo segmentado por Brevo (plan gratuito) con límite diario | Sí | Subir de plan o cambiar a Amazon SES |
| Lista de contactos de WhatsApp para enviar a mano con enlaces `wa.me` y mensaje prellenado | Sí | |
| Segmentación: carrera, materia, comisión, estado de cursada, riesgo de asistencia, rol, deuda (solo con facturación prendida) | Sí | Más criterios |
| Plantillas con variables, vista previa de destinatarios | Sí | Plantillas aprobadas por Meta (para API) |
| Consentimiento y baja por canal | Sí | |
| Registro de envíos y auditoría | Sí | Métricas de apertura/clic (no verificado si el plan gratis las da) |
| WhatsApp automático por API oficial de Meta | No (solo el puerto y el diseño) | Fase 5, con costo por mensaje |
| SMS, push | No | Alternativas evaluadas, no recomendadas ahora |

## 3. Opciones de proveedor (investigación, 14-nov-2026)

### 3.1 Correo masivo

Supuesto de costo: un mail por destinatario por mes; 500 / 2.000 / 10.000 mails al mes. Precios en USD.

| Proveedor | Límite del plan gratis | 500 /mes | 2.000 /mes | 10.000 /mes | Notas y fuente |
|---|---|---|---|---|---|
| **Brevo** (ya configurado: `spring.mail.host=smtp-relay.brevo.com`, `application.properties:75`) | 300 por día; sin tope mensual publicado; deja el logo de Brevo en los mails (quitarlo cuesta extra) | $0 | $0 (7 días de cupo) | No entra en el gratis (10.000 > 300 × 30 = 9.000 y compite con los transaccionales). Starter 20k mails: $29 | [EmailToolTester, actualizada 5-ago-2026](https://www.emailtooltester.com/en/reviews/brevo/pricing/) (fuente de terceros; la página oficial de precios no se pudo leer: **no verificado oficial**). El tope de 300/día también figura en [Brevo (API de correo)](https://www.brevo.com/features/email-api/?rtype=n2go). SPF/DKIM/DMARC soportados ([resultados de búsqueda Brevo](https://www.brevo.com/free-smtp-server)); que el tope de 300 sea por cuenta y no por dominio: **no verificado**. Planes: Starter 5k = $9, 20k = $29; quitar el logo +$10/mes |
| **Amazon SES** | Plan gratis de 6 meses con créditos de $200 para cuentas nuevas | $0,05 | $0,20 | $1,00 | [AWS SES pricing](https://aws.amazon.com/ses/pricing/): $0,10 por 1.000 mails. Salida del modo prueba/"sandbox" y verificación de dominio: **no verificado** en esa página. IP dedicada $24,95/mes (opcional) |
| **Resend** | 3.000 por mes y 100 por día, 3 dominios | $0 (5 días de cupo) | $0 (20 días de cupo) | Pro $20 por 50.000/mes | [Resend pricing](https://resend.com/pricing) |
| **Mailjet** | 6.000 por mes y 200 por día | $0 | $0 | Essential $19 por 15.000/mes | [Mailjet pricing](https://www.mailjet.com/pricing/). Que el gratis lleve logo: inferido, **no verificado** |

Conclusión técnica del correo: con 500 a 2.000 mails por mes alcanza cualquiera de los cuatro gratis. El cuello de botella es el **tope diario**: con Brevo, una campaña de 1.000 alumnos tarda ~4 días si se reservan cupos para los mails transaccionales (recuperar contraseña, verificación de email, recordatorios de cobranza), que **comparten el mismo cupo de la cuenta**.

### 3.2 WhatsApp

**A) Enlaces `wa.me` (sin API, sin costo, sin automatizar).** El formato oficial es `https://wa.me/<número internacional sin ceros, paréntesis ni guiones>?text=<mensaje codificado>`; al abrirlo se abre el chat con el mensaje ya escrito en el campo de texto y la persona del instituto toca "enviar" ([WhatsApp FAQ](https://faq.whatsapp.com/5913398998672934)). Costo: $0. Límite: el que tenga la persona que envía a mano; es un envío uno a uno, nunca un envío masivo automático. El formato del número argentino (prefijo `54 9`, sin `0` ni `15`): **no verificado** contra la fuente; se prueba con números reales (ver tests de la Fase 4).

**B) API oficial de Meta (WhatsApp Business Platform / Cloud API).** Modelo vigente desde el 1-jul-2025: se cobra **por mensaje entregado**, no por conversación; el precio depende de la categoría (marketing, utilidad, autenticación, servicio) y del país del destinatario ([Meta, precios](https://developers.facebook.com/docs/whatsapp/pricing/)). Según esa página:
- Gratis: los mensajes de **servicio** (respuestas dentro de la ventana de 24 h que se abre cuando la persona escribe), 1.000 mensajes de servicio gratis por mes y por número, y los mensajes dentro de ventana de punto de entrada gratuito (si el alumno escribe desde un anuncio de Click to WhatsApp).
- Se cobra: mensajes con **plantilla** aprobada por Meta fuera de la ventana de 24 h (la única forma de iniciar una conversación con un alumno).
- Cambio a vigilar: la lectura de la página indica que desde el 1-oct-2026 los mensajes de utilidad dentro de la ventana de 24 h pasan a cobrarse y que Argentina tiene tarifas propias en pesos desde el 1-abr-2026. **No verificado en detalle**: confirmar en la tarifa vigente antes de decidir.
- Tarifas de Argentina: Meta no las muestra en el texto de la página (están en un CSV/PDF aparte). Fuentes de terceros, **no verificadas contra Meta y entre sí discrepan**: marketing ≈ US$0,071, utilidad y autenticación ≈ US$0,030 por mensaje ([Sleekflow](https://help.sleekflow.io/en_US/pricing), [Gallabox](https://docs.gallabox.com/pricing-and-billing/whatsapp-pricing/rate-card.md)); otra guía da 0,0618 y 0,0289 ([Sent.dm](https://docs.sent.dm/docs/guides/whatsapp-pricing)).
- Límite de envío a personas que no te escribieron: 250 contactos únicos por 24 h al empezar; sube a 2.000 verificando el negocio (o entregando a 2.000 usuarios en 30 días con buena calidad), y luego escala solo ([Meta, límites de mensajería](https://developers.facebook.com/docs/whatsapp/messaging-limits)).
- Requisitos: cuenta de Meta/portfolio de negocio, un número de teléfono propio, plantillas aprobadas, y **permiso (opt-in) de cada destinatario** ([política de WhatsApp Business](https://whatsappbusiness.com/policy/)). La verificación del negocio mejora el límite; los pasos concretos y tiempos: **no verificado**.

Costo estimado de WhatsApp por API (solo Meta, con las tarifas de terceros de arriba, **estimación no verificada**):

| Categoría | 500 /mes | 2.000 /mes | 10.000 /mes |
|---|---|---|---|
| Utilidad (≈ US$0,030) | ≈ $15 | ≈ $60 | ≈ $299 |
| Marketing (≈ US$0,071) | ≈ $36 | ≈ $142 | ≈ $711 |

**C) Intermediarios (BSP) sobre la API de Meta:**

| BSP | Costo propio | Fuente |
|---|---|---|
| Twilio | US$0,005 por mensaje (entrante o saliente) además de la tarifa de Meta; sin cuota mensual publicada | [Twilio WhatsApp pricing](https://www.twilio.com/en-us/whatsapp/pricing) |
| 360dialog | €49 por número por mes (plan Regular), sin recargo sobre la tarifa de Meta; sin prueba gratis | [360dialog pricing](https://360dialog.com/pricing) |
| Gupshup | Sin cuota de plataforma (INR 0/mes, prepago, +18% GST de la India); recargo por mensaje: **no verificado** (está en una tabla aparte) | [Gupshup pricing](https://www.gupshup.ai/pricing) |
| Brevo | WhatsApp solo en el plan Professional, desde US$499/mes | [EmailToolTester](https://www.emailtooltester.com/en/reviews/brevo/pricing/) |

Ninguno ofrece un plan gratuito que permita enviar mensajes por plantilla a muchos alumnos: **siempre se paga la tarifa de Meta por mensaje**. No existe hoy un proveedor de WhatsApp masivo gratuito.

### 3.3 SMS y push (alternativas, no recomendadas ahora)

- SMS: Twilio publica US$0,1034 por segmento a Argentina (columna "mobile" sin confirmar: **no verificado**) → ≈ US$52 / 207 / 1.034 para 500 / 2.000 / 10.000 ([Twilio SMS Argentina](https://www.twilio.com/en-us/sms/pricing/ar)). Mucho más caro que el correo; requisitos de remitente en Argentina: **no verificado**.
- Push: el push de la PWA está apagado por decisión del 7-nov (decisión del 7-nov: "push PWA apagado"). Costo y límites de FCM: **no verificado**. Fuera de alcance.

### 3.4 Recomendación

1. **Base (ahora, costo 0)**: correo masivo por **Brevo plan gratuito** (ya está en la configuración, ya figura como tarea I1 de la Épica 29, con dominio propio verificado con SPF y DKIM) con un **límite diario configurable** que reserve cupo para los mails transaccionales; y **WhatsApp manual por enlaces `wa.me`** con lista de contactos y mensaje prellenado.
2. **Si el volumen sostenido supera ~250 mails por día**: pasar el canal de correo a **Amazon SES** (US$1 cada 10.000 mails, el más barato; requiere configuración de AWS) o a Brevo Starter (US$29 por 20.000). El cambio no toca el resto de la aplicación porque el canal es intercambiable.
3. **WhatsApp automático (futuro)**: **Cloud API de Meta directo**, sin intermediario, y usando solo plantillas de categoría **utilidad** para avisos operativos. Es más barato que usar un BSP (sin recargo), y como hay un despliegue por instituto el costo se reparte por instituto. Solo se justifica si Gabriel acepta que **cada instituto pague la tarifa de Meta**; si no, queda el modo manual.
4. Nada de SMS ni push por ahora.

## 4. Marco legal argentino (en términos prácticos, sin asesoramiento legal)

Resumen de la [Ley 25.326 de Protección de Datos Personales](https://www.argentina.gob.ar/normativa/nacional/ley-25326-64790/texto), según el texto consultado:

- **Consentimiento** libre, expreso e informado, por escrito o equivalente (art. 5), con excepciones, entre ellas datos surgidos de una relación contractual o profesional. Para el aviso institucional (cursada, mesas, cuotas) la relación existente es la base; para **promociones** conviene consentimiento propio.
- **Información previa**: finalidad, destinatarios, responsable y derechos de acceso, rectificación y supresión (art. 6).
- **Calidad y finalidad** (art. 4): no usar el dato para un fin incompatible con el que se declaró.
- **Seguridad** (art. 9): no guardar datos en sistemas sin medidas adecuadas.
- **Publicidad y listas de envío** (art. 27): quien recibe tiene derecho a pedir el **retiro o bloqueo** de su nombre en cualquier momento, sin costo. Por eso toda comunicación lleva baja por canal.
- **Registro de bases** (art. 21): las bases privadas destinadas a informes deben inscribirse ante la AAIP; hoy el procedimiento y la obligación para un instituto: **no verificado** (resultados secundarios, algunos viejos). Se deriva a la tarea C4 de la Épica 29 (profesional).
- **Sanciones** (art. 31): apercibimiento, multa, suspensión o baja de la base.

Política de WhatsApp: hay que tener el **permiso (opt-in)** del destinatario para escribirle, respetar toda baja o bloqueo, y WhatsApp puede limitar o quitar el acceso si hay muchos bloqueos o reportes ([política](https://whatsappbusiness.com/policy/)). Esto aplica a la API; el modo manual `wa.me` lo hace una persona desde su propio WhatsApp, pero el consentimiento y la baja se registran igual (misma regla para el instituto).

## 5. Reglas de negocio

1. Todo envío tiene una **categoría**: `INSTITUTIONAL` (operativo y académico: cursada, mesas, cuotas, cambios de horario) o `PROMOTIONAL` (ofertas, nuevos cursos, promociones).
2. `PROMOTIONAL` solo llega a quien dio **consentimiento** para ese canal; `INSTITUTIONAL` llega a quien tenga canal verificado y no se haya dado de baja de ese canal.
3. **Baja por canal**: una persona puede darse de baja de correo y no de WhatsApp. Una baja se respeta de inmediato y **para siempre hasta que ella misma vuelva a aceptar**. Las comunicaciones obligatorias del sistema (recuperar contraseña, verificación, constancias ya solicitadas) no se bloquean con una baja masiva, y la persona lo ve explicado.
4. Un alumno no recibe dos veces el mismo envío (aunque esté en dos segmentos o se reintente).
5. El segmento se **congela** al confirmar el envío (foto de los destinatarios en ese momento). Cambios posteriores en el padrón no alteran ese envío.
6. El segmento **deuda** solo existe si facturación está prendida; con facturación apagada no se ofrece ni se evalúa.
7. Hay un **límite diario por proveedor** configurable: lo que no entra hoy sale mañana, automáticamente, hasta completar. La pantalla muestra la fecha estimada de finalización.
8. Quedan registrados quién creó, quién confirmó, a quiénes y con qué resultado; y los envíos aparecen en la auditoría existente.
9. El WhatsApp manual muestra una lista de contactos con el mensaje listo; la persona abre el enlace, envía, y marca "enviado" o "omitir". Nunca se envía solo.
10. Un número sin formato válido o un email sin verificar no recibe nada y queda listado como "sin contacto válido" en la vista previa.

## 6. Flujos de usuario

**F1 — Enviar un correo masivo segmentado (Director/Administrativo).**
1. Entra a Comunicaciones → Nuevo envío. 2. Elige la categoría y el canal (Correo / WhatsApp manual). 3. Arma el segmento (carrera, materia, comisión, estado de cursada, riesgo de asistencia, rol, deuda si aplica) y ve en vivo cuántas personas son. 4. Escribe el mensaje a partir de una plantilla con variables ({{nombre}}, {{carrera}}...) y ve la vista previa con datos de una persona real del grupo. 5. Ve la **vista previa de destinatarios**: lista, cuántos tienen contacto válido, cuántos se excluyen por baja o falta de consentimiento y por qué. 6. Confirma; ve "Se enviará en N días (límite diario D)". 7. Sigue el avance en el registro del envío.
Alternativos: no hay destinatarios → no se puede confirmar; el proveedor falla → reintentos (3) y luego se marca "fallido" por destinatario, sin frenar al resto; se corta el cupo del día → continúa al día siguiente; se cancela → los pendientes se descartan, los enviados quedan.

**F2 — Contactar por WhatsApp a mano.** Igual a F1 hasta el paso 5, con canal WhatsApp manual. Al confirmar se abre la **lista de contactos**: por fila, nombre, teléfono y botón "Abrir WhatsApp" (abre el enlace con el mensaje prellenado); después "Marcado como enviado" / "Omitir" / "Número inválido". Se puede retomar otro día; el progreso queda guardado.

**F3 — Darse de baja o aceptar (alumno).** Desde el mail, enlace de baja sin iniciar sesión (confirma y listo); desde Mi perfil, matriz de preferencias por canal y categoría (reutiliza la matriz de notificaciones existente). Al aceptar WhatsApp o promociones queda registrado cuándo y desde dónde.

**F4 — Consultar el registro (Director).** Lista de envíos con estado, cantidades (enviados, fallidos, excluidos, pendientes), quién lo creó, y detalle por destinatario con enmascarado de dirección.

## 7. Criterios de aceptación

- Dado un segmento de 80 alumnos de los cuales 5 se dieron de baja de correo y 3 no tienen email verificado, cuando se arma la vista previa, entonces muestra 72 destinatarios, 5 excluidos "baja de correo" y 3 "sin email verificado".
- Dado un envío `PROMOTIONAL` y un alumno sin consentimiento, cuando se confirma, entonces ese alumno queda excluido con el motivo "sin consentimiento" y no se encola nada para él.
- Dado un límite diario de 200 y un envío de 500, cuando pasan tres días de despacho, entonces se enviaron 200 + 200 + 100, sin repetidos, y el registro muestra "completado".
- Dado que el proveedor devuelve error, cuando falla 3 veces para un destinatario, entonces queda en "fallido" con motivo y el resto sigue.
- Dado un alumno en dos segmentos del mismo envío, cuando se congela la lista, entonces aparece una sola vez.
- Dado el enlace de baja del mail, cuando lo abre sin sesión y confirma, entonces queda dado de baja de correo en esa categoría y el siguiente envío no le llega.
- Dado facturación apagada, cuando se abre el selector de segmentos, entonces "Deuda" no aparece; y si llega por API, la respuesta es 409 con mensaje en castellano.
- Dado un envío por WhatsApp manual, cuando se abre un enlace, entonces el mensaje aparece completo y sin variables sin reemplazar; y nada se marca "enviado" hasta que el personal lo confirma.
- Dado un envío confirmado, cuando alguien edita el segmento, entonces el envío ya confirmado no cambia.
- Visuales: la pantalla usa solo componentes del catálogo (ver sección "Componentes a usar" en las fases 2 a 4); todos los textos al usuario en castellano; estados vacío, cargando y error cubiertos; cuenta regresiva de fecha estimada visible.

## 8. Fuera de alcance

- WhatsApp automático por API (queda el puerto y el diseño: Fase 5).
- SMS, push, Instagram, Telegram.
- Seguimiento de contacto por persona y objetivos de campaña (Épica 12 y 13: este envío es la **herramienta de salida**; esas épicas lo van a usar).
- Métricas de apertura y clics, correos con adjuntos, editor visual de mails.
- Respuestas del alumno (bandeja de entrada de WhatsApp).
- Inscripción de la base ante la AAIP y textos legales (Épica 29 C4).
- Conversaciones docente-alumno por comisión: es otra feature ([[Spec - Mensajería docente-alumno]]); esta es de salida masiva, sin respuesta.

## 9. Preguntas abiertas para Gabriel (con recomendación)

| # | Pregunta | Recomendación |
|---|---|---|
| P1 | ¿Proveedor de correo de la base? | **Brevo gratis** (ya integrado). Planear SES si el volumen lo pide. |
| P2 | ¿Cuánto cupo diario reservar para mails transaccionales (recuperar contraseña, verificación, cobranza)? | Total 300/día, **reserva 100**, masivo 200/día (configurable, editable por plataforma). |
| P3 | ¿Aceptás que en el plan gratuito de Brevo salga el logo de Brevo en los mails masivos? | Sí para la base; se quita pasando de plan (+US$10/mes, no verificado oficial). |
| P4 | ¿Quién puede enviar? | Director y Administrativo. Preceptor y Docente quedan afuera (el docente ya tiene Avisos por comisión). |
| P5 | Consentimiento: ¿institucional sin opt-in adicional y promocional con opt-in (reutilizando la preferencia de newsletter existente)? | Sí. Y validarlo con el profesional de la tarea C4. |
| P6 | WhatsApp: ¿usar el teléfono ya cargado (`phone_number`) o pedir un número de WhatsApp aparte con aceptación? | Usar el teléfono existente, **más un consentimiento WhatsApp** explícito en Mi perfil; sin consentimiento no entra en la lista. |
| P7 | Cuando haya API de WhatsApp: ¿cada instituto paga la tarifa de Meta? | Sí, y solo utilidad. Si no, se queda manual. |
| P8 | Deuda como segmento: ¿se reutiliza "Para contactar" de cobranza (V2-18f) tal cual? | Sí, adaptándolo; el seguimiento de la gestión de mora sigue siendo de la Épica 12. |
| P9 | Retención del registro de envíos y del cuerpo enviado | 12 meses, con job de purga como `AuditLogRetentionJob`. |

## 10. Decisiones de Gabriel (16-nov-2026)

Todas las recomendaciones de la sección 9 quedan aprobadas:
- P1: Brevo gratis como base. P2: 300 mails por día, 100 reservados para transaccionales y 200 para masivos, editable por plataforma. P3: se acepta el logo de Brevo en los masivos del plan gratuito.
- P4: envían Director y Administrativo; Preceptor y Docente quedan afuera.
- P5: consentimiento institucional sin opt-in adicional; promocional con opt-in reutilizando la preferencia de newsletter; se valida con el profesional en la tarea C4.
- P6: WhatsApp usa el teléfono existente más un consentimiento de WhatsApp explícito en Mi perfil. P7: la tarifa de Meta la paga cada instituto y solo mensajes de utilidad.
- P8: la deuda como segmento reutiliza «Para contactar» de cobranza, adaptado. P9: retención de 12 meses del registro de envíos y del cuerpo, con job de purga.
