---
proyecto: agustina-bermejo-app
tipo: spec funcional
estado: decidida por Gabriel el 16-nov-2026; lista para implementar
fecha: 2026-11-14
---

# Gestión de lista de espera de vacantes — spec funcional

Spec técnica: [[Gestión de lista de espera de vacantes - técnica]].

> Qué es, en una línea: cuando una comisión de materia, una comisión de módulo de un curso, o un curso entero está lleno, el alumno que se inscribe queda "en lista de espera" y pasa a inscripto solo si se libera un lugar. Hoy eso funciona "a ciegas": el personal no puede ver ni tocar la cola, y el alumno no recibe el aviso que la pantalla le promete.

## 1. Qué resuelve y para quién

**Para el personal administrativo (Administrativo, Preceptor y Director)**: poder ver, por cada comisión o curso lleno, quién está esperando y en qué orden, cuándo vence cada espera, quién entró por qué vía, y actuar (promover a mano, saltear a alguien con motivo, sacar a alguien de la cola, ampliar el cupo y que la cola avance). Hoy tienen que armar esa información leyendo inscripciones una por una.

**Para el alumno**: enterarse cuando consiguió el lugar (hoy no recibe ningún aviso al ser promovido) y saber en qué posición está.

**Para el Director**: tener rastro auditado de cualquier excepción al orden de llegada (por ejemplo "este alumno pasa primero porque es de último año y le falta solo esta materia").

## 2. Qué existe hoy (verificado en `origin/develop` @ 536254ea0, ver la técnica para archivo:línea)

- Estado `WAITLISTED` y `WAITLIST_EXPIRED` en `EnrollmentStatus`.
- Hay **tres colas distintas**: (a) comisión de materia de carrera (`SubjectSectionEnrollment`), (b) comisión de módulo de un curso corto (`CourseSubjectSectionEnrollment`), (c) el curso corto completo (`CourseEnrollment`, cupo del curso).
- **Promoción automática ya existe en las tres**, por orden de llegada, cuando alguien se da de baja. La de materias (`SectionWaitlistPromoter`) además saltea candidatos que ya aprobaron la materia o no cumplen correlativas. La de cursos funciona al dar de baja una matriculación, salvo cuando la baja es por falta de pago (decisión deliberada, queda como está).
- Vencimiento por job diario (08:00) **solo para el curso completo** y solo si el curso tiene configurado "plazo de lista de espera" (días respecto del inicio del período). Al vencer: pasa a `WAITLIST_EXPIRED`, se cancelan sus módulos y se avisa al alumno ("tu pago se reembolsará").
- Insignia "En lista de espera" / "Lista de espera vencida" en las pantallas del alumno.
- El conteo de lista de espera por comisión aparece solo en la ocupación del ciclo (`/academic-offering-cycles/{id}/occupancy`).

### Lo que NO existe (los huecos que esta spec cierra)

1. Ninguna pantalla del personal para ver o modificar la cola.
2. **Cuando un alumno es promovido no se le avisa** (no hay evento ni notificación). La pantalla de inscripción dice "te avisamos si se libera un lugar".
3. **Subir el cupo no promueve**: si el director amplía el cupo de una comisión/curso, los que esperan quedan esperando hasta la próxima baja.
4. **La promoción de materias no mira solapamiento de horarios** del alumno (el guardia de solapamiento existe y se usa al inscribir y al cambiar de comisión, pero no al promover).
5. **Las comisiones de materia y de módulo no vencen nunca** (el plazo existe solo a nivel curso). Esto puede ser correcto; se pregunta abajo.
6. No hay posición en la cola visible para el alumno, ni historial de quién entró/salió/fue movido y por qué.
7. La promoción de comisión de módulo de un curso no re-chequea correlativas ni "ya aprobó" (en cursos puede no aplicar; se confirma abajo).

> Corrección a un supuesto del pedido: "los cursos cortos no promueven" no es cierto en el código. Promueven al dar de baja una matriculación del curso (y por módulo). Lo que les falta es lo mismo que a las materias: aviso, promoción al subir el cupo, y gestión manual.

## 3. Pantalla del personal — "Lista de espera"

Accesible para Administrativo, Preceptor y Director (lectura para los tres; acciones de excepción solo Director y Administrativo — ver pregunta Q2).

### 3.1 Entrada y listado (nivel 1)
Una pantalla "Listas de espera" con una fila por cada comisión/curso que tenga al menos una persona esperando (o toda comisión llena, con filtro). Cada fila muestra: nombre de la comisión o curso, tipo (materia / módulo de curso / curso), período, cupo, ocupados, **cantidad esperando** (número grande) y la **fecha de vencimiento más próxima** si aplica. Filtros: tipo, período, "solo con vencimiento en los próximos 7 días". Orden por defecto: mayor cantidad esperando.

### 3.2 Detalle de una cola (nivel 2)
Al entrar a una fila se ve:
- Encabezado: cupo, ocupados, libres, esperando. Botón "Cambiar cupo" (reusa la edición de cupo que ya existe; ver 4.4).
- Tabla ordenada de la cola: posición, alumno (nombre, DNI), fecha y hora de inscripción, **vía** (alumno autoservicio / personal / reactivación), estado de requisitos (correlativas OK, ya aprobada, solapamiento de horarios — con motivo legible), vencimiento (si aplica), y marca "prioridad manual" si alguien fue movido, con el motivo en un tooltip.
- Cada fila tiene un menú de acciones: **Promover ahora**, **Mover a primer lugar** (con motivo), **Quitar de la lista** (con motivo), **Ver historial**.
- Pestaña "Historial" de la comisión: entradas, promociones, bajas, movimientos y vencimientos con fecha, quién lo hizo y motivo.

### 3.3 Componentes a usar (contra `docs/context/components.md` y las pantallas hermanas)
Mockup pendiente (ver 8). Propuesta inicial, a validar por `ux-advisor`: `PageContainer`, `GlassCard`, `StatCard` (cupo/ocupados/esperando), `TabsList variant="segmented"` (Cola / Historial), tabla con TanStack v8 como el resto de las tablas del proyecto, `StatusPill` (tono `warning` para esperando, `neutral` para vencida), `EmptyState`, `LoadErrorState`, `Skeleton`, `Dialog` de confirmación con `Textarea` para el motivo, `Select` para filtros, `Button` (`gradient` acción primaria, `destructive` para quitar). Ningún componente nuevo previsto.

## 4. Reglas de negocio

1. **Orden: FIFO por fecha y hora de entrada a la cola** (hoy: `enrolledAt` en materias y módulos, `enrollmentDate` en cursos). Desempate por id ascendente (hoy no hay desempate definido).
2. **Prioridad manual**: el personal (Director y Administrativo) puede mover a alguien al primer lugar. Es obligatorio un motivo (mínimo 10 caracteres, máximo 500, como el resto de la auditoría). Queda registrado en la auditoría con quién, cuándo y por qué. Si hay más de uno con prioridad manual, se atienden en el orden en que fueron movidos (el primero movido, el primero promovido); ver Q3.
3. **Promoción automática** (sin cambios de fondo): al liberarse un cupo se evalúa la cola en orden y se promueve al **primer candidato elegible**. Un candidato es **no elegible** si (a) ya aprobó la materia, (b) no cumple correlativas, o (c) **nuevo**: se solapa con otra comisión a la que ya está inscripto ("ENROLLED/IN_PROGRESS") en el mismo período. A los no elegibles se los saltea **sin perder su lugar**; el personal ve el motivo en la columna de requisitos. Si el único motivo es el solapamiento, además se le avisa al alumno que su lugar está "en pausa" hasta resolver el conflicto (ver Q4).
4. **Subir el cupo** de una comisión o curso con cola promueve en el acto tantos candidatos como lugares nuevos haya, en el mismo orden y con las mismas reglas. Bajar el cupo no expulsa a nadie ya inscripto.
5. **Promover a mano** (acción del personal) respeta las mismas elegibilidades (a, b, c). Si el personal quiere promover saltando una de ellas debe usar el circuito existente de excepción vía Director (aprobación del director, `DirectorApprovalRequest`); esta pantalla no lo evita.
6. **Quitar de la lista** pasa la inscripción a `WITHDRAWN` (misma baja que hoy, sin liberar cupo porque no ocupaba) con motivo obligatorio; para cursos con pago de admisión ya enviado, aplica el mismo tratamiento de reembolso que la baja actual (no se inventa uno nuevo; ver Q6).
7. **Vencimiento**: sin cambios para cursos (plazo configurado a nivel curso, job diario 08:00). Se agrega: **aviso previo** al alumno 3 días antes de que venza (configurable; Q5). Para comisiones de materia y de módulo no hay vencimiento (Q1).
8. **Notificaciones** (in-app, vía el mismo mecanismo que `COURSE_WAITLIST_EXPIRED`, respetando preferencias del usuario):
   - "Conseguiste lugar en {comisión/curso}" al ser promovido (nueva).
   - "Tu lugar en {comisión} está en pausa porque se superpone con {otra}" (nueva, solo solapamiento).
   - "Tu espera en {curso} vence el {fecha}" (nueva, 3 días antes).
   - "Te sacamos de la lista de espera de {comisión}" cuando el personal lo quita (nueva, con el motivo **solo si el personal lo marca como visible**; por defecto no se muestra el motivo interno).
   - "No conseguiste lugar…" al vencer (existe).
9. **Concurrencia**: dos personas promoviendo a la vez, o una promoción automática mientras el personal opera, no pueden dejar más ocupados que el cupo ni promover dos veces al mismo alumno. (El sistema ya bloquea la comisión durante la promoción; la gestión manual usa el mismo bloqueo.)
10. **Rol y alcance**: ver cola = Administrativo, Preceptor, Director. Promover, mover, quitar = Administrativo y Director (Preceptor solo lectura — Q2). Docente no ve la lista de espera (solo su roster de inscriptos).
11. **Sin datos de plata nuevos**: esta spec no toca facturación. Promover un `CourseEnrollment` hoy no genera cobro adicional por sí mismo; la interacción con el motor de cuotas cuando el promovido "empieza a deber" se confirma en Q6 antes de implementar.

## 5. Flujos

**F1 — Personal revisa colas.** Entra a "Listas de espera" → ve las comisiones con espera → abre una → ve la cola ordenada con elegibilidad y vencimientos.

**F2 — Se amplía el cupo.** El personal edita el cupo (de 30 a 35) con 4 esperando → el sistema promueve a 4 (si son elegibles) → cada alumno recibe "Conseguiste lugar" → la pantalla muestra ocupados 34/35, esperando 0.

**F3 — Promoción manual con excepción.** El personal abre la cola, elige a alguien en el puesto 5 → "Mover a primer lugar" → escribe motivo → queda en puesto 1 → al liberarse el próximo cupo se promueve a esa persona (o "Promover ahora" si hay lugar libre).

**F4 — Alumno promovido.** Otro alumno se da de baja → el primero elegible pasa a `ENROLLED` → recibe la notificación → su insignia cambia de "En lista de espera" a "Inscripto".

**F5 — Candidato con solapamiento.** El primero de la cola ya cursa en el mismo horario → se lo saltea → se promueve al segundo → el primero recibe "lugar en pausa"; sigue primero en la cola de elegibles apenas resuelva el conflicto.

**F6 — Vencimiento de curso.** Faltan 3 días → aviso al alumno → llega el día → job lo pasa a `WAITLIST_EXPIRED` → aviso (existente).

**F7 — Alumno ve su posición.** En el detalle del curso/materia ve "Lista de espera — posición 3 de 7" (solo número, nunca nombres de otros).

## 6. Criterios de aceptación (Dado / Cuando / Entonces)

1. Dada una comisión con cupo 30, 30 inscriptos y 3 esperando A,B,C (en ese orden), cuando un inscripto se da de baja, entonces A pasa a `ENROLLED`, B y C siguen `WAITLISTED`, A recibe una notificación "Conseguiste lugar".
2. Dada la misma cola, cuando A ya aprobó la materia, entonces se promueve B y A queda esperando con motivo "ya aprobó la materia" visible para el personal.
3. Dada la misma cola, cuando B tiene otra comisión en el mismo horario y A es elegible, entonces se promueve A (B no se toca). Si A no fuera elegible, se promueve C y B recibe el aviso de lugar en pausa.
4. Dado un cupo 30 con 30 inscriptos y 4 esperando, cuando el personal cambia el cupo a 33, entonces se promueven los 3 primeros elegibles y queda 1 esperando.
5. Dado un cupo 30 con 30 inscriptos y 4 esperando, cuando el personal baja el cupo a 28, entonces no se saca a nadie y no se promueve a nadie.
6. Dada una cola de 5, cuando el Administrativo mueve a la persona en el puesto 4 al primer lugar con motivo, entonces aparece en el puesto 1, queda un registro de auditoría con motivo, actor y fecha, y la fila muestra la marca de prioridad manual.
7. Dado el mismo movimiento sin motivo (o con motivo de menos de 10 caracteres), entonces el sistema lo rechaza con un mensaje claro y no cambia nada.
8. Dado un Preceptor, cuando abre una cola, entonces ve todo pero no ve las acciones Promover / Mover / Quitar (o las ve deshabilitadas con tooltip, según el mockup aprobado).
9. Dado un Docente o un Alumno, cuando intenta entrar a la pantalla o a los endpoints, entonces recibe 403.
10. Dado un curso con plazo de espera que vence en 3 días y un alumno esperando, cuando corre el job diario, entonces el alumno recibe el aviso previo una sola vez (no se repite al día siguiente).
11. Dado un curso con 2 esperando y un cupo libre generado por una baja con causa "falta de pago", entonces **no** se promueve (comportamiento vigente) y el personal ve en la cola que hay un lugar libre y puede promover a mano.
12. Dadas dos promociones concurrentes sobre la misma comisión con un solo lugar libre, entonces exactamente una tiene éxito y la otra se rechaza o no hace nada; el ocupado nunca supera el cupo.
13. Dado un alumno esperando, cuando abre su detalle, entonces ve su posición ("3 de 7") y la fecha de vencimiento si aplica, sin ver datos de otros alumnos.
14. Dado el personal que quita a un alumno con motivo, entonces la inscripción queda `WITHDRAWN`, no se libera cupo, hay auditoría y el alumno recibe el aviso.
15. Visual: la pantalla respeta los componentes de 3.3, modo claro/oscuro y ancho móvil (verificado en el navegador).

## 7. Fuera de alcance

- Cambios al motor de facturación o al reembolso (solo se confirma la interacción, Q6).
- Auto-inscripción del alumno con "reservar lugar" por tiempo limitado (oferta con ventana de aceptación). Se menciona como alternativa en Q7 pero no se incluye.
- Lista de espera para mesas de examen, programas completos o aperturas de ciclo.
- Notificaciones por WhatsApp (épica 5.2 sin implementar) y push (apagado).
- Reordenar por criterios automáticos (promedio, año de cursada). Solo FIFO + excepción manual auditada.
- Cambio de estructura de cupos (cupo por curso vs. por módulo).

## 8. Proceso obligatorio antes de codificar

1. Paso del diseño por el agente `ux-advisor`.
2. Mockup como Artifact (skill `vidrio-liquido-mockup`, Dirección B vigente) y aprobación explícita de Gabriel.
3. Solo después, implementación (backend primero con contratos, luego front, o al revés según la regla "front primero por fase").

## 9. Preguntas abiertas (con recomendación)

| # | Pregunta | Recomendación |
|---|---|---|
| Q1 | ¿Las comisiones de materia y módulos deben vencer la espera (por ejemplo, al empezar la cursada, o X días después)? Hoy no vencen; el alumno puede quedar esperando todo el cuatrimestre. | Vencer al cierre de la ventana de inscripción del período (la que ya existe en `Term`), con aviso. Evita colas fantasma que inflan el "esperando". |
| Q2 | ¿El Preceptor puede promover/mover/quitar o solo ver? | Solo ver. Las excepciones al orden las hacen Administrativo y Director (menos gente con poder de saltear la cola). |
| Q3 | Si se mueve a dos personas al primer lugar, ¿quién va primero? | El primero movido, primero promovido (así lo asume la técnica). Alternativa más simple: permitir solo UN prioritario por cola. |
| Q4 | Con solapamiento de horarios, ¿se saltea al alumno o se le promueve igual y se avisa? | Saltear sin perder lugar y avisarle (regla 3). Promoverlo con solapamiento rompería un invariante que ya se exige al inscribir. |
| Q5 | ¿Aviso previo al vencimiento: cuántos días? | 3 días, configurable por instituto en una próxima pasada; en esta fase fijo en 3. |
| Q6 | Al promover un curso, ¿el alumno ya pagó la admisión? ¿qué pasa con el cobro cuando entra a la cursada? | Confirmar con Gabriel el estado real del pago de los WAITLISTED de cursos (el wizard dice "tu comprobante queda en revisión"). No codificar la promoción de cursos con pago pendiente hasta definir si se promueve solo con comprobante aprobado. |
| Q7 | ¿Se quiere "oferta con tiempo para aceptar" (el alumno promovido tiene 48h para confirmar) en vez de promoción directa? | No en esta fase: es más complejo (nuevo estado). Promoción directa + aviso, como hoy. |
| Q8 | ¿El motivo de "quitar de la lista" se le muestra al alumno? | No por defecto (mensaje genérico); el motivo queda interno en la auditoría. |
| Q9 | ¿Las comisiones de módulo de un curso necesitan chequeo de correlativas/“ya aprobó” como las de materias? | No, no existen correlativas entre módulos de un curso corto hoy. Confirmar. |

## 10. Decisiones de Gabriel (16-nov-2026)

Todas las recomendaciones de la sección 9 quedan aprobadas:
- Q1: la espera vence al cierre de la ventana de inscripción del período, con aviso.
- Q2: el Preceptor solo ve; promover, mover y quitar son del Administrativo y el Director.
- Q3: el primero movido al primer lugar es el primero promovido.
- Q4: con solapamiento de horarios se saltea al alumno sin perder su lugar y se le avisa.
- Q5: aviso 3 días antes del vencimiento, fijo en esta fase.
- Q6: un curso solo se promueve a un alumno con el comprobante de admisión aprobado; con pago pendiente o en revisión se saltea sin perder lugar.
- Q7: promoción directa con aviso, sin plazo para aceptar.
- Q8: el motivo de quitar de la lista queda interno en la auditoría; al alumno, mensaje genérico.
- Q9: sin correlativas entre módulos de un curso.
