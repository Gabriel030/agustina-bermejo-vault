---
proyecto: agustina-bermejo-app
tipo: spec funcional
estado: para implementar
---

# Spec funcional — Autoservicio de pagos del Alumno y revisión de comprobantes

Ver también: [[Spec técnica - Autoservicio de pagos del Alumno y revisión de
comprobantes]]. Depende de [[Spec funcional - Backend, modelo de precios, mora y
becas]] (Fase 1 de esta épica). Esta fase es la que genera los datos reales que
después consume [[Spec funcional - Dashboard financiero del Director]] (Fase 4)
— por eso va antes en el orden de implementación, aunque las tres fases se
diseñan juntas acá.

## Qué resuelve y para quién

Hoy el Alumno no tiene ninguna sección de pagos en su autoservicio — solo existen
tres endpoints de solo lectura (`GET /me/invoices`, `/me/invoices/debt-summary`,
`/me/payment-standing`) y el pago siempre lo registra Administración a mano. Esta
fase le da al Alumno una sección de "Pagos" real: ver su historial paginado por
estado, ver el estado de cuenta mes a mes de la carrera que elija, y **iniciar un
pago él mismo** cuando corresponde — mostrándole cómo pagar (QR o transferencia)
y dejándole subir el comprobante, que queda pendiente de que Administración lo
valide. Es el reemplazo del "alguien de Administración tiene que cargar cada pago
a mano" por "el Alumno inicia, Administración solo confirma".

## Flujos de usuario

### Ver la grilla de pagos (historial paginado por estado)
1. El Alumno entra a "Pagos" dentro de su autoservicio.
2. Ve una grilla paginada de todas sus facturas/cuotas, con filtro por estado
   (pendiente, pagada, vencida, pendiente de revisión, rechazada — el listado
   completo de estados se define en la spec técnica junto con el nuevo estado de
   comprobante).
3. Puede ordenar o filtrar (a definir el detalle exacto de filtros — por fecha,
   por carrera si tiene más de una).

### Seleccionar una carrera y ver el estado de cuenta mensual
1. Si el Alumno tiene más de una carrera activa (`ProgramEnrollment` — confirmado
   en el código que un alumno puede tener varias), elige una desde un selector.
2. Ve una tabla por mes (marzo, abril, mayo...) con el estado de esa cuota:
   sin facturar todavía, pendiente, pagada, vencida, en revisión.
3. Cuando arranca un mes nuevo y ese mes todavía no tiene pago iniciado, se
   habilita el botón "Pagar" para esa cuota.

### Iniciar un pago (flujo de comprobante)
1. El Alumno aprieta "Pagar" sobre una cuota pendiente.
2. El sistema le muestra los datos para pagar: alias/CBU de transferencia, o un
   QR (si se define generarlo — ver preguntas abiertas de la spec técnica sobre
   si el QR es del banco/Mercado Pago o una imagen estática configurada por el
   Director).
3. El Alumno transfiere por su cuenta (fuera del sistema) y vuelve a subir un
   comprobante (foto o PDF).
4. Al subir el comprobante, esa cuota pasa a estado **"Pendiente de Revisión"** —
   ya no puede iniciar un pago nuevo sobre la misma cuota mientras esté en ese
   estado (evita duplicados).
5. Administración revisa el comprobante (fuera del alcance de esta pantalla del
   Alumno — ver flujo siguiente) y lo aprueba o rechaza.
6. Si se aprueba, la cuota pasa a `PAID`/`PARTIALLY_PAID` según corresponda (el
   pago queda registrado igual que si lo hubiera cargado Administración a mano).
7. Si se rechaza, el Alumno tiene que ver el motivo del rechazo y poder volver a
   intentar (subir un comprobante nuevo) — la cuota vuelve a su estado anterior
   (pendiente o vencida), no queda trabada en revisión para siempre.

### Administración revisa comprobantes pendientes
1. Administración ve una bandeja de comprobantes pendientes de revisión (no es
   parte de la pantalla del Alumno, pero es el otro lado necesario del mismo
   flujo — se agrega a [[Spec - Administrativo, facturación]] o se especifica acá
   como extensión de esa pantalla, a definir en la spec técnica).
2. Para cada comprobante, ve el archivo subido, el monto declarado, la cuota a
   la que corresponde, y dos acciones: aprobar o rechazar (con motivo).

## Reglas de negocio

- **Una cuota en "Pendiente de Revisión" no puede recibir un segundo pago
  iniciado en simultáneo** — evita que el Alumno suba dos comprobantes distintos
  para la misma cuota mientras la primera revisión sigue abierta.
- **El comprobante rechazado no destruye el intento** — el Alumno tiene que
  poder ver por qué se rechazó (motivo cargado por Administración) y reintentar,
  no quedar sin ninguna acción disponible.
- **El botón "Pagar" solo se habilita si la cuota está en un estado que admite
  pago** (pendiente o vencida) — no se puede iniciar un pago sobre una cuota ya
  pagada, cancelada, o ya en revisión.
- **El Alumno solo ve y paga sus propias cuotas** — mismo criterio de autoservicio
  ya usado en todo el proyecto (`CurrentStudentService`, nunca un id de la URL).
- **El archivo de comprobante tiene restricciones de tipo y tamaño** — mismo
  criterio que ya existe para la documentación de alta de alumno (DNI, ver Fase
  de Gestión de personas) para no aceptar cualquier archivo.

## Criterios de aceptación

- Dado que el Alumno tiene 15 facturas, cuando entra a la grilla de pagos,
  entonces las ve paginadas (no las 15 en una sola carga) y puede filtrar por
  estado.
- Dado que el Alumno tiene 2 carreras activas, cuando entra a la sección de
  pagos, entonces puede elegir entre ambas y ver el estado de cuenta mensual de
  la que seleccione, sin mezclar los meses de una carrera con los de la otra.
- Dado que arrancó un mes nuevo sin pago iniciado, cuando el Alumno ve la tabla
  mensual, entonces el botón "Pagar" de ese mes está habilitado.
- Dado que el Alumno inició un pago y subió un comprobante, cuando vuelve a
  entrar a la sección de pagos, entonces esa cuota figura "Pendiente de
  Revisión" y el botón "Pagar" para esa misma cuota ya no está disponible.
- Dado que Administración rechaza un comprobante con un motivo, cuando el
  Alumno entra a ver esa cuota, entonces ve el motivo del rechazo y el botón
  "Pagar" vuelve a estar habilitado para reintentar.
- Dado que Administración aprueba un comprobante, cuando el Alumno consulta esa
  cuota, entonces figura pagada (o parcialmente pagada, si el monto no cubría el
  total) con el mismo criterio que un pago cargado a mano.

## Fuera de alcance

- **Pago online real** (débito automático, checkout de una pasarela) — sigue
  siendo transferencia manual + comprobante, coherente con el resto de la épica.
- **Validación automática del comprobante** (OCR, verificación automática contra
  el banco) — la revisión es 100% manual por Administración en esta fase.
- **Notificación push/email/WhatsApp al Alumno cuando se aprueba/rechaza** — a
  definir si se resuelve con un evento de dominio in-process visible solo la
  próxima vez que el Alumno entra a la app, o si además dispara algo más (ver
  [[Spec - Notificaciones por WhatsApp]], Épica 5, no confirmado como parte de
  esta fase).

## Sugerencias de producto (research, a confirmar)

No son requisitos ya decididos — son patrones que resuelven el mismo problema de
negocio (cobro por transferencia + comprobante validado a mano) en productos
reales (Idukay/Comenius en gestión escolar, Tiendanube en reintento de pago
rechazado, apps de cobro de expensas/gimnasios en Argentina). Las marco como
recomendadas o a evaluar — el usuario decide cuáles entran a esta fase y cuáles
se posponen.

**Recomendadas para esta fase** (bajo costo, alto impacto en el problema que ya
identificaste — evitar fricción entre Alumno y Administración):
- Motivo de rechazo **obligatorio** y visible para el Alumno (no un rechazo
  mudo) — es la causa más citada de reclamos en cobro manual.
- El reintento es **sobre la misma cuota/pago**, no crea un pago nuevo — conserva
  el historial de intentos anteriores (ya está implícito en el flujo que
  describiste, lo dejo explícito como regla).
- Semáforo de color con **"en revisión" visualmente distinto de "pendiente de
  pago"** en la grilla — para el Alumno, "ya hice lo que tenía que hacer" no
  debería leerse como deuda activa.
- Campos estructurados junto con el archivo (monto transferido, fecha, últimos
  dígitos de operación) — le da a Administración algo contra qué cotejar sin
  descifrar la imagen a ojo, y es la base para detectar comprobantes duplicados.

**A evaluar, probablemente para una iteración siguiente** (agregan alcance real,
no son gratis):
- Plazo de gracia post-rechazo antes de que la cuota pase a "vencida" (si
  Administración tarda en revisar cerca del vencimiento, que no sea el Alumno
  quien paga esa demora).
- Detección de comprobante duplicado/reusado (hash del archivo, o comparación de
  nº de operación) — cubre tanto el error no malicioso ("subí la imagen
  equivocada") como el intento de fraude.
- SLA de revisión visible ("Administración suele responder en X días hábiles") y
  notificación activa (push/email) al aprobar/rechazar, en vez de que el Alumno
  tenga que volver a entrar para enterarse.
- Vista de "estado de cuenta" agregado arriba de la grilla mensual (total
  adeudado, próximo vencimiento, último pago acreditado) — resumen antes del
  detalle.
- Vigencia visible de los datos bancarios/QR (si el Director cambia la cuenta,
  que no queden comprobantes viejos flotando contra datos desactualizados).
- Vista de cola/lote para Administración ("todos los comprobantes pendientes de
  esta semana") — el cuello de botella real de este flujo no es el Alumno, es la
  carga operativa de revisar uno por uno.

## Preguntas abiertas

- ¿El QR es una imagen generada dinámicamente (ej. QR de un alias de Mercado
  Pago, que sí tiene API gratuita para generar el QR aunque no se use el
  checkout) o es una imagen estática que el Director sube una vez (ej. el QR de
  Mercado Pago del instituto, descargado manualmente y subido como configuración)?
  Afecta directamente el alcance técnico — la spec técnica lo trata como
  pregunta abierta separada.
- ¿Cuántos reintentos puede hacer el Alumno sobre la misma cuota rechazada?
  ¿ilimitados, o hay un tope antes de que tenga que contactar a Administración
  directamente?
- ¿Hay un plazo para que Administración revise un comprobante? Si pasan varios
  días sin revisión, ¿la cuota se considera vencida igual (por `dueDate`) aunque
  esté "en revisión", o el estado de revisión pausa el cómputo de mora?
- La bandeja de revisión de comprobantes para Administración, ¿es una pantalla
  nueva o una sección agregada a [[Spec - Administrativo, facturación]]? Se
  define al escribir la spec técnica de esta fase.
