---
proyecto: agustina-bermejo-app
tipo: spec funcional
estado: para implementar
---

**Desbloqueada (2026-08-28)** — las 4 preguntas de negocio están resueltas
(ver "Reglas de negocio" y "Preguntas abiertas" abajo). Depende de [[Spec
funcional - Backend, modelo de precios, mora y becas]] (Épica 8 Fase 1,
desbloqueada en la misma conversación) para matrícula/cuota y el modelo de
mora — se implementan coordinadas, Épica 8 Fase 1 primero.

# Spec funcional — Detalle de carrera/curso e inscripción con pago

Ver también: [[Spec técnica - Detalle de carrera-curso e inscripción con pago]].
Reemplaza el flujo directo de Catálogo (card → acción inmediata) construido en
[[Spec técnica - Frontend, registro y catálogo de autoservicio]] (Fase 2, ya
implementada) por un flujo con pantalla de detalle intermedia — feedback directo
del usuario después de ver la Fase 2 funcionando (2026-08-28): "no está bien, el
flow se dispara en el momento que el alumno hace click en la carrera".

## Qué resuelve y para quién

Hoy (Fase 2) clickear "Solicitar alta"/"Inscribirme" en una card del Catálogo
dispara la acción en el momento — sin que el Alumno (o quien todavía no tiene
rol) pueda ver el plan de estudio de la carrera, el temario del curso, ni pagar
nada antes de comprometerse. Para una carrera esto está mal: la persona firma
una solicitud a ciegas. Para un curso pago (el caso de negocio real: vender
cursos online) es peor — hoy se "inscribe" sin haber pagado.

Esta fase le da a cada carrera y curso una **pantalla de detalle propia**
(temario/plan de estudio + video introductorio) con un botón único
**"Inscribirme"** que dispara un wizard: para carrera pide documentación +
pago de la **matrícula**; para curso pide el pago de la **cuota del primer
mes**. En los dos casos, **no hay acceso hasta que el pago se apruebe** —
mientras tanto la persona ve su carrera/curso como "Solicitado"/"En
Revisión" tanto en la card del Catálogo como en el tab Mis solicitudes; al
aprobarse, pasa a "Inscripto"/"Aprobado" y recién ahí tiene acceso real
(rol `ALUMNO`, `ProgramEnrollment`/`CourseEnrollment` según corresponda).

## Flujos de usuario

### Explorar el Catálogo (reemplaza la Fase 2)
1. El Catálogo tiene 3 tabs: **Cursos**, **Carreras**, **Mis solicitudes** (esta
   última ya no es un ítem de sidebar aparte — se integra acá).
2. Cada tab de Cursos/Carreras tiene un buscador (por nombre) y pagina de a 9
   cards (grid 3×3) — evita una pantalla larguísima con todo el catálogo cargado
   de una.
3. Clickear una card de carrera navega a `/catalogo/carreras/:id`; una de curso,
   a `/catalogo/cursos/:id`. Ningún click en la card dispara una acción — solo
   navega al detalle.

### Ver el detalle de una carrera
1. Video introductorio arriba (espacio reservado, sin reproducción real
   todavía — ver Fuera de alcance).
2. Plan de estudio (materias por año, si existen cargadas) y características
   (duración, título que otorga, modalidad si aplica).
3. Botón **"Inscribirme"** dispara el wizard de inscripción a carrera.

### Ver el detalle de un curso
1. Mismo video introductorio (placeholder).
2. Temario (contenidos/módulos, si existen cargados) en vez de plan de estudio.
3. Botón **"Inscribirme"** dispara el wizard de inscripción a curso.

### Wizard de inscripción — Carrera
1. Paso 1: subir los 3 documentos ya requeridos hoy (DNI, Analítico de
   secundario, Foto) — mismo mecanismo que ya existe en
   [[Detalle de solicitud]], reubicado dentro de este wizard.
2. Paso 2: pago de la **matrícula** (no la cuota mensual — precio distinto,
   definido por el Director en Épica 8 Fase 1) — se muestran los datos para
   transferir (alias/CBU, QR simple sin datos embebidos — ver Reglas de
   negocio) junto con el desglose completo en pantalla (concepto, monto,
   carrera, fecha), y el Alumno sube un comprobante.
3. Al confirmar, se envía la solicitud de alta (mismo `POST
   /me/program-enrollment-applications` que ya existe) — la persona ve la
   solicitud en el tab "Mis solicitudes" con estado **Pendiente**, cubriendo en
   un solo estado tanto la revisión de documentación como la del comprobante.
   **No tiene acceso todavía** — la card de esa carrera en el Catálogo también
   se ve como "Solicitado", no como disponible para solicitar de nuevo.
4. Preceptoría/Administración revisa documentación + comprobante de matrícula
   juntos y decide sobre la solicitud completa en un solo paso (aprobar/
   rechazar) — una sola persona, una sola decisión (no dos revisiones
   separadas). Al aprobar, se otorga el rol `ALUMNO` y se crea el
   `ProgramEnrollment` (mismo mecanismo ya implementado) **y** se registra el
   `Payment` real de la matrícula a partir del comprobante aprobado.

### Wizard de inscripción — Curso
1. Paso único: pago de la **cuota del primer mes** (no hay matrícula para
   cursos) — mismos datos para transferir + desglose en pantalla + subida de
   comprobante.
2. Al confirmar, la inscripción queda **"En Revisión"** — visible en la card
   del Catálogo con esa etiqueta y en el tab Mis solicitudes, **sin acceso
   todavía**. No hay una "solicitud" formal como la de carrera (no hace falta
   aprobación de nadie sobre el curso en sí — decisión ya tomada en Fase 1),
   pero el acceso real queda condicionado a que se apruebe el comprobante de
   la primera cuota.
3. Cuando Administración aprueba el comprobante, la inscripción pasa a
   **"Inscripto"** de inmediato — recién ahí se otorga el rol `ALUMNO` (si no
   lo tenía) y se crea el `CourseEnrollment` real. Si se rechaza, la persona
   ve el motivo y puede volver a subir un comprobante (reintentos
   ilimitados) — nunca queda una inscripción activa sin que su primer pago
   haya sido aprobado.
4. Una vez inscripto, el Alumno paga mes a mes las cuotas siguientes (Épica 8
   Fase 2, autoservicio de pagos — fuera del alcance de esta fase puntual,
   pero usa el mismo mecanismo de comprobante).

## Reglas de negocio

- **El pago es un paso real y bloqueante en ambos wizards** — sin comprobante
  subido, no se puede completar ni la solicitud de carrera ni la inscripción a
  curso (decisión explícita del usuario, 2026-08-28).
- **Ni carrera ni curso otorgan acceso hasta que el comprobante de pago se
  aprueba** — carrera: matrícula; curso: cuota del primer mes. Mientras está
  pendiente, la card en el Catálogo y la fila en Mis solicitudes muestran un
  estado intermedio ("Solicitado"/"En Revisión"), nunca "Inscripto" antes de
  tiempo. Decisión revisada respecto del primer borrador de esta spec (que
  asumía inscripción inmediata para curso) — el usuario lo corrigió
  explícitamente.
- **Para carrera, documentación + comprobante se revisan juntos, una sola
  decisión** — el mismo Preceptor/Administrativo que hoy aprueba/rechaza la
  solicitud ve también el comprobante y decide sobre el conjunto, no dos
  revisiones separadas por personas distintas.
- **Para curso no hay una "solicitud" que alguien apruebe/rechace** (se
  mantiene la decisión ya tomada en Fase 1: inscripción a curso sin
  aprobación humana) — pero el acceso sigue condicionado a que el comprobante
  de la primera cuota se apruebe, así que en la práctica hay una espera igual,
  solo que automática una vez aprobado el pago (nadie decide "sí, que
  curse", solo se valida que pagó).
- **El QR de pago no lleva datos de negocio embebidos** (matrícula, cuota,
  carrera) — es una limitación real del formato de QR de pago (interoperable/
  Mercado Pago), no una decisión de producto. El QR solo sirve para
  transferir; toda la información de contexto (concepto, monto, carrera/
  curso, fecha, desglose si aplica) se muestra en la pantalla, al lado del
  QR, acompañando al comprobante que la persona sube.
- **Reintentos de comprobante rechazado: ilimitados** — la persona puede
  volver a subir uno nuevo las veces que haga falta, sin tope.
- **El video introductorio no es contenido real en esta fase** — se reserva el
  espacio visualmente, sin carga ni reproducción funcional (decisión explícita
  del usuario).
- **9 cards por página, con buscador por nombre**, en cada tab de
  Cursos/Carreras del Catálogo.
- **Todas las pantallas de esta fase tienen que ser responsive** (mobile,
  tablet, desktop) — primera vez que se exige explícitamente sobre una fase
  completa del roadmap, no solo desktop como hasta ahora.

## Criterios de aceptación

- Dado el Catálogo, cuando alguien clickea una card de carrera o de curso,
  entonces navega a una pantalla de detalle — ninguna acción (solicitar/pagar)
  se dispara desde la card misma.
- Dado el detalle de una carrera, cuando alguien completa el wizard
  (documentación + comprobante de matrícula), entonces aparece una solicitud
  `PENDING` en el tab "Mis solicitudes" y la card del Catálogo pasa a
  "Solicitado" — sin acceso real (sin rol `ALUMNO`, sin `ProgramEnrollment`)
  hasta que Preceptoría/Administración aprueba documentación + comprobante
  juntos.
- Dado el detalle de un curso, cuando alguien completa el wizard (comprobante
  de la primera cuota), entonces la inscripción queda "En Revisión" — sin
  acceso real hasta que Administración aprueba el comprobante, momento en el
  que recién se otorga el rol `ALUMNO` y se crea el `CourseEnrollment`.
- Dado un comprobante de pago rechazado (carrera o curso), cuando la persona
  vuelve a entrar, entonces ve el motivo del rechazo y puede subir un
  comprobante nuevo sin límite de intentos.
- Dado un catálogo con más de 9 carreras, cuando el Alumno entra al tab
  Carreras, entonces ve la primera página (9 cards) con un paginador para ver
  el resto, y puede buscar por nombre para filtrar sin paginar.
- Dado el tab "Mis solicitudes" dentro del Catálogo, cuando alguien lo abre,
  entonces ve la misma bandeja que hoy ofrece [[Mis solicitudes]] (implementada
  en Fase 2), ahora integrada como tab en vez de ruta/ítem de sidebar aparte.
- Dado cualquier pantalla nueva de esta fase, cuando se ve en una pantalla de
  ancho mobile, entonces el contenido se reorganiza sin overflow horizontal ni
  elementos cortados (sidebar colapsable o navegación equivalente, a definir
  en la spec técnica).

## Fuera de alcance

- **Reproducción real del video introductorio** (carga de archivo/URL,
  player) — solo el espacio reservado en el diseño.
- **Pago recurrente de cuotas siguientes tras la primera** — esta fase resuelve
  matrícula (carrera) y primera cuota (curso); el pago mes a mes de ahí en
  adelante es Épica 8 Fase 2 (Autoservicio de pagos del Alumno), que reusa el
  mismo mecanismo de comprobante pero no se implementa en esta fase.
- **Validación automática del comprobante** (OCR, verificación bancaria) — la
  revisión sigue siendo 100% manual.
- **Pago online real** (checkout de una pasarela, débito automático) — sigue
  siendo transferencia/QR manual + comprobante.
- **QR dinámico generado por API** — el QR es una imagen estática que el
  Director sube una vez (ver Reglas de negocio).
- **Corte de acceso automático por mora en cuotas siguientes** — siempre
  confirmado por Administración a mano (ver [[Spec funcional - Backend,
  modelo de precios, mora y becas]]), y de todas formas es un caso posterior a
  esta fase (afecta cuotas recurrentes, no la matrícula/primera cuota).
- **Bandeja de revisión de comprobantes para Administración como pantalla
  dedicada** — el endpoint se especifica en la spec técnica; la pantalla en
  sí puede resolverse como parte de esta fase o junto con Épica 3 Fase 3
  (Administrativo, facturación) — a confirmar al implementar.

## Preguntas abiertas

Todas las preguntas originales quedaron resueltas (2026-08-28):
- Curso: sin acceso hasta aprobar el comprobante (no "inscribe y revierte").
- QR: estático, sin datos embebidos — la info de negocio se muestra al lado.
- Revisión de carrera: una sola persona, una sola decisión.
- Reintentos: ilimitados.

Sin preguntas abiertas pendientes — lista para pasar a implementación una vez
que [[Spec funcional - Backend, modelo de precios, mora y becas]] (Épica 8
Fase 1) esté implementada.
