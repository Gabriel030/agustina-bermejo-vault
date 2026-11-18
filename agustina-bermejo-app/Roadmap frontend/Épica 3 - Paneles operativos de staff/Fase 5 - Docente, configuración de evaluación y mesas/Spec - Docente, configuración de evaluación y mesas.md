---
proyecto: agustina-bermejo-app
tipo: spec técnica
estado: backend completo y verificado (399 tests), falta mockup y frontend del lado Dirección
rama base: la que integre la Fase 1 de la Épica 1 (Login y autenticación)
---

# Spec — Docente, configuración de evaluación y mesas

**Mockup completo**: lado Docente — [[Docente · Mis comisiones]] (bandeja) y [[Docente · Configuración de evaluación]] (detalle de comisión). Lado Dirección — [[Director · Esquemas de evaluación]] (CRUD-lite de `EvaluationScheme`), [[Director · Aprobaciones]] (ampliada con la 3ra sección) y [[Director · Revisar configuración de evaluación]] (mismo componente de detalle que el Docente, en solo lectura con Aprobar/Rechazar). Cierra un gap que ya estaba anotado explícitamente en [[Spec - Docente, tomar asistencia]] ("cargar notas, setear fecha de parciales, definir notas de finales... no tienen mockup todavía y quedan fuera de esta spec") y que se confirmó como gap real de backend (no solo de UI) durante la [[Épica 2 - Autoservicio del alumno|Épica 2]] Fase 2 (Alumno · Mis carreras, PR #30), al construir Mesas de examen del lado del alumno.

## Qué resuelve y para quién

Hoy, cuando Dirección da de alta una materia/comisión de un cuatrimestre y le asigna un Docente, ese Docente no tiene ningún camino para configurar cómo se va a evaluar su propia comisión: cuántos TPs va a pedir (1, 2 o 3), cuándo son los parciales, ni cuándo son los llamados de final. Esa configuración hoy solo la puede cargar Preceptor o Administrativo, nunca el Docente — y ni siquiera existe una pantalla para hacerlo, solo los endpoints de backend (pensados para staff administrativo, no para el Docente dueño de la comisión).

Esta fase le da al Docente la capacidad de configurar la evaluación y las mesas de su propia comisión, y a Dirección/Administración la capacidad de ver y modificar esa misma configuración (no es exclusiva del Docente, es compartida).

## Contexto verificado

- `SubjectSectionController` (`backend/src/main/java/com/red_escuela/backend/controller/SubjectSectionController.java`) — los 6 endpoints (crear/editar comisión, que es donde se asigna `evaluationSchemeId`) tienen `@PreAuthorize("hasRole('PRECEPTOR') or hasRole('ADMINISTRATIVO')")`. Ningún método acepta `DOCENTE`.
- `ExamBoardController` (`backend/src/main/java/com/red_escuela/backend/controller/ExamBoardController.java`) — crear mesa (`POST /exam-boards`), asignar tribunal, cerrar acta: los tres con el mismo `@PreAuthorize`, sin `DOCENTE`.
- `EvaluationScheme` (entidad) ya tiene todos los campos de dominio que hacen falta: `examCountExpected`, `tpCountExpected`, `hasFinal`, `minRegularGrade`, `minApprovalGrade`, y `promotionMinGrade` (agregado en el PR #30, nota de corte de promoción sin final). El gap es de **autorización/UI**, no de modelo de datos — no hace falta ninguna migración para esta fase, salvo que la spec técnica final decida agregar algo nuevo al diseñarla en detalle.
- `ExamBoard` ya tiene `classroom` (aula, agregado en el PR #30), `examDate`, `registrationStart`/`registrationEnd`.
- Patrón "comisión propia" ya existe y está probado en dos lugares del dominio de evaluación: `AttendanceController`/`AttendanceService` (`NotOwnSectionException`) y `GradeItemController`/`GradeItemService` — el mismo criterio (Docente solo puede operar sobre una comisión donde está asignado como instructor, vía `SubjectSectionInstructorRepository.existsBySectionIdAndInstructorId`) aplicaría acá.

## Flujo esperado (resuelto con el usuario, 2026-08-29)

Es un flujo de propuesta + aprobación, mismo espíritu que otros flujos ya existentes en el proyecto (ej. justificación de inasistencias), no alta directa:

1. Dirección/Administración da de alta la materia/comisión del cuatrimestre, asigna el Docente y define el `Term` con sus fechas (`startDate`/`endDate`) — flujo ya existente, sin cambios.
2. El Docente entra con su rol y arma, para cada comisión propia, una **propuesta** de configuración: fecha del primer y segundo parcial, cantidad de TPs (1, 2 o 3) y sus fechas de entrega, y fecha del primer y segundo llamado de final. El Docente **no** puede tocar con cuánto se aprueba (`minRegularGrade`/`minApprovalGrade`) ni el régimen de promoción (`promotionMinGrade`) — eso es institucional, fuera de su alcance.
3. Todas las fechas de la propuesta tienen que caer dentro de `Term.startDate`/`Term.endDate` — se valida al guardar, mismo criterio que ya usan `CourseEnrollmentService`/`SubjectSectionEnrollmentService` para rangos de fecha inválidos.
4. La propuesta tiene que quedar armada y enviada **antes** de `Term.startDate` — pasada esa fecha, el Docente ya no puede crear ni editar una propuesta pendiente para esa comisión (si hace falta un ajuste después, es un caso de excepción que resuelve Dirección directamente, fuera de este flujo).
5. Al enviarla, dispara una notificación a Dirección (ver "Módulo de notificaciones" abajo) para que la revise.
6. Dirección aprueba o rechaza. Si aprueba, la configuración queda activa (se refleja en `EvaluationScheme` de esa comisión y se crean los `ExamBoard` correspondientes a los llamados de final). Si rechaza, vuelve al Docente editable, con notificación de vuelta.
7. Dirección/Administración también pueden ver y editar directamente la configuración de cualquier comisión (no tienen el filtro "comisión propia" que sí aplica al Docente) — este camino no pasa por el flujo de aprobación, es edición directa de staff.

Los dos plazos de inscripción que el usuario preguntó "dónde se definen" **ya existen en el modelo, no hace falta diseño nuevo**:
- Inscripción a la carrera/curso: `Course.registrationStart`/`registrationEnd` ([Course.java:43](../../../../../../proyectos/agustina-bermejo-app/backend/src/main/java/com/red_escuela/backend/entity/Course.java)).
- Inscripción a materias/comisiones del cuatrimestre: `Term.enrollmentStart`/`enrollmentEnd` + `enrollmentOverride` ([Term.java:37](../../../../../../proyectos/agustina-bermejo-app/backend/src/main/java/com/red_escuela/backend/entity/Term.java)).

Ambos ya los define Dirección/Administrativo al crear/editar `Course`/`Term`. La ventana del Docente para proponer configuración se ancla a `Term.startDate`, no a estos campos de inscripción (son conceptos distintos: inscripción de alumnos vs. carga de configuración del Docente).

## Instructor Titular vs. Adjunto (nuevo, 2026-08-29)

Una comisión puede tener más de un instructor asignado (`SubjectSectionInstructor.role`: `LEAD`/Titular, `ASSISTANT`/Adjunto, `PRACTICAL`/Práctico, `LAB`, `GUEST`) — ya modelado, no hace falta nada nuevo de datos. Lo que sí es una decisión nueva de esta fase: **solo el Titular (`LEAD`) puede editar y enviar la propuesta de `SectionEvaluationConfig`**; el resto de los instructores asignados la ve en solo lectura. Difiere del criterio que ya usa `AttendanceService` (`NotOwnSectionException`, donde cualquier instructor asignado sin importar el rol cuenta como "comisión propia") — acá se restringe a `LEAD` específicamente para evitar que dos docentes editen la misma propuesta sin coordinarse. Las dos pantallas del Docente ([[Docente · Mis comisiones]] y [[Docente · Configuración de evaluación]]) muestran el listado completo de instructores asignados con su rol, no solo al que está logueado.

## Cantidad de parciales según materia anual/cuatrimestral (fix, 2026-08-29)

Gap real encontrado por el usuario: la primera versión de `SectionEvaluationConfig` tenía hardcodeados solo `exam1Date`/`exam2Date` (2 parciales fijos), asumiendo siempre cuatrimestral — una materia **anual** puede tener más (ej. 4). La cantidad de parciales esperados **ya existía** como campo institucional (`EvaluationScheme.examCountExpected`), pero `SectionEvaluationConfig` no lo usaba para nada — se corrigió sumando `exam3Date`/`exam4Date` (migración `V37__section_evaluation_config_more_exams.sql`), mismo patrón de columnas fijas que ya usan los TPs (hasta 3). `SectionEvaluationConfigResponse` ahora expone `examCountExpected` (leído del `EvaluationScheme` asignado a la comisión) para que el frontend sepa cuántos campos de fecha de parcial mostrarle al Docente — Dirección define esa cantidad al crear el esquema institucional (cuatrimestral: 2, anual: hasta 4), no el Docente.

**Mockup del caso anual**: [[Docente · Configuración de evaluación (materia anual)]] — variante con 4 campos de parcial en vez de 2. También se corrigió un gap encontrado por el usuario en la grilla de Notas del Alumno ya implementada (`frontend/src/lib/notas.js`, `COLUMNAS_NOTAS`): tenía hardcodeadas solo 2 columnas de parcial, se sumaron `parcial3`/`parcial4` con el mismo criterio que ya usaban los TP (columnas fijas siempre visibles, "—" si no aplica) — verificado con la suite de tests del frontend en verde (31/31).

**Los 2 llamados a final NO cambian con esto** — siguen siendo siempre 2 (`finalCall1Date`/`finalCall2Date`), es una regla de negocio distinta ("el alumno tiene 2 oportunidades para dar el final"), no depende de si la materia es anual o cuatrimestral.

## Feriados (nuevo, 2026-08-29)

Entidad nueva `Holiday` (fecha + descripción). **Alcance de esta fase**: se crea la entidad/tabla y se **consulta** desde acá (validación de fechas + marcado visual en el calendario del Docente, ver abajo). La **pantalla de carga** (CRUD para que Dirección/Administrativo la complete) queda para una fase posterior — no se resuelve con una librería/API externa: los feriados "puente" en Argentina se decretan año a año sin regla calculable, no hay fuente automática confiable (se evaluaron `jollyday` y Nager.Date y se descartaron ambas como fuente de verdad). Hasta que exista esa pantalla, la tabla se carga a mano (migración/seed) — mismo patrón que hoy tiene `EvaluationScheme` antes de esta fase.

- **Validación**: al guardar cualquier fecha de la configuración variable de una comisión (entrega de TP, parcial, llamado a final), además del chequeo de rango contra `Term.startDate`/`Term.endDate` ya definido, se valida contra la tabla `Holiday` — una fecha que coincide con un feriado se rechaza, tanto en el guardado como (del lado UI) deshabilitada directamente en el selector de fecha para que no se pueda ni elegir.
- **Visibilidad en el calendario del Docente**: el mini-calendario de [[Docente · Configuración de evaluación]] marca los feriados del período (día sombreado/deshabilitado, distinto de los colores de evento ya definidos) — así el Docente entiende de entrada por qué una fecha no está disponible, no se entera recién al intentar guardarla.
- **Alcance**: por ahora, feriados nacionales únicamente (no hay concepto de feriado regional/provincial en este dominio) — si hiciera falta en el futuro, es una extensión del mismo modelo (`Holiday.scope` o similar), no un rediseño.

## Módulo de notificaciones (nuevo, decidido con el usuario)

Primer caso real de notificación del sistema — hoy no existe ningún `NotificationService`/`JavaMailSender` en el backend. Decisiones tomadas:

- **Alcance de esta fase: solo in-app.** Una bandeja/lista de notificaciones (ej. "propuestas pendientes de aprobación") en el panel de Dirección, y una de "tu propuesta fue aprobada/rechazada" en el panel del Docente. Nada de email ni WhatsApp todavía.
- **WhatsApp queda descartado para notificaciones**, no solo para esta fase — no existe una opción gratuita real para mensajes iniciados por el negocio (Meta exige cuenta de WhatsApp Business verificada, número dedicado y plantillas pre-aprobadas, con costo pasado un umbral bajo de conversaciones). Coincide con lo ya marcado como "bloqueado por decisiones de negocio" en decisiones de infraestructura previas.
- **Email queda para una fase posterior**, cuando haga falta — la opción evaluada y recomendada quel día que se implemente es **Brevo** (SMTP relay, 300 emails/día gratis sin tarjeta) vía `spring-boot-starter-mail` (`JavaMailSender`), con el HTML del template armado con Thymeleaf del lado del backend (no el motor de plantillas del proveedor).
- **Patrón de implementación para esta fase**: `ApplicationEventPublisher`/`@EventListener` simple (no Outbox) — la notificación in-app se persiste en la misma transacción que el hecho de negocio que la origina (crear propuesta, aprobar, rechazar), así que no hay ventana de pérdida real que Outbox resolviera (esa ventana solo aparece con un canal externo que puede estar caído, ej. email/WhatsApp — no aplica hoy). Se revisita Outbox cuando se sume un canal externo (email) o cuando llegue el caso ya identificado de Épica 8 Fase 4 (aviso de riesgo de mora).
- **Pero centralizado desde el arranque**, pensado para crecer sin rediseño: un módulo `notification/` con...
  - Entidad `Notification` (dominio propio: destinatario `Person`, `type` enum — ej. `EVALUATION_CONFIG_PROPOSED`, `EVALUATION_CONFIG_APPROVED`, `EVALUATION_CONFIG_REJECTED` —, mensaje, `read` boolean, `createdAt`, referencia opcional a la entidad de origen).
  - Eventos de dominio (`EvaluationConfigProposedEvent`, `EvaluationConfigApprovedEvent`, `EvaluationConfigRejectedEvent`) publicados vía `ApplicationEventPublisher` desde el service que hace el cambio de estado — no acopla el flujo de aprobación al módulo de notificaciones.
  - `NotificationDispatcher` (`@EventListener`) que traduce cada evento de dominio a una `Notification` y la persiste — es el único punto que conoce el mapeo evento→notificación.
  - **Patrón aplicado: Strategy para canales de entrega** — interfaz `NotificationChannel` con un solo método (`send(Notification)`), un solo impl hoy (`InAppNotificationChannel`, que ya está resuelto con solo persistir la entidad). Cuando se sume email, es un impl nuevo (`EmailNotificationChannel`) sin tocar el dispatcher. Esto es lo que deja preparado el terreno para la sección de preferencias de usuario que el usuario ya adelantó como necesidad futura (por canal, por usuario, sin rediseñar el módulo).
  - Fuera de esta fase, explícitamente: preferencias de usuario por canal (requiere su propia entidad `NotificationPreference` y pantalla — no se diseña todavía, solo se deja el módulo listo para no tener que reabrirlo).
  - **`NotificationTopic` (2026-08-29)**: tercer implementador de `NotificationRecipient`, junto a `PersonRecipient`/`RoleRecipient` — un enum que agrupa de una vez los roles de una audiencia recurrente (`DIRECTOR_APPROVALS`, `EVALUATION_CONFIG_SUPERVISION`). Antes cada evento declaraba sus `RoleRecipient` sueltos, con el riesgo de que un evento nuevo se olvidara de sumar un rol que otro evento similar sí tenía; con el tópico, ese ajuste se hace en un solo lugar y todos los eventos suscriptos se actualizan solos. El destinatario puntual (ej. el Docente dueño de la propuesta) sigue siendo un `PersonRecipient` aparte — un tópico solo sirve para audiencias que no varían por instancia.

### Recordatorios de configuración sin aprobar (nuevo, 2026-08-29)

Job programado (`@Scheduled`, corre una vez por día — mismo mecanismo de recurrencia in-process ya decidido en el proyecto, sin infraestructura nueva) que barre todas las comisiones cuyo esquema variable **no llegó a `APPROVED`** (sigue en `DRAFT`, `PENDING_APPROVAL` o `REJECTED`) y dispara un recordatorio quirúrgico en dos momentos:

- **10 días** antes de `Term.enrollmentStart`.
- **5 días** antes de `Term.enrollmentStart`.

Importante: se ancla a `Term.enrollmentStart` (apertura de la inscripción a materias), **no** a `Term.startDate` (inicio de cursada) — el usuario lo remarcó explícitamente porque avisar recién cuando arrancan las clases ya es tarde para corregir algo; la inscripción es el momento donde todavía hay margen de reacción real.

Destinatarios, reusando el mismo diseño Composite de recipients (sin patrón nuevo): `PersonRecipient(docente asignado a la comisión)` + `RoleRecipient("DIRECTOR")` + `RoleRecipient("ADMINISTRATIVO")` — a los tresles llega el mismo aviso, porque cualquiera de los tres puede destrabar la situación (el Docente completando/reenviando, Dirección/Administrativo aprobando o interviniendo directo). El evento que dispara esto no es una transición de estado (como los anteriores) sino el propio job programado — no cambia nada del diseño del `NotificationDispatcher`, solo agrega una fuente de eventos más aparte de los cambios de estado.

## Preguntas abiertas (sin responder, no asumir)

- **Modelo de datos de la propuesta**: `EvaluationScheme` hoy se referencia desde `SubjectSection`/`CourseSubjectSection` sin constraint de unicidad — está pensado como potencialmente compartido entre comisiones. Si la propuesta de un Docente edita directamente el `EvaluationScheme` de su comisión, puede estar pisando la configuración de otra comisión que comparta la misma fila. A resolver en el diseño técnico detallado: o bien la propuesta vive en una entidad nueva (`EvaluationConfigProposal`) separada de `EvaluationScheme`, y solo al aprobarse crea/reasigna un `EvaluationScheme` **propio de esa comisión** (nunca reutiliza uno compartido); o se audita primero si en la práctica ya es 1:1 y se agrega la constraint que falta.
- **Fechas de parciales y de entrega de TP no están modeladas hoy en ningún lado** — lo único parecido es `GradeItem.date`, que se carga recién cuando la nota ya existe (después del hecho, no antes). Hace falta campo(s) nuevos (probablemente en la misma `EvaluationConfigProposal`/`EvaluationScheme`) para que el alumno pueda ver estas fechas de antemano — a diseñar en la spec técnica detallada, no bloquea el resto del flujo.
- Confirmar contra el código real si `GradeItemController` ya acepta `DOCENTE` para cargar notas (si ya lo acepta, la carga de notas queda fuera de esta fase igual que antes — no cambia).

## Explícitamente fuera de esta fase

- El mockup de la pantalla en sí — no existe todavía, esta spec es la base para diseñarlo, no un reemplazo del paso de diseño de UI.
- Cargar notas — ya tiene su propio camino (`GradeItemController`, usado hoy por Docente vía `cargarNotaProgramEnrollment`/`cargarNotaCourseEnrollment`, confirmar si esos endpoints ya aceptan `DOCENTE` o si comparten el mismo gap).
- El lado "course" (cursos, no carreras) de mesas de examen — mismo alcance reducido que ya tiene el autoservicio del alumno (`MeExamBoardRegistrationController`, "alcance limitado al lado program por ahora").
- Notificaciones por email o WhatsApp — esta fase es in-app únicamente. WhatsApp queda descartado en general (no hay opción gratuita real); email queda pensado (Brevo) pero no implementado.
- Preferencias de usuario por canal de notificación — el módulo de notificaciones queda preparado para esto (patrón Strategy) pero la entidad `NotificationPreference` y su pantalla no se diseñan en esta fase.
- Patrón Outbox — se usa `ApplicationEventPublisher` simple porque el único canal de esta fase es in-app (sin ventana de pérdida real). Se revisita cuando se sume un canal externo.

## Verificación (cuando se implemente)

- Confirmar contra el código real si `GradeItemController` ya acepta `DOCENTE` para cargar notas (si ya lo acepta, esta fase es más chica de lo que parece — solo falta la configuración de esquema/mesas, no la carga de notas).
- Un Docente sin comisión asignada no puede configurar ninguna materia (mismo criterio `NotOwnSectionException` que ya prueban `AttendanceServiceTest`/`GradeItemServiceTest`).
- Dirección/Administración pueden editar la configuración de una comisión aunque no sean su Docente asignado.

[[Épica 3 - Paneles operativos de staff]]
