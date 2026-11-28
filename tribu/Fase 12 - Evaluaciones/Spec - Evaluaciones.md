---
proyecto: tribu
tipo: spec técnica
estado: diseño
rama base: develop
---

# Spec — Evaluaciones (Fase 12)

Plan: [[Plan de implementación - Tribu MVP]] · Arquitectura: [[Arquitectura - Monolito modular hexagonal]] · Índice: [[Indice]] · Investigación: [[Investigación - Evaluaciones]]

Decisiones que esta spec respeta como ley: P-31, P-32, P-34 a P-40 (ver [[Indice]]). Las 5 entrevistas a docentes (P-40) corren en paralelo: lo que surja ajusta esta spec **antes** de implementar, nunca durante.

## Depende de

- [[Spec - Sesión en vivo y unión por código]] (Fase 1): `IdentityProvider` (Better Auth con email, Google y Microsoft), `Clock` / `IdGenerator`, `participant` y `liveSession`.
- [[Spec - Modo presentación]] (Fase 3): el puerto `JobScheduler`, que acá abre y cierra evaluaciones y vence intentos.
- [[Spec - Quiz competitivo]] (Fase 4): los tipos **Elegir respuesta** y **Escribir respuesta**, `AnswerMatcher` (`ChoiceMatcher`, `TextAnswerMatcher` con OSA ≤ 1), `multiCorrectScoring` (P-35) y el motor `QuizRound` para el modo en vivo.
- [[Spec - Resultados, historial y exportación]] (Fase 7): el pipeline de exportación (`export`, `DocumentRenderer`, `BlobStorage`, `OutboxDispatcher`), la página de Resultados y el job `anonymize-participants`, que esta fase modifica.
- [[Spec - Grilla de planes, promociones y beneficios]] (Fase 8.1): `EntitlementPolicy`, `@RequiresFeature` y `useEntitlement` para las tres features nuevas.
- [[Spec - Colaboración y comentarios]] (Fase 9): `PresentationAccessPolicy` (roles del colaborador), el rol Admin del workspace y el puerto de email para avisar la publicación de notas.

**Queda para la fase siguiente (LTI 1.3, P-36)**: lanzamiento desde Moodle y después Canvas (Core + AGS solo `score` + Deep Linking), devolución de la nota publicada al libro de calificaciones, columna de asistencia, roster desde NRPS y sesión del alumno que viaje en el token (sin cookies de terceros dentro del iframe). Esta fase deja listo lo que LTI va a consumir: el evento `GradesPublished` en el outbox, el VO `Grade` con `scaleMax` (que se traduce a `scoreMaximum`) y la lista de alumnos como abstracción (`AssessmentRoster`), que LTI va a poder llenar desde NRPS.

## Idea central

Una **evaluación** (`assessment`) se crea a partir de una presentación que tiene preguntas de quiz. No es un tipo de slide nuevo: es una **asignación** de esa presentación a un grupo de alumnos que cambia tres cosas respecto del quiz de la Fase 4:

1. **Quién responde**: alumnos con cuenta propia (P-32), opcionalmente restringidos a una lista de emails.
2. **Cuándo se responde**: en vivo (el docente marca el ritmo, como en la Fase 4) o a ritmo propio dentro de una ventana de fechas (P-31).
3. **Qué resulta**: una **nota** en escala configurable calculada solo con aciertos (P-34), no puntos por velocidad.

Una presentación puede tener varias evaluaciones (por ejemplo "Comisión A" y "Comisión B"), cada una con su link, su ventana, su lista y sus resultados.

## Flujos de usuario

**F12.1 — El docente arma la evaluación.**
- Desde el editor o desde la lista de presentaciones: botón **"Evaluar"** → "Crear evaluación". Se abre la pantalla de la evaluación con cuatro pestañas (`SegmentedTabs`): **Configuración**, **Seguimiento**, **Revisión** y **Reportes**.
- En Configuración:
  - Nombre ("Parcial 1 — Comisión A").
  - **Modo**: "A tu ritmo, con fecha límite" (por defecto) o "En vivo".
  - **Ventana** (solo a ritmo propio): "Abre el" y "Cierra el", con fecha y hora en el huso horario del perfil del docente (P-47), mostrado al lado ("hora de Buenos Aires").
  - **Límite de tiempo** opcional ("Sin límite" o de 5 a 300 minutos).
  - **Entregas tarde**: interruptor "Aceptar entregas tarde hasta…" con una segunda fecha.
  - **Orden aleatorio**: "Mezclar preguntas" y "Mezclar opciones" (por alumno).
  - **Calificación**: escala (1–10 por defecto, o 0–10, o 0–100), forma de convertir ("Proporcional" por defecto o "Lineal"), nota de aprobación (6 por defecto) y decimales (0, 1 o 2; 1 por defecto).
  - **Qué ve el alumno después de publicar** (P-39): "Solo la nota" (por defecto), "La nota y sus respuestas", "La nota, sus respuestas, las correctas y la explicación".
  - **Lista de alumnos** opcional: se pegan emails; si hay lista, solo esas cuentas pueden rendir y los que no entregan aparecen como "No entregó".
  - En vivo: "Mostrar ranking" (apagado por defecto).
  - "Avisar por email cuando publique las notas" (encendido por defecto).
- La **explicación** de cada pregunta se escribe en el editor de la Fase 4, en el panel de la pregunta ("Explicación (opcional)").

**F12.2 — Asigna con ventana de fechas.**
- "Programar" congela las preguntas (snapshot) y deja la evaluación PROGRAMADA (o ABIERTA si la fecha de apertura ya pasó).
- Panel "Compartir": link `/e/{assessmentKey}`, QR y "Copiar link".
- Mientras está abierta, el docente puede "Extender cierre", "Cerrar ahora" y dar **tiempo extra** a un alumno (×1,25, ×1,5 o ×2 sobre el límite de tiempo).

**F12.3 — El alumno entra y rinde a ritmo propio.**
- Abre el link o escanea el QR. Sin sesión, ve el nombre de la evaluación, el docente, la ventana en **su** huso horario y "Continuar con Google", "Continuar con Microsoft" o "Continuar con email". Después de ingresar vuelve a la evaluación.
- Pantalla de inicio: "12 preguntas · 40 minutos · Un solo intento · Cierra el 5 dic, 23:59 (hora de Madrid)" y **"Comenzar"**.
- Rinde: una pregunta por pantalla, "Pregunta 3 de 12", mapa de preguntas, "Anterior" / "Siguiente", guardado automático ("Guardado") y reloj si hay límite. Puede cambiar respuestas hasta entregar.
- **"Entregar"** → confirmación con las preguntas sin responder → "¡Listo! Entregaste la evaluación".
- Si se termina su tiempo o cierra la ventana, se entrega solo con lo guardado.

**F12.4 — El alumno rinde en vivo.**
- El docente toca "Presentar evaluación": arranca una sesión de la Fase 4 que **exige cuenta**. El alumno entra con el código o el QR, inicia sesión y su nombre es el de la cuenta (no se puede cambiar).
- Se juega como el quiz de la Fase 4, con ranking solo si el docente lo activó. Al terminar la presentación, la evaluación cierra y todos quedan "Entregado".

**F12.5 — El docente monitorea.** Pestaña Seguimiento: contadores (Sin empezar, En curso, Entregado, Tarde, No entregó) y una fila por alumno con progreso ("7 de 12"), tiempo restante y acciones (tiempo extra).

**F12.6 — Revisa, corrige y ajusta.** Pestaña Revisión:
- Por cada pregunta de **Escribir respuesta**, las respuestas distintas (normalizadas) con su cantidad y estado. "Marcar como correcta" o "Marcar como incorrecta" aplica a **todos** los que escribieron lo mismo y recalcula las notas.
- "Ajustar nota" de un alumno, con **motivo obligatorio**. "Quitar ajuste" vuelve a la nota calculada.

**F12.7 — Publica.** "Publicar notas" (solo con la evaluación cerrada). El alumno pasa de "Entregado" a ver lo que el docente configuró. "Ocultar notas" deshace la publicación.

**F12.8 — El alumno ve su resultado.** En el mismo link o en **"Mis evaluaciones"** (`/app/evaluaciones`), con el estado de cada una.

### Reglas de negocio

- **R12.1 — Qué preguntas cuentan.** Solo las slides de tipo Elegir respuesta y Escribir respuesta. Las demás slides no se incluyen a ritmo propio y en vivo se muestran sin contar. Toda pregunta incluida tiene que tener respuesta correcta (al menos una opción correcta o al menos una aceptada). Todas las preguntas pesan lo mismo.
- **R12.2 — Snapshot.** Al programar (ritmo propio) o al presentar (en vivo) se copian las preguntas a `assessmentQuestion`. Editar la presentación después no cambia la evaluación. Mientras no haya intentos, "Actualizar preguntas" vuelve a copiar; con intentos, 409 `RESULTS_LOCK`.
- **R12.3 — Estados de la evaluación.** `DRAFT → SCHEDULED → OPEN → CLOSED ⇄ PUBLISHED`; en vivo, `DRAFT → LIVE → CLOSED ⇄ PUBLISHED`. `CLOSED → OPEN` ("Reabrir") solo si no está publicada y con una fecha de cierre nueva y futura. Cualquier otra transición: 409 `INVALID_ASSESSMENT_TRANSITION`.
- **R12.4 — Estados del intento.** `IN_PROGRESS → SUBMITTED` (entregó el alumno) o `IN_PROGRESS → EXPIRED` (se terminó su tiempo o cerró la ventana). Los dos estados finales se califican igual, con lo guardado. "Sin empezar" y "No entregó" no son estados del intento: se derivan de la lista de alumnos (sin intento, antes o después del cierre).
- **R12.5 — Un intento por cuenta y evaluación** (unique `assessmentId, userId`). "Comenzar" dos veces devuelve el mismo intento.
- **R12.6 — Reloj del servidor.** Toda decisión de tiempo usa `Clock`. El cliente recibe `deadlineAt` y `serverNow` y solo los muestra. Una respuesta o entrega cuenta si el servidor la **recibe** con `now ≤ límite` (el límite es inclusivo al milisegundo). No hay tolerancia de red.
- **R12.7 — Límite del intento.** `deadlineAt = min(startedAt + timeLimit × multiplicador, cierreEfectivo)`, donde `cierreEfectivo = lateUntil` si se aceptan entregas tarde y `closesAt` si no. Sin límite de tiempo, `deadlineAt = cierreEfectivo`. El tiempo extra **no** extiende la ventana.
- **R12.8 — Tarde.** Con "Aceptar entregas tarde", se puede comenzar y entregar entre `closesAt` y `lateUntil`; el intento queda `late = true` y se muestra "Tarde". No hay penalidad automática: el docente puede ajustar la nota.
- **R12.9 — Respuestas a ritmo propio.** Se pueden cambiar hasta entregar (la regla "una sola respuesta" de la Fase 4 aplica solo en vivo). Una respuesta vacía es "Sin responder".
- **R12.10 — Crédito por pregunta** (fracción exacta, numerador y denominador enteros):
  - Elegir respuesta `ALL_OR_NOTHING`: 1 si eligió exactamente las correctas; si no, 0.
  - Elegir respuesta `PROPORTIONAL` (P-35): `max(0, (correctas elegidas − incorrectas elegidas) / total de correctas)`.
  - Escribir respuesta: 1 si `TextAnswerMatcher` acepta (o el docente la marcó correcta); 0 si no (o si el docente la marcó incorrecta).
  - Sin responder: 0, marcado "Sin responder" (distinto de "Incorrecta").
- **R12.11 — Nota** (P-34). `p = Σ créditos / cantidad de preguntas` (fracción exacta).
  - "Proporcional" (por defecto): `nota = max(escalaMín, escalaMáx × p)`.
  - "Lineal": `nota = escalaMín + (escalaMáx − escalaMín) × p`.
  - Se redondea **una sola vez, al final**, HALF_UP a los decimales configurados. **Aprobado** si la nota redondeada ≥ nota de aprobación.
  - El porcentaje que se muestra es `p × 100` con HALF_UP a entero.
  - **La latencia no es entrada del cálculo**: la función de nota no la recibe.
- **R12.12 — Ajuste manual.** El docente fija una nota dentro de la escala con un motivo de 5 a 300 caracteres. El ajuste **gana** sobre la nota calculada, también si después se recalcula (se avisa "La nota calculada cambió a X"). Se puede ajustar a alguien que no entregó.
- **R12.13 — Publicación.** Solo con la evaluación CLOSED. Antes de publicar, el alumno no recibe nota, créditos ni correctas por ninguna vía. Después recibe solo lo que permite la visibilidad (P-39). Recalcular o ajustar con la evaluación publicada se refleja al instante, con "Actualizada el…".
- **R12.14 — En vivo.** Exige cuenta: un participante por cuenta y sesión (reconectar desde otro dispositivo es el mismo participante). Quien entra tarde tiene "Sin responder" en las anteriores (no "Incorrecta"). El tiempo por pregunta es el de la Fase 4, sin tiempo extra. Los puntos por velocidad existen solo para el ranking. Terminar la presentación cierra la evaluación.
- **R12.15 — Lista de alumnos.** Hasta 500 emails, normalizados a minúsculas y sin espacios. Solo se compara contra un **email verificado** de la cuenta.
- **R12.16 — Límite del plan.** `assessments.students_per_assessment` cuenta las cuentas distintas con intento (y, si hay lista, el tamaño de la lista). Quien ya empezó nunca queda afuera.
- **R12.17 — Retención** (P-37):
  - En cuentas sin `assessments.custom_retention`, las sesiones y los intentos de evaluaciones quedan fuera de la anonimización a 12 meses (P-13) y del límite de 3 sesiones de Free (P-8), y se conservan mientras exista la presentación.
  - Con `assessments.custom_retention`, el Admin fija de 2 a 10 años (5 por defecto). Vencido el plazo (contado desde el cierre), se anonimiza al alumno ("Alumno N") y se borran sus respuestas; quedan la nota y los agregados.
  - Mientras dure la retención, la presentación no se puede borrar.
- **R12.18 — Permisos.** Dueño y colaboradores con rol "editar" gestionan la evaluación; "comentar" y "ver" reciben 403; sin acceso a la presentación, 404. El alumno solo accede a su propio intento.

### Decisiones tomadas en esta spec (validar con Gabriel)

| # | Decisión | Alternativa descartada |
|---|---|---|
| D12-1 | Conversión "Proporcional con piso" por defecto: 7 de 10 → 7,0 (lo esperable en Argentina); "Lineal" como opción | Lineal por defecto (7 de 10 → 7,3) |
| D12-2 | 1 decimal por defecto, HALF_UP una vez al final, aprobación sobre la nota redondeada | Redondear por pregunta o comparar sin redondear |
| D12-3 | Snapshot de preguntas al programar | Leer siempre la presentación viva y bloquearla |
| D12-4 | El tiempo extra no extiende la ventana de cierre | Que el tiempo extra pase el cierre |
| D12-5 | A ritmo propio se puede cambiar la respuesta hasta entregar | Una sola respuesta como en vivo |
| D12-6 | "No entregó" queda sin nota (vacío) salvo ajuste manual | Poner la nota mínima automática |
| D12-7 | Visibilidad por defecto: "Solo la nota" | "Nota y respuestas" |
| D12-8 | Free: 30 alumnos por evaluación | 20 o 40 |
| D12-9 | Retención de organización: 5 años por defecto; al vencer, anonimiza y borra respuestas; bloquea borrar la presentación mientras dura | Borrado total al vencer |
| D12-10 | Entregas tarde sin penalidad automática | Penalidad porcentual configurable |
| D12-11 | Publicar solo con la evaluación cerrada | Publicar por alumno a medida que entrega |
| D12-12 | El ajuste manual sobrevive a los recálculos | El recálculo pisa el ajuste |
| D12-13 | En vivo, ranking apagado por defecto | Encendido como en la Fase 4 |
| D12-14 | Tiempo extra solo a ritmo propio | También en vivo (más tiempo por pregunta) |
| D12-15 | La lista se compara solo contra emails verificados | Cualquier email de la cuenta |
| D12-16 | Límite de cierre inclusivo al milisegundo y sin tolerancia de red | 2 s de tolerancia |
| D12-17 | La "organización" de P-37 es el workspace con `assessments.custom_retention` (Empresas) | Cualquier workspace con más de un miembro |

### Criterios de aceptación

Niveles: U unitario · C contrato · I integración · E E2E · NF no funcional. Los textos visibles van en español latinoamericano neutro con tú (P-41). "FakeClock" = `Clock` de test controlado por el caso.

#### F12.1 — Armar y configurar

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F12-01 | Una presentación con 2 preguntas de quiz | El docente toca "Evaluar" → "Crear evaluación" | Se crea en DRAFT con: modo `SELF_PACED`, escala 1–10 "Proporcional", aprobación 6, 1 decimal, sin límite de tiempo, mezclar preguntas y opciones apagados, entregas tarde apagadas, visibilidad `GRADE_ONLY`, ranking apagado, aviso por email encendido y un `assessmentKey` de 12 caracteres | I, E | `assessment.int › defaults` |
| F12-02 | Una presentación sin preguntas de quiz | Se mira "Evaluar" / se llama a la API | El botón "Crear evaluación" está deshabilitado con el tooltip "Agrega al menos una pregunta de quiz"; la API responde 409 `ASSESSMENT_WITHOUT_QUIZ_QUESTIONS` | I, E | `assessment.int › sin quiz` |
| F12-03 | 8 preguntas de quiz y 3 slides de otro tipo | Se abre Configuración | Muestra "Se incluyen 8 preguntas. 3 diapositivas que no son de quiz no cuentan para la nota"; a ritmo propio las 3 no se muestran al alumno | I, E | `assessment.int › solo quiz` |
| F12-04 | Una Elegir respuesta sin correcta y una Escribir respuesta con 0 aceptadas | Se toca "Programar" | 409 `ASSESSMENT_QUESTION_WITHOUT_ANSWER` con `questionIds` de las dos; la UI lista "Pregunta 3" y "Pregunta 5" con el link "Corregir en el editor" | I, E | `assessment.int › sin respuesta correcta` |
| F12-05 | La calificación | Se guarda escala 1–10 con aprobación 11, o aprobación 0,5, o decimales 3, o escala 0–100 con aprobación 60 | Las tres primeras: 400 `VALIDATION_ERROR` con `issues[].path` (`passingGrade`, `passingGrade`, `decimals`); la última se guarda | U | `contracts › GradingScaleConfig` |
| F12-06 | El panel de una pregunta de quiz en el editor | Se escribe una explicación de 501 caracteres | 400 `VALIDATION_ERROR`; con 500 se guarda; el `CharCounterRing` pasa a `warning` en 450 | U, E | `contracts › QuizConfig explanation` |
| F12-07 | El límite de tiempo | Se guarda 4, 301 o 40 minutos | 4 y 301: 400 `VALIDATION_ERROR`; 40: se guarda. "Sin límite" guarda `null` | U | `contracts › AssessmentSettings` |
| F12-08 | La ventana | Se programa con cierre ≤ apertura, con cierre en el pasado (FakeClock) o con `lateUntil` ≤ cierre | 400 `VALIDATION_ERROR`; para el cierre pasado, el mensaje del campo es "La fecha de cierre ya pasó" | U, I | `assessment-window.spec` |
| F12-09 | Una evaluación válida con apertura futura | Se toca "Programar" | Se copian las preguntas a `assessmentQuestion` (orden, opciones, correctas, aceptadas, `multiCorrectScoring`, explicación), queda SCHEDULED y aparece el aviso "Usa las preguntas del 3 dic, 10:15". Cambiar después la presentación no cambia la evaluación | I | `assessment.int › snapshot` |
| F12-10 | Una evaluación SCHEDULED u OPEN | Se toca "Actualizar preguntas" sin intentos / con 1 intento | Sin intentos: vuelve a copiar y actualiza la fecha del aviso. Con intentos: 409 `RESULTS_LOCK` con `change='questions'` y el botón queda deshabilitado con el tooltip "Ya hay alumnos rindiendo" | I | `assessment.int › actualizar preguntas` |
| F12-11 | Una evaluación con intentos | Se cambia escala, aprobación, decimales o visibilidad / modo, límite de tiempo o mezclar | El primer grupo se guarda y recalcula las notas (F12-65). El segundo: 409 `RESULTS_LOCK` con `change` = el campo | I | `assessment.int › cambios con intentos` |
| F12-12 | La lista de alumnos | Se pegan 34 líneas con 2 emails repetidos (uno en mayúsculas) y 3 inválidos | Quedan 29 chips (`EmailChip`); los 3 inválidos se muestran en error con "3 emails no son válidos" y no se guardan; con 501 emails válidos, 400 `VALIDATION_ERROR` | U, E | `roster.spec`, `roster.e2e` |
| F12-13 | Una presentación | Se crean "Comisión A" y "Comisión B" | Cada una tiene su `assessmentKey`, su ventana, su lista y sus resultados; un intento en A no aparece en B | I | `assessment.int › varias por presentación` |
| F12-14 | Una evaluación en DRAFT o SCHEDULED sin intentos / con intentos | Se toca "Eliminar evaluación" | Sin intentos: `ConfirmDialog` de un paso y se borra. Con intentos: confirmación de dos pasos (escribir el nombre); al confirmar se borran intentos y respuestas. Con retención de organización vigente aplica F12-87 | I, E | `assessment.int › eliminar` |

#### F12.2 — Asignar, ventana y tiempo extra

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F12-15 | Una evaluación SCHEDULED | Se abre "Compartir" | Muestra el link `/e/{assessmentKey}`, el QR y "Copiar link"; al copiar, `Toast` "Link copiado" | E | `assessment-share.e2e` |
| F12-16 | Apertura 5 dic 08:00 ART (FakeClock antes) | Llega la hora y corre el job `assessment.open` | Pasa a OPEN y emite `assessment.status`. Si al programar la apertura ya pasó, queda OPEN al instante y no programa el job. Correr el job dos veces no cambia nada | I (FakeClock) | `assessment-jobs.int › open` |
| F12-17 | Una evaluación OPEN con un alumno en curso | El docente usa "Extender cierre" del 5 al 7 dic | `closesAt` cambia, se cancela el job de cierre viejo y se programa el nuevo; los `deadlineAt` limitados por el cierre se recalculan y el alumno recibe `attempt.deadline.changed` sin recargar | I | `assessment.int › extender cierre` |
| F12-18 | Una evaluación OPEN con 3 intentos en curso | El docente usa "Cerrar ahora" y confirma en dos pasos ("Cerrar ahora" → "Sí, cerrar") | Pasa a CLOSED al instante y los 3 intentos quedan EXPIRED con lo guardado (mismo camino que F12-44) | I, E | `assessment.int › cerrar ahora` |
| F12-19 | Límite de 40 min, un alumno con ×1,5, ventana amplia | Comienza a las 10:00 | `deadlineAt` = 11:00. Con ×1,25: 10:50. Si la ventana cierra 10:30: `deadlineAt` = 10:30 para todos (R12.7), y la pantalla de inicio avisa "Tienes 30 minutos: la evaluación cierra antes de que termine tu tiempo" | U, I | `attempt-deadline.spec` |
| F12-20 | Un intento IN_PROGRESS desde las 10:00, límite 40 min | El docente le da ×2 a las 10:20 | `deadlineAt` pasa a 11:20 (calculado desde `startedAt`), se reprograma `assessment.attempt.expire` y el reloj del alumno salta a 60:00 restantes sin recargar | I | `assessment.int › tiempo extra en curso` |
| F12-21 | Una evaluación sin límite de tiempo o en vivo | Se mira la columna "Tiempo extra" | Está deshabilitada con el tooltip "Esta evaluación no tiene límite de tiempo" o "El tiempo extra solo aplica a ritmo propio" | E | `assessment-monitor.e2e › tiempo extra deshabilitado` |
| F12-22 | Los roles dueño, editar, comentar, ver y un usuario sin acceso × cada endpoint del docente | Se llama | Dueño y editar: 2xx. Comentar y ver: 403 `FORBIDDEN`. Sin acceso: 404 `NOT_FOUND` | I | `assessment-access.int › matriz` |

#### F12.3 — Entrar y rendir a ritmo propio

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F12-23 | Un visitante sin sesión | Abre `/e/{assessmentKey}` | Ve el nombre de la evaluación, el del docente, la ventana en el huso horario del navegador, y "Continuar con Google", "Continuar con Microsoft" y "Continuar con email"; después de ingresar o registrarse vuelve al mismo link (`returnTo`) | E | `assessment-join.e2e › login` |
| F12-24 | Una evaluación SCHEDULED | El alumno con sesión la abre / llama a "Comenzar" por API | Ve "Esta evaluación abre el 5 dic, 08:00 (hora de Madrid)" sin "Comenzar"; la API responde 409 `ASSESSMENT_NOT_OPEN` con `opensAt` | I, E | `attempt.int › antes de abrir` |
| F12-25 | Una evaluación CLOSED sin entregas tarde | Un alumno sin intento la abre / un alumno que entregó la abre | Sin intento: "Esta evaluación ya cerró" y la API responde 410 `ASSESSMENT_CLOSED`. Con intento: ve su estado (F12-38) | I, E | `attempt.int › cerrada` |
| F12-26 | Una lista con `ana@escuela.edu` | Entra `ANA@escuela.edu` verificado / `juan@x.com` / `ana@escuela.edu` sin verificar | Ana verificada: puede comenzar. Juan: 403 `ASSESSMENT_NOT_ENROLLED` "Tu cuenta (juan@x.com) no está en la lista de esta evaluación" con "Usar otra cuenta". Sin verificar: 403 `EMAIL_NOT_VERIFIED` con "Reenviar email de verificación" | I, E | `attempt.int › lista` |
| F12-27 | Una evaluación OPEN de 12 preguntas, 40 min | El alumno mira el inicio y toca "Comenzar" (y otra vez por API) | Ve "12 preguntas · 40 minutos · Un solo intento · Cierra el …"; se crea el intento IN_PROGRESS con `startedAt` del servidor. El segundo POST devuelve 200 con el mismo intento y el mismo `deadlineAt` | I | `attempt.int › comenzar idempotente` |
| F12-28 | "Mezclar preguntas" y "Mezclar opciones" activos, 2 alumnos, generador con semilla fija | Comienzan, recargan y cambian de dispositivo | Cada uno tiene un orden distinto del otro y estable entre recargas y dispositivos (guardado en el intento). Con mezclar apagado, el orden es el de la presentación | U, I | `attempt-order.spec`, `attempt.int › orden estable` |
| F12-29 | Un intento en curso | Se inspeccionan `GET attempt`, los eventos del canal del alumno y el HTML | Ninguno contiene `correct`, `acceptedAnswers`, `explanation`, créditos ni nota | I | `assessment-leak.int › en curso` |
| F12-30 | Una pregunta Elegir respuesta con una correcta / con dos correctas | El alumno elige | Con una: opciones tipo radio. Con dos: casillas con "Elige todas las que correspondan". Cada cambio hace `PUT` y el indicador pasa a "Guardando…" → "Guardado"; puede cambiar la respuesta hasta entregar (R12.9) | I, E | `attempt.e2e › responder y cambiar` |
| F12-31 | Un intento de 12 preguntas | El alumno usa "Anterior", "Siguiente" y el mapa | El encabezado dice "Pregunta k de 12"; el mapa marca respondidas y sin responder; tocar un número lleva a esa pregunta; en la última, "Siguiente" se reemplaza por "Revisar y entregar" | E | `attempt.e2e › navegación` |
| F12-32 | Un intento con 5 respuestas guardadas y 22 min restantes | El alumno recarga o abre el link en otro dispositivo | Retoma el mismo intento en la última pregunta vista, con las 5 respuestas y el reloj calculado desde `deadlineAt` del servidor | E | `attempt.e2e › retomar` |
| F12-33 | Escribir respuesta | Se envían 61 caracteres / solo espacios | 61: 400 `VALIDATION_ERROR` y el campo no deja escribir más de 60. Solo espacios: se guarda como "Sin responder" | U | `contracts › TextAnswerValue` |
| F12-34 | Un intento con límite y el reloj del dispositivo 10 min atrasado | Se mira el reloj y llegan los 5 y el 1 minuto finales | El tiempo restante sale de `deadlineAt − serverNow` (con `serverTimeOffset`), no del reloj local; a los 5 y a 1 minuto aparece el `Toast` "Te quedan 5 minutos" / "Te queda 1 minuto" y se anuncia por `aria-live` | E, I | `attempt-timer.e2e` |
| F12-35 | Un intento con `deadlineAt` 10:40:00.000 (FakeClock) | Llega un `PUT` de respuesta a las 10:40:00.000 / 10:40:00.001 | El primero se guarda; el segundo da 409 `ATTEMPT_TIME_EXPIRED` y la UI muestra "Se terminó tu tiempo. Entregamos las respuestas que guardaste" | I (FakeClock) | `attempt.int › límite inclusivo` |
| F12-36 | El alumno sin conexión 20 s en mitad del intento | Responde 2 preguntas y vuelve la conexión | Aparece `ConnectionBanner` "Reconectando…"; las respuestas quedan en cola local y se envían al reconectar; si llegan después de `deadlineAt`, no cuentan (R12.6) y se avisa "2 respuestas no llegaron a tiempo" | E, I | `attempt.e2e › sin conexión` |
| F12-37 | El mismo intento abierto en dos pestañas | Cada una responde distinto la pregunta 4 | Queda la última que recibió el servidor (`updatedAt`); la otra pestaña la refleja al recibir `attempt.answer.saved` | I | `attempt.int › dos pestañas` |
| F12-38 | Un alumno con intento SUBMITTED o EXPIRED | Vuelve a abrir el link | Ve "Entregaste el 5 dic, 21:14" (o "Se entregó automáticamente el…"), sin "Comenzar"; si las notas están publicadas, ve su resultado (F12-73) | E | `attempt.e2e › ya entregado` |

#### F12.4 — Entregar, cierre automático y entregas tarde

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F12-39 | Un intento con 3 preguntas sin responder | El alumno toca "Entregar" | `ConfirmDialog` "¿Entregar la evaluación?" con "Te quedan 3 preguntas sin responder" y la lista; "Volver a revisar" cierra; "Entregar" pasa a SUBMITTED con `submittedAt` del servidor y muestra "¡Listo! Entregaste la evaluación" | I, E | `attempt.e2e › entregar` |
| F12-40 | Un intento IN_PROGRESS | Llegan dos `POST submit` (doble toque o reintento, con o sin el mismo `Idempotency-Key`) | Los dos responden 200 con el mismo `submittedAt`; hay una sola transición, un solo `AttemptSubmitted` en el outbox y un solo evento al monitor | I | `attempt.int › entregar idempotente` |
| F12-41 | Un intento IN_PROGRESS | El `submit` del alumno y el job de cierre corren a la vez (100 repeticiones con barrera) | En cada corrida hay exactamente una transición (`SELECT … FOR UPDATE` sobre el intento): SUBMITTED si ganó el alumno o EXPIRED si ganó el job; nunca las dos, y las respuestas calificadas son las mismas | I | `attempt-race.int` |
| F12-42 | Un intento con `deadlineAt` 10:40 | Llega la hora y corre `assessment.attempt.expire` (FakeClock) | Pasa a EXPIRED con las respuestas guardadas; el alumno ve "Se terminó tu tiempo. Entregamos las respuestas que guardaste" | I (FakeClock) | `assessment-jobs.int › expire` |
| F12-43 | Un intento ya SUBMITTED | Corre su job de vencimiento | No cambia nada (no-op) y se loguea DEBUG `attempt.expire.skipped` | I | `assessment-jobs.int › expire no-op` |
| F12-44 | Una evaluación OPEN con lista de 30: 20 entregaron, 4 en curso, 6 sin empezar | Corre `assessment.close` en `closesAt` (FakeClock) | Pasa a CLOSED; los 4 quedan EXPIRED; los 6 figuran "No entregó"; correr el job otra vez no cambia nada | I (FakeClock) | `assessment-jobs.int › close` |
| F12-45 | Entregas tarde hasta el 7 dic 23:59 y cierre el 5 dic 23:59 | Un alumno comienza el 6 dic / entrega el 6 dic / intenta comenzar el 8 dic | Comenzar y entregar el 6: aceptados con `late=true` y estado "Tarde". El 8: 410 `ASSESSMENT_CLOSED`. El job de cierre corre en `lateUntil`, no en `closesAt` | I (FakeClock) | `assessment.int › tarde` |
| F12-46 | Sin entregas tarde, cierre 23:59:00.000 | Llega un `submit` a las 23:59:00.000 / 23:59:00.001 | El primero se acepta. El segundo: 410 `ASSESSMENT_CLOSED`; el intento queda EXPIRED por el job con lo guardado y se califica igual | I (FakeClock) | `assessment.int › cierre inclusivo` |
| F12-47 | El docente con huso America/Argentina/Buenos_Aires | Fija el cierre "5 dic 2026, 23:59" | Se guarda `2026-12-06T02:59:00.000Z`. Un alumno con perfil Europe/Madrid ve "6 dic, 03:59 (hora de Madrid)"; uno sin huso en el perfil ve el del navegador; el docente siempre ve "5 dic, 23:59 (hora de Buenos Aires)" | U, E | `assessment-window.spec › husos`, `attempt.e2e › hora local` |
| F12-48 | El dispositivo del alumno con el reloj 1 h adelantado | Mira el inicio y entrega | El estado (abierta o cerrada) y la aceptación los decide el servidor; la UI no muestra "Cerrada" antes de tiempo porque calcula con `serverNow` | I, E | `attempt.int › reloj del cliente` |
| F12-49 | Una evaluación CLOSED sin publicar, con 2 EXPIRED y 3 sin empezar | El docente toca "Reabrir" con cierre nuevo futuro / con cierre pasado / estando PUBLISHED | Futuro: vuelve a OPEN; los 3 pueden comenzar y los 2 EXPIRED siguen cerrados (un intento). Pasado: 400 `VALIDATION_ERROR`. PUBLISHED: 409 `INVALID_ASSESSMENT_TRANSITION` | I | `assessment.int › reabrir` |

#### F12.5 — En vivo

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F12-50 | Una evaluación en modo `LIVE` | El docente toca "Presentar evaluación"; un alumno entra con el código sin sesión | Se crea la sesión con `accountRequired=true`; el alumno es llevado a ingresar y vuelve a la sesión; su nombre es el de la cuenta y el campo no se puede editar | I, E | `live-assessment.e2e › unión con cuenta` |
| F12-51 | Un alumno unido desde el celular | Entra con la misma cuenta desde la computadora | Es el mismo `participant` (unique `sessionId, userId`); la respuesta ya dada sigue y no se duplica; el celular muestra "Seguiste en otro dispositivo" | I | `live-assessment.int › mismo participante` |
| F12-52 | Una evaluación en vivo con lista | Entra una cuenta fuera de la lista | 403 `ASSESSMENT_NOT_ENROLLED`, igual que F12-26 | I | `live-assessment.int › lista` |
| F12-53 | Ranking apagado (por defecto) / encendido | Se presenta una presentación con slides "Ranking del quiz" | Apagado: las slides de ranking se saltean y el celular no muestra puntos. Encendido: igual que la Fase 4. En los dos casos, dos alumnos que aciertan en 2 s y en 28 s sacan la misma nota | U, I | `live-assessment.int › ranking`, `grade.spec › sin latencia` |
| F12-54 | Un alumno que entra en la pregunta 3 de 5 | Termina la evaluación | Las preguntas 1 y 2 figuran "Sin responder" (crédito 0) en Revisión y Reportes, no "Incorrecta" | I | `live-assessment.int › tardío` |
| F12-55 | Una evaluación LIVE | El docente toca "Terminar" | La evaluación pasa a CLOSED; los intentos quedan SUBMITTED con `submittedAt = endedAt`; los celulares muestran "Entregaste la evaluación. Tu docente publicará las notas" | I, E | `live-assessment.int › terminar` |
| F12-56 | Una evaluación en vivo | Una pregunta llega a ANSWERED sin que un alumno responda | Ese alumno tiene "Sin responder" en esa pregunta; el tiempo es el de la Fase 4 sin multiplicador | I | `live-assessment.int › sin respuesta` |

#### F12.6 — Cálculo de la nota

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F12-57 | Elegir respuesta `ALL_OR_NOTHING` con correctas A y C | Se elige {A} / {A, C} / {A, B, C} / nada | Crédito 0 / 1 / 0 / 0 "Sin responder" | U | `credit-policy.spec › todo o nada` |
| F12-58 | Elegir respuesta `PROPORTIONAL` con correctas A, B y C entre A–E | Se elige {A, B} / {A, B, D} / {A, D, E} / {A, B, C} | Crédito 2/3 / 1/3 / 0 (no baja de 0) / 1; el mismo resultado sale a ritmo propio y en vivo | U, I | `credit-policy.spec › proporcional`, `live-assessment.int › proporcional` |
| F12-59 | Escribir respuesta con aceptada "Buenos Aires" | Se responde "buenos aries" / "Rosario" / vacío | Crédito 1 (OSA = 1) / 0 "Incorrecta" / 0 "Sin responder" | U | `credit-policy.spec › texto` |
| F12-60 | Escala 1–10 "Proporcional", 1 decimal, aprobación 6 | 7 de 10 correctas / 2 de 3 / 0 de 8 / 5 de 10 | 70 % → **7,0** Aprobado / 67 % → 6,666… → **6,7** Aprobado / 0 % → **1,0** (piso) Desaprobado / 50 % → **5,0** Desaprobado | U | `grading-scale.spec › proporcional` |
| F12-61 | 20 preguntas con crédito total 11 + 9/10 = 11,9 (59,5 %) | Se calcula con 1, 2 y 0 decimales | 1 decimal: 5,95 → **6,0** Aprobado (se compara la nota redondeada). 2 decimales: **5,95** Desaprobado. 0 decimales: **6** Aprobado. El redondeo es HALF_UP una sola vez, sobre la fracción exacta | U | `grading-scale.spec › redondeo` |
| F12-62 | Escala 1–10 "Lineal", 1 decimal | 70 % / 0 % / 100 % / 2 de 3 | 1 + 9 × 0,7 = **7,3** / **1,0** / **10,0** / 1 + 9 × 2/3 = **7,0** | U | `grading-scale.spec › lineal` |
| F12-63 | Escala 0–100 "Proporcional", aprobación 60, 1 decimal | 2 de 3 / 1 de 3 | **66,7** Aprobado (se muestra 67 %) / **33,3** Desaprobado (33 %) | U | `grading-scale.spec › 0-100` |
| F12-64 | Dos intentos con las mismas respuestas y latencias de 1 s y 29 s | Se califican | Misma nota; la firma de `GradeCalculator.calculate` no recibe latencias ni puntos (test de tipos con `expectTypeOf`) | U | `grade.spec › sin latencia` |
| F12-65 | 25 intentos calificados, 2 con ajuste | El docente cambia la aprobación de 6 a 7 o la conversión a "Lineal" | Se recalculan las 23 notas sin ajuste en una transacción; las 2 ajustadas quedan igual con el aviso de F12-69; los Reportes reflejan el cambio en < 2 s | I | `regrade.int › cambio de escala` |

#### F12.7 — Revisión, ajuste y publicación

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F12-66 | Una Escribir respuesta con aceptada "Buenos Aires" y 4 alumnos que escribieron "Bs As" | El docente abre Revisión y toca "Marcar como correcta" en "Bs As" | La lista muestra cada respuesta distinta normalizada con su cantidad y estado ("Aceptada automáticamente", "No aceptada"); al marcar, los 4 pasan a crédito 1, sus notas se recalculan y la fila dice "Aceptada por ti" | I, E | `review.int › aceptar texto` |
| F12-67 | "buenos aries" aceptada automáticamente por 3 alumnos | El docente toca "Marcar como incorrecta" | Los 3 pasan a crédito 0 y se recalculan; "Restablecer" vuelve a la decisión automática | I | `review.int › rechazar texto` |
| F12-68 | Un alumno con nota 5,0 | El docente usa "Ajustar nota" con 6,0 y motivo "Recuperó en el coloquio" / sin motivo / con 11 | Se guarda el ajuste (quién, cuándo, anterior, nueva, motivo) y la nota muestra la marca "Ajustada" con el motivo en tooltip. Sin motivo (o < 5 caracteres) o fuera de escala: 400 `VALIDATION_ERROR` | I, E | `grade-adjustment.int` |
| F12-69 | Un alumno con nota ajustada a 6,0 y calculada 5,0 | El docente acepta un texto que sube la calculada a 5,5 / toca "Quitar ajuste" | La nota sigue en 6,0 con el aviso "La nota calculada cambió a 5,5". Al quitar el ajuste, la nota pasa a 5,5 y el ajuste queda en el historial con `removedAt` | I | `grade-adjustment.int › sobrevive` |
| F12-70 | Un alumno de la lista que no entregó | El docente lo ajusta a 1,0 con motivo "Ausente" | Se guarda; el estado sigue "No entregó" con nota 1,0 "Ajustada"; sin ajuste, su nota queda vacía (no cuenta en el promedio) | I | `grade-adjustment.int › no entregó` |
| F12-71 | Una evaluación OPEN / CLOSED | Se toca "Publicar notas" | OPEN: el botón está deshabilitado con el tooltip "Podrás publicar cuando cierre la evaluación" y la API responde 409 `ASSESSMENT_NOT_CLOSED`. CLOSED: pasa a PUBLISHED con `publishedAt`; con "Avisar por email", sale un email por alumno con intento por el outbox, en el idioma de su perfil: "Ya está tu nota de {evaluación}" | I, E | `publish.int` |
| F12-72 | Una evaluación CLOSED sin publicar | El alumno abre su resultado o llama a la API | Ve "Entregaste el 5 dic, 21:14" y "Tu docente todavía no publicó las notas"; la respuesta de la API no tiene `grade`, `percentage`, `passed`, créditos ni correctas | I, E | `assessment-leak.int › sin publicar` |
| F12-73 | Notas publicadas con visibilidad `GRADE_ONLY` / `GRADE_AND_ANSWERS` / `FULL` | El alumno abre su resultado | `GRADE_ONLY`: nota, "Aprobado"/"Desaprobado" y porcentaje. `GRADE_AND_ANSWERS`: además sus respuestas con ✓/✗ (icono y texto, no solo color) y "Sin responder". `FULL`: además las correctas y la explicación. La API manda solo los campos de ese nivel (test de fuga por nivel) | I, E | `result-visibility.spec`, `assessment-leak.int › por nivel` |
| F12-74 | Una evaluación PUBLISHED | El docente toca "Ocultar notas" / cambia la visibilidad / ajusta una nota | Ocultar: vuelve a CLOSED y el alumno ve otra vez F12-72. Visibilidad o ajuste: se refleja al instante y el resultado del alumno muestra "Actualizada el 9 dic, 18:02" | I | `publish.int › ocultar y actualizar` |
| F12-75 | Un alumno con 4 evaluaciones | Abre "Mis evaluaciones" | Lista cada una con docente, cierre en su huso y un `Chip` de estado: "Pendiente", "En curso", "Entregada", "Tarde", "No entregada", "Nota publicada: 7,0"; ordenadas por cierre, las abiertas primero; sin evaluaciones: `EmptyState` "Todavía no tienes evaluaciones" | E | `my-assessments.e2e` |

#### F12.8 — Seguimiento, reportes y exportación

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F12-76 | Una evaluación OPEN con lista de 30 | El docente mira Seguimiento mientras los alumnos rinden | Contadores Sin empezar / En curso / Entregado / Tarde (y No entregó después del cierre) con `OdometerNumber`; cada fila con progreso "7 de 12" y tiempo restante; un cambio llega en < 2 s por `assessment.attempt.updated`. Sin lista, no hay "Sin empezar" y aparece "Sin lista: solo ves a quienes comenzaron" | I, E | `assessment-monitor.int`, `assessment-monitor.e2e` |
| F12-77 | Reporte por alumno | Se mira | Columnas: alumno, email, estado, comenzó, entregó, duración, correctas ("8 de 12"), porcentaje, nota, Aprobado, Ajustada; se ordena por nombre o nota y se filtra por estado; las fechas van en el huso del docente | E | `assessment-reports.e2e › por alumno` |
| F12-78 | Una pregunta con 10 entregas: 6 correctas, 1 con crédito 1/2, 2 incorrectas, 1 sin responder | Se mira el reporte por pregunta | "% de acierto" = 6,5 / 10 = **65 %**; "Sin responder: 1"; el distractor más elegido con su conteo; una pregunta con < 35 % lleva la marca "Difícil" | U, I | `question-report.spec` |
| F12-79 | Una lista de 5: notas 9,0 / 7,0 / 6,0 / 4,0 y uno que no entregó | Se mira el reporte de la clase | Promedio **6,5**, mediana **6,5**, aprobados **3 de 4 (75 %)**, entregaron **4 de 5**; histograma de notas con Recharts por franja entera y "Ver como tabla"; el que no entregó no cuenta en el promedio | U, E | `class-report.spec`, `assessment-reports.e2e › clase` |
| F12-80 | Un plan Básico | Se toca "Exportar notas" | 202 con `exportId` y el flujo de la Fase 7 (F7-15). El XLSX trae las hojas "Notas", "Por pregunta" y "Respuestas"; las fechas en el huso del docente con el encabezado "(hora de Buenos Aires)"; la nota como número con sus decimales; tildes correctas | U, I | `assessment-xlsx-model.spec`, `assessment-export.int` |
| F12-81 | Un plan Free | Se toca "Exportar notas" o se llama a la API | 402 `UPGRADE_REQUIRED` con `feature='assessments.export'` y `requiredPlan='BASIC'`; el botón muestra `PaidFeatureBadge` y abre `UpgradeDialog` | I, E | `assessment-export.int › free` |
| F12-82 | Un alumno con sesión | Llama a un endpoint del docente / pide el intento de otro alumno | 404 `NOT_FOUND` en los dos casos (no revela que existen) | I | `assessment-access.int › alumno` |

#### F12.9 — Límites del plan y retención

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F12-83 | Free con `assessments.students_per_assessment` = 30 y 30 alumnos con intento | El alumno 31 toca "Comenzar" / el docente guarda una lista de 31 | 402 `UPGRADE_REQUIRED` con `feature='assessments.students_per_assessment'` y `requiredPlan='BASIC'`. El alumno ve "Esta evaluación llegó al máximo de alumnos de su plan. Avísale a tu docente"; el docente ve un banner con "Mejorar plan". Los 30 que ya empezaron siguen sin cambios | I, E | `assessment-limits.int` |
| F12-84 | Free con una promoción vigente que da ∞ en `assessments.students_per_assessment` (Fase 8.1) | Comienza el alumno 31 | Puede comenzar: el límite sale de `EntitlementPolicy` con la capa de promoción | I | `assessment-limits.int › promoción` |
| F12-85 | Una cuenta individual Free con una evaluación cerrada hace 13 meses y 5 sesiones normales | Corre `anonymize-participants` y se mira Resultados | Los alumnos de la evaluación no se anonimizan; la sesión de la evaluación se ve completa aunque no esté entre las 3 últimas (P-8); en Configuración figura "Las evaluaciones se conservan mientras exista la presentación" | I | `retention.int › excepción individual` |
| F12-86 | Un workspace con `assessments.custom_retention` y 5 años | Corre `assessment.retention` el día del cierre + 5 años / + 5 años − 1 día (FakeClock) | En el plazo: alumnos → "Alumno N" (por orden de comienzo), email vacío, respuestas borradas, notas y agregados intactos. Antes: no toca nada. Correrlo dos veces no renumera | I (FakeClock) | `retention.int › organización` |
| F12-87 | Ese workspace | El Admin guarda 1 año / 11 años / un Miembro intenta cambiarlo / se intenta borrar una presentación con una evaluación dentro del plazo | 1 y 11: 400 `VALIDATION_ERROR`. Miembro: 403 `FORBIDDEN`. Borrar: 409 `ASSESSMENT_RETENTION_ACTIVE` con `retainUntil` y el mensaje "Esta presentación tiene evaluaciones que se conservan hasta el 5 dic 2031" | I | `retention.int › configuración` |

#### F12.10 — Accesibilidad, motion y carga

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F12-88 | El flujo completo del alumno a 320 px y con zoom al 200 % | Se rinde solo con teclado y con lector de pantalla | Se llega a "Entregar" sin mouse; cada pregunta tiene encabezado "Pregunta k de N"; el reloj se anuncia solo a los 5 y a 1 minuto (`aria-live="polite"`), no cada segundo; sin scroll horizontal; axe sin violaciones serias ni críticas en claro y oscuro | E | `attempt.a11y.e2e` |
| F12-89 | Las pantallas de la evaluación | Se cambia de pregunta, se guarda, se entrega y se monitorea | Cambio de pregunta con fade `motion.duration.base`; `ProgressBar` superior con `moderate`/`decelerate`; `AutosaveIndicator` con crossfade `fast`; la entrega con `SubmitConfirmation` (`PopIn` + `FadeInText`); pestañas con `SegmentedTabs`; contadores con `OdometerNumber`. Con `prefers-reduced-motion`, todo pasa a fade ≤ 150 ms (DS-08) y el lint no encuentra duraciones literales (DS-01) | E | `assessment.motion.e2e` |
| F12-90 | 200 alumnos que entregan dentro del mismo minuto y 200 que guardan respuestas | Se mide | 0 entregas perdidas o duplicadas; p95 de `submit` < 300 ms y de `PUT` respuesta < 150 ms; el job de cierre de 200 intentos termina en < 10 s | NF | `load › assessment-submit-200` |

## Patrones de diseño usados

- **State**:
  - `Assessment` (agregado): `DRAFT → SCHEDULED → OPEN → CLOSED ⇄ PUBLISHED`, y `DRAFT → LIVE → CLOSED`. Cada transición es un método (`schedule`, `open`, `close`, `reopen`, `publish`, `unpublish`) que valida el estado y emite su evento de dominio. Una transición inválida lanza `InvalidAssessmentTransition` → 409.
  - `AssessmentAttempt` (agregado): `IN_PROGRESS → SUBMITTED | EXPIRED`. `submit` y `expire` son idempotentes: en un estado final devuelven el mismo resultado sin emitir eventos. Esa es la base de F12-40 a F12-43.
- **Strategy (tres ejes)**:
  - `CreditPolicy` (es la `ScoringPolicy` de la evaluación): `AllOrNothingCredit`, `ProportionalCredit` y `TextCredit`. Reusan el `ChoiceMatcher` y el `TextAnswerMatcher` de la Fase 4 y devuelven un `Fraction` en vez de puntos. `TextCredit` consulta primero las decisiones del docente (`AnswerOverride`).
  - `GradingScale`: `ProportionalWithFloorScale` y `LinearScale`. Las dos reciben `(Fraction p, GradingScaleConfig)` y devuelven un `Grade`. Agregar otra conversión (por ejemplo, por tramos) no toca el resto.
  - `ResultVisibilityPolicy`: `GradeOnlyVisibility`, `GradeAndAnswersVisibility` y `FullVisibility`. Arman el DTO del resultado del alumno **quitando** campos; el test de fuga corre contra las tres.
- **Value Objects**:
  - `Fraction` (numerador y denominador enteros, reducido, sin floats). Los créditos se suman con denominador común (MCM de 1…10 = 2520), así el 59,5 % de F12-61 es exacto.
  - `Grade` (valor en centésimos como entero, escala y decimales, con `isPassing(threshold)`). El redondeo HALF_UP vive solo acá.
  - `GradingScaleConfig` (mín, máx, aprobación, decimales, conversión) con sus invariantes (`mín < aprobación ≤ máx`).
  - `AssessmentWindow` (`opensAt`, `closesAt`, `lateUntil`) con `effectiveClose()` e `isAcceptingAt(now)`.
  - `ExtraTime` (`1 | 1.25 | 1.5 | 2`).
  - `Percentage` (convención del proyecto) para el porcentaje que se muestra.
- **Specification**: `AttemptAcceptancePolicy.canSaveAnswer(attempt, now)` y `canSubmit(attempt, now)`. Junta R12.6 a R12.8 en un solo lugar y la usan los use cases y los jobs.
- **Snapshot**: `AssessmentQuestionSnapshot` copia las preguntas al programar (R12.2). La evaluación nunca lee la presentación viva para calificar.
- **Domain events + Transactional Outbox** (Fase 7): `AttemptSubmitted`, `AttemptExpired`, `AssessmentClosed`, `GradesPublished` y `GradesRecalculated`. `GradesPublished` dispara los emails y va a ser el punto de enganche de LTI.
- **Reutiliza**: `JobScheduler` (Fase 3), `EntitlementPolicy` (8.1), `PresentationAccessPolicy` (9), `DocumentRenderer` + `BlobStorage` (7) y `QuizRound` (4) para el modo en vivo. **No hay puertos nuevos**: todo lo intercambiable ya tiene el suyo.

## Contratos

```ts
export const AssessmentMode = z.enum(['SELF_PACED', 'LIVE'])
export const AssessmentStatus = z.enum(['DRAFT', 'SCHEDULED', 'OPEN', 'LIVE', 'CLOSED', 'PUBLISHED'])
export const AttemptStatus = z.enum(['IN_PROGRESS', 'SUBMITTED', 'EXPIRED'])
export const StudentStatus = z.enum(['NOT_STARTED', 'IN_PROGRESS', 'SUBMITTED', 'LATE', 'NOT_SUBMITTED'])
export const ResultVisibility = z.enum(['GRADE_ONLY', 'GRADE_AND_ANSWERS', 'FULL'])
export const ExtraTime = z.union([z.literal(1), z.literal(1.25), z.literal(1.5), z.literal(2)])

export const GradingScaleConfig = z.object({
  min: z.union([z.literal(0), z.literal(1)]),
  max: z.union([z.literal(10), z.literal(100)]),
  passingGrade: z.number(),
  decimals: z.union([z.literal(0), z.literal(1), z.literal(2)]),
  mapping: z.enum(['PROPORTIONAL_FLOOR', 'LINEAR']),
}).refine(s => s.passingGrade > s.min && s.passingGrade <= s.max, { path: ['passingGrade'] })

export const AssessmentWindow = z.object({
  opensAt: z.string().datetime(),
  closesAt: z.string().datetime(),
  lateUntil: z.string().datetime().nullable(),
}).refine(w => w.closesAt > w.opensAt, { path: ['closesAt'] })
  .refine(w => w.lateUntil === null || w.lateUntil > w.closesAt, { path: ['lateUntil'] })

export const AssessmentSettings = z.object({
  name: z.string().min(1).max(120),
  mode: AssessmentMode,
  window: AssessmentWindow.nullable(),
  timeLimitMinutes: z.number().int().min(5).max(300).nullable(),
  shuffleQuestions: z.boolean(),
  shuffleOptions: z.boolean(),
  grading: GradingScaleConfig,
  resultVisibility: ResultVisibility,
  showLeaderboard: z.boolean(),
  notifyByEmail: z.boolean(),
})

export const QuizConfig = QuizConfigPhase4.extend({ explanation: z.string().max(500).nullable() })

export const RosterRequest = z.object({ emails: z.array(z.string().email().max(254)).max(500) })
export const SetExtraTimeRequest = z.object({ email: z.string().email(), extraTime: ExtraTime })

export const AnswerValue = z.discriminatedUnion('type', [
  z.object({ type: z.literal('SELECT'), choiceIds: z.array(z.string().uuid()).max(10) }),
  z.object({ type: z.literal('TYPE'), text: z.string().max(60) }),
])

export const StudentQuestionDto = z.object({
  id: z.string().uuid(),
  position: z.number().int(),
  type: z.enum(['SELECT', 'TYPE']),
  prompt: z.string(),
  multipleSelection: z.boolean(),
  choices: z.array(z.object({ id: z.string().uuid(), label: z.string() })).optional(),
})

export const AttemptDto = z.object({
  id: z.string().uuid(),
  status: AttemptStatus,
  startedAt: z.string().datetime(),
  deadlineAt: z.string().datetime(),
  submittedAt: z.string().datetime().nullable(),
  late: z.boolean(),
  serverNow: z.string().datetime(),
  questions: z.array(StudentQuestionDto),
  answers: z.record(z.string().uuid(), AnswerValue),
})

export const GradeDto = z.object({ value: z.string(), scaleMax: z.number(), passed: z.boolean(), percentage: z.number().int(), adjusted: z.boolean() })

export const StudentResultDto = z.discriminatedUnion('visibility', [
  z.object({ visibility: z.literal('UNPUBLISHED'), status: StudentStatus, submittedAt: z.string().datetime().nullable() }),
  z.object({ visibility: z.literal('GRADE_ONLY'), status: StudentStatus, submittedAt: z.string().datetime().nullable(), grade: GradeDto.nullable(), updatedAt: z.string().datetime() }),
  z.object({ visibility: z.literal('GRADE_AND_ANSWERS'), status: StudentStatus, submittedAt: z.string().datetime().nullable(), grade: GradeDto.nullable(), updatedAt: z.string().datetime(), answers: z.array(z.object({ questionId: z.string().uuid(), prompt: z.string(), answer: AnswerValue.nullable(), outcome: z.enum(['CORRECT', 'PARTIAL', 'INCORRECT', 'UNANSWERED']) })) }),
  z.object({ visibility: z.literal('FULL'), status: StudentStatus, submittedAt: z.string().datetime().nullable(), grade: GradeDto.nullable(), updatedAt: z.string().datetime(), answers: z.array(z.object({ questionId: z.string().uuid(), prompt: z.string(), answer: AnswerValue.nullable(), outcome: z.enum(['CORRECT', 'PARTIAL', 'INCORRECT', 'UNANSWERED']), correctChoiceIds: z.array(z.string().uuid()).optional(), acceptedAnswers: z.array(z.string()).optional(), explanation: z.string().nullable() })) }),
])

export const TextAnswerReviewRequest = z.object({ decision: z.enum(['ACCEPT', 'REJECT', 'RESET']) })
export const GradeAdjustmentRequest = z.object({ grade: z.number(), reason: z.string().trim().min(5).max(300) })
export const AssessmentRetentionPolicy = z.object({ retentionYears: z.number().int().min(2).max(10) })

export const AssessmentEvents = {
  'assessment.status': z.object({ assessmentId: z.string().uuid(), status: AssessmentStatus, closesAt: z.string().datetime().nullable() }),
  'assessment.attempt.updated': z.object({ assessmentId: z.string().uuid(), userId: z.string().uuid(), status: StudentStatus, answeredCount: z.number().int(), deadlineAt: z.string().datetime().nullable() }),
  'attempt.deadline.changed': z.object({ attemptId: z.string().uuid(), deadlineAt: z.string().datetime(), serverNow: z.string().datetime() }),
  'attempt.answer.saved': z.object({ attemptId: z.string().uuid(), questionId: z.string().uuid(), answer: AnswerValue, updatedAt: z.string().datetime() }),
}
```

Canales: `assessment.{id}.monitor` (docentes con acceso de edición; lo agrega `RealtimeTokenIssuer`) y `assessment.{id}.u.{userId}` (solo el alumno). Ningún evento lleva `correct`, `acceptedAnswers`, créditos ni notas al canal del alumno.

## Backend

Módulo NestJS nuevo `assessments` (`domain` / `application` / `infrastructure` / `interface`), según [[Arquitectura - Monolito modular hexagonal]].

### Schema (migración `0012_assessments`)

```ts
assessment:               id uuid pk, presentationId → presentation, organizationId → organization, assessmentKey varchar(12) unique,
                          name varchar(120), mode varchar(10), status varchar(10), opensAt timestamptz null, closesAt timestamptz null,
                          lateUntil timestamptz null, timeLimitMinutes int null, shuffleQuestions boolean, shuffleOptions boolean,
                          grading jsonb, resultVisibility varchar(20), showLeaderboard boolean, notifyByEmail boolean,
                          liveSessionId → liveSession null, snapshotAt timestamptz null, closedAt null, publishedAt null,
                          createdBy → user, createdAt, updatedAt, version int default 0
                          index(presentationId), index(status, closesAt)
assessmentQuestion:       id uuid pk, assessmentId → assessment (cascade), position int, sourceQuestionId → question null (set null),
                          type varchar(10), prompt text, choices jsonb null, acceptedAnswers jsonb null, multiCorrectScoring varchar(16),
                          explanation varchar(500) null; unique(assessmentId, position)
assessmentRosterEntry:    assessmentId → assessment (cascade), email varchar(254), extraTime numeric(3,2) default 1; pk(assessmentId, email)
assessmentAttempt:        id uuid pk, assessmentId → assessment (cascade), userId → user, participantId → participant null,
                          status varchar(12), startedAt timestamptz, deadlineAt timestamptz, submittedAt null, late boolean default false,
                          extraTime numeric(3,2) default 1, questionOrder jsonb, optionOrder jsonb,
                          creditNumerator int default 0, creditDenominator int default 1, calculatedGradeHundredths int null,
                          lastQuestionId uuid null, anonymizedLabel varchar(20) null, version int default 0
                          unique(assessmentId, userId), index(assessmentId, status), index(status, deadlineAt)
assessmentAnswer:         attemptId → assessmentAttempt (cascade), assessmentQuestionId → assessmentQuestion (cascade), value jsonb,
                          normalizedKey varchar(80) null, creditNumerator int, creditDenominator int, receivedAt timestamptz, updatedAt;
                          pk(attemptId, assessmentQuestionId), index(assessmentQuestionId, normalizedKey)
assessmentAnswerOverride: assessmentId, assessmentQuestionId → assessmentQuestion (cascade), normalizedKey varchar(80), accepted boolean,
                          decidedBy → user, decidedAt; pk(assessmentQuestionId, normalizedKey)
gradeAdjustment:          id uuid pk, assessmentId → assessment (cascade), studentEmail varchar(254), attemptId → assessmentAttempt null,
                          previousGradeHundredths int null, newGradeHundredths int, reason varchar(300), adjustedBy → user, adjustedAt,
                          removedAt null; unique(assessmentId, studentEmail) where removedAt is null
submitIdempotency:        attemptId pk → assessmentAttempt (cascade), key varchar(64), createdAt
assessmentRetentionPolicy: organizationId pk → organization, retentionYears int check (retentionYears between 2 and 10), updatedBy, updatedAt
participant              += userId → user null; unique(sessionId, userId) where userId is not null
liveSession              += accountRequired boolean default false
```

Las notas se guardan en **centésimos enteros** (`calculatedGradeHundredths`), que cubren escalas 0–100 con 2 decimales sin floats. El porcentaje no se guarda: sale del crédito.

### Endpoints

Docente (sesión de Better Auth + `PresentationAccessPolicy`):

| Método | Ruta | Use case |
|---|---|---|
| POST · GET | `/api/presentations/:id/assessments` | `CreateAssessment`, `ListAssessments` |
| GET · PATCH · DELETE | `/api/assessments/:id` | `GetAssessment`, `UpdateAssessmentSettings`, `DeleteAssessment` |
| POST | `/api/assessments/:id/schedule` | `ScheduleAssessment` (valida, toma el snapshot y programa los jobs) |
| POST | `/api/assessments/:id/questions/refresh` | `RefreshAssessmentQuestions` |
| PUT | `/api/assessments/:id/roster` | `ReplaceAssessmentRoster` (`@RequiresFeature` de límite) |
| PUT | `/api/assessments/:id/roster/extra-time` | `SetStudentExtraTime` |
| POST | `/api/assessments/:id/close` · `/reopen` | `CloseAssessmentNow`, `ReopenAssessment` |
| POST | `/api/assessments/:id/live` | `StartLiveAssessment` (crea la `liveSession` con `accountRequired`) |
| GET | `/api/assessments/:id/monitor` | `GetAssessmentMonitor` (snapshot inicial del Seguimiento) |
| GET | `/api/assessments/:id/review/questions/:questionId/answers` | `ListDistinctTextAnswers` |
| PUT | `/api/assessments/:id/review/questions/:questionId/answers/:normalizedKey` | `DecideTextAnswer` (recalcula) |
| PUT · DELETE | `/api/assessments/:id/students/:email/grade-adjustment` | `AdjustStudentGrade`, `RemoveGradeAdjustment` |
| POST | `/api/assessments/:id/publish` · `/unpublish` | `PublishGrades`, `UnpublishGrades` |
| GET | `/api/assessments/:id/reports/students` · `/questions` · `/class` | `GetStudentReport`, `GetQuestionReport`, `GetClassReport` |
| POST | `/api/assessments/:id/exports` | `RequestAssessmentExport` (`@RequiresFeature('assessments.export')`; reusa `export` de la Fase 7 con `format='XLSX'` y `params.kind='ASSESSMENT_GRADES'`) |
| GET · PUT | `/api/organizations/:id/assessment-retention` | `GetRetentionPolicy`, `SetRetentionPolicy` (Admin + `assessments.custom_retention`) |

Alumno (sesión de Better Auth; nunca token de participante):

| Método | Ruta | Use case |
|---|---|---|
| GET | `/api/e/:assessmentKey` | `GetAssessmentLanding` (público: nombre, docente, ventana, modo; sin preguntas) |
| POST | `/api/e/:assessmentKey/attempt` | `StartAttempt` (idempotente; valida estado, lista, email verificado y límite del plan) |
| GET | `/api/e/:assessmentKey/attempt` | `GetMyAttempt` (`AttemptDto`, sin correctas) |
| PUT | `/api/e/:assessmentKey/attempt/answers/:questionId` | `SaveAnswer` |
| POST | `/api/e/:assessmentKey/attempt/submit` | `SubmitAttempt` (header opcional `Idempotency-Key`) |
| GET | `/api/e/:assessmentKey/result` | `GetMyResult` (`StudentResultDto` según `ResultVisibilityPolicy`) |
| GET | `/api/me/assessments` | `ListMyAssessments` |

### Lógica

- **`StartAttempt`**, en una transacción: lee la evaluación `FOR SHARE`, aplica `AttemptAcceptancePolicy`, comprueba la lista contra los emails verificados (`IdentityProvider`) y el límite con `EntitlementPolicy.check(org, 'assessments.students_per_assessment', { current })`. Si ya existe el intento, lo devuelve. Si no, calcula el orden con `IdGenerator` como semilla, calcula `deadlineAt` (R12.7) y programa `assessment.attempt.expire` con `singletonKey = attemptId`.
- **`SaveAnswer`**: `FOR UPDATE` sobre el intento → `canSaveAnswer(now)` → upsert de `assessmentAnswer` con el crédito calculado por `CreditPolicy` → actualiza el crédito acumulado del intento → publica `attempt.answer.saved` y `assessment.attempt.updated`. El crédito se guarda en el servidor pero nunca sale hacia el alumno antes de publicar.
- **`SubmitAttempt` y el job `expire`** usan el mismo método `AssessmentAttempt.finalize(reason, now)` bajo `FOR UPDATE`. El primero que toma el lock transiciona; el otro ve un estado final y devuelve el resultado existente (F12-41). Con `Idempotency-Key`, la clave se guarda en `submitIdempotency`; otra clave distinta sobre un intento ya entregado también devuelve 200 (la entrega es idempotente por intento, no por clave).
- **Recálculo** (`RegradeAssessment`): se dispara al cambiar escala o visibilidad, al decidir un texto o al cambiar la lista. Recorre los intentos en lotes de 500 dentro de una transacción por lote, recalcula `calculatedGradeHundredths` y emite `GradesRecalculated`. Los ajustes no se tocan (R12.12).
- **Modo en vivo**: `StartLiveAssessment` toma el snapshot y crea la sesión con `accountRequired`. `JoinSession` (Fase 1), si `accountRequired`, exige sesión de Better Auth, crea o reutiliza el `participant` por `userId` y crea el intento con `deadlineAt = null → endedAt`. `SubmitResponse` (Fase 4) además escribe `assessmentAnswer` a partir del snapshot. `EndSession` dispara `AssessmentClosed` y finaliza los intentos con `submittedAt = endedAt`.

## Jobs

Todos por `JobScheduler` (pg-boss), idempotentes y con `singletonKey`. Reprogramar = cancelar por `singletonKey` y volver a encolar.

| Job | Cuándo | Qué hace | Idempotencia |
|---|---|---|---|
| `assessment.open` | `opensAt` | SCHEDULED → OPEN y emite `assessment.status` | Si ya no está SCHEDULED, no-op |
| `assessment.close` | cierre efectivo (`lateUntil` o `closesAt`) | Finaliza como EXPIRED cada intento IN_PROGRESS (lotes de 200), pasa a CLOSED, calcula el resumen y emite `AssessmentClosed` | Si ya está CLOSED o PUBLISHED, no-op |
| `assessment.attempt.expire` | `deadlineAt` de cada intento | `finalize('EXPIRED')` | En estado final, no-op (F12-43) |
| `assessment.retention` | Diario, 03:00 UTC | Anonimiza a los alumnos y borra las respuestas de las evaluaciones cuyo `closedAt + retentionYears` ya pasó (R12.17) | Saltea los intentos con `anonymizedLabel` |
| `assessment.grades-published.email` | Consumidor de `GradesPublished` en el outbox | Un email por alumno con intento, en el idioma de su perfil (P-33) | Por `eventId` + `userId` |

**Recuperación**: al arrancar la API, `AssessmentJobReconciler` busca evaluaciones OPEN con el cierre vencido e intentos IN_PROGRESS con `deadlineAt` vencido, y los finaliza. Así, una caída del worker no deja intentos abiertos para siempre.

## Frontend

- **Rutas**:
  - `(app)/app/p/[presentationKey]/assessments/[assessmentId]`, con las pestañas Configuración, Seguimiento, Revisión y Reportes (`SegmentedTabs`);
  - `(join)/e/[assessmentKey]`: inicio, intento y resultado del alumno (PWA, `noindex`);
  - `(app)/app/evaluaciones`: "Mis evaluaciones".
- **Componentes existentes de `packages/ui`**:
  - formulario: `Toggle`, `Select`, `Input`, `Textarea` con `CharCounterRing`, `EmailChip`;
  - diálogos y avisos: `ConfirmDialog` (entregar, cerrar, eliminar), `Dialog` (ajustar nota), `Toast`, `Tooltip`, `ConnectionBanner`;
  - estado y progreso: `ProgressBar`, `AutosaveIndicator`, `OdometerNumber`, `Skeleton`, `EmptyState`, `Badge`;
  - plan: `PaidFeatureBadge`, `UpgradeDialog`;
  - rendir: `ChoiceCard` (radio o casilla), `TypeAnswerInput`, `SubmitConfirmation`, `RevealMarks` (✓/✗ en el resultado);
  - en vivo: `JoinCodeDisplay` y todo el `QuizStage` de la Fase 4.
- **Componentes nuevos de `packages/ui`** (se suman al catálogo del [[Sistema de diseño y biblioteca de componentes]]):
  - `DateTimeRangeField`: apertura, cierre y entregas tarde, con la etiqueta del huso ("hora de Buenos Aires").
  - `AttemptTimer`: mm:ss desde `deadlineAt − serverNow`; pasa a `warning` con 5 minutos o menos y anuncia solo a los 5 y a 1 minuto.
  - `QuestionNavigator`: mapa de preguntas con estado respondida o sin responder, operable con teclado (`role=navigation`, flechas).
  - `GradeBadge`: nota + Aprobado/Desaprobado con icono y texto, más la marca "Ajustada".
  - `StudentStatusChip`: variante de `Chip` para los 5 estados.
  - `DataTable`: TanStack Table v8 con orden, filtro y columnas fijas; la reusa la matriz de participantes de la Fase 7.
  - `GradeDistributionChart`: histograma de notas con Recharts, animado con `motion.duration.chart`, y "Ver como tabla".
  - `TextAnswerReviewList`: respuestas distintas con su conteo, estado y las acciones "Marcar como correcta", "Marcar como incorrecta" y "Restablecer".
- **Hooks**:
  - `useServerClock` (comparte el `serverTimeOffset` de la Fase 4);
  - `useAttemptAutosave` (cola local con reintento y orden por pregunta);
  - `useEntitlement('assessments.export')` y `useEntitlement('assessments.students_per_assessment')`.
- **Textos**: catálogo `assessments.*` en `es` (es-419 con tú, P-41) y `en`. Las fechas se formatean con `Intl.DateTimeFormat` en el huso del perfil (P-47) o, si no hay, en el del navegador.

## Observabilidad

- **Logs INFO**: `assessment.scheduled`, `assessment.opened`, `assessment.closed` (con la causa: job, manual o fin de la sesión en vivo, y los conteos por estado), `assessment.published`, `attempt.started`, `attempt.submitted` y `attempt.expired`, con `assessmentId`, `attemptId` y `userId`. **Nunca** el email ni las respuestas.
- **Logs WARN**:
  - `attempt.answer.rejected_late` (con los ms de atraso);
  - `assessment.job.lag` cuando un cierre corre más de 60 s después de `closesAt`;
  - `assessment.regrade.slow` cuando un recálculo tarda más de 5 s.
- **Métricas**:
  - `tribu.assessment.attempts_in_progress` (gauge);
  - `tribu.assessment.submit_latency_ms` y `tribu.assessment.save_answer_latency_ms` (histogramas);
  - `tribu.assessment.answers_rejected_late` (counter);
  - `tribu.assessment.close_job_lag_seconds` (histograma; alerta si p95 > 60 s);
  - `tribu.assessment.regrade_duration_ms` (histograma);
  - `tribu.assessment.upgrade_required` (counter con `feature`).
- **Auditoría**: `gradeAdjustment` y `assessmentAnswerOverride` guardan quién, cuándo y por qué; la pestaña Revisión muestra ese historial.

## Tests

- **Unitarios**:
  - `CreditPolicy`: los tres casos de F12-57 a F12-59, PROPORTIONAL con 10 correctas y crédito negativo acotado a 0.
  - `GradingScale`: todos los ejemplos de F12-60 a F12-63, más propiedades (con fast-check): la nota es monótona en `p`, siempre queda dentro de `[mín, máx]` y con `p = 1` da `máx`.
  - `Grade`: HALF_UP en los bordes (x,x5 → arriba) con 0, 1 y 2 decimales.
  - `Fraction`: suma con denominadores 1…10 sin pérdida.
  - `AssessmentWindow` y `AttemptAcceptancePolicy`: límite inclusivo, tarde, husos (F12-47).
  - `Assessment` y `AssessmentAttempt`: todas las transiciones válidas e inválidas.
  - `ResultVisibilityPolicy`: un snapshot del DTO por nivel.
- **Integración** (Testcontainers + FakeClock):
  - los jobs de apertura, cierre, vencimiento y retención, con doble ejecución;
  - la carrera entre entrega y cierre (F12-41) con 100 repeticiones y una barrera de `Promise.all`;
  - el test de fuga: inspección del `InMemoryRealtimeGateway` y de todas las respuestas del alumno antes de publicar y por nivel de visibilidad;
  - el recálculo con ajustes;
  - la matriz de permisos (F12-22, F12-82);
  - el límite del plan con promoción (F12-84);
  - la exclusión de evaluaciones en `anonymize-participants` y en el límite de 3 sesiones.
- **E2E** (Playwright, docente y 2 alumnos en contextos separados, uno con huso Europe/Madrid):
  - el docente programa la evaluación con 3 preguntas (una Escribir respuesta);
  - el alumno A entrega con 2 correctas y el alumno B se queda sin tiempo;
  - el docente acepta "Bs As", publica con `FULL` y cada alumno ve su nota y sus respuestas;
  - otro E2E en vivo con ranking apagado.
- **Carga**: `load › assessment-submit-200` (F12-90) con un script de k6 que comienza, guarda 12 respuestas y entrega por alumno.

## Fuera de alcance

- **LTI 1.3** y la devolución de notas al LMS (fase siguiente, P-36); Google Classroom y Microsoft Teams.
- Libro de calificaciones con varias evaluaciones, ponderación entre evaluaciones y promedio de curso.
- **Ponderación por pregunta** (todas pesan lo mismo) y puntos libres por pregunta.
- Banco de preguntas, "N al azar del banco" y varios intentos con método (más alta, promedio, última).
- Respuesta abierta larga con rúbrica y otros tipos de slide como preguntas calificables.
- Penalidad automática por entrega tarde y prórroga de fecha por alumno (solo hay tiempo extra).
- Antitrampa: detección de salida de pestaña, pantalla completa, bloqueo del navegador y proctoring con cámara o micrófono.
- Explicaciones o aceptación de respuestas generadas con IA (se engancha con la Fase 11 más adelante).
- Certificados.

## Verificación

- [ ] Rendir la evaluación E2E en un celular real con 3G simulado, cortando la conexión 30 s a mitad del intento.
- [ ] Cambiar el huso del sistema del celular del alumno y el reloj 1 h adelante: la ventana y el reloj tienen que seguir al servidor.
- [ ] Revisar en las DevTools (red y WebSocket) que, antes de publicar, ninguna respuesta trae correctas, créditos ni notas.
- [ ] Abrir el XLSX en Excel y en LibreOffice: fechas en el huso del docente y notas numéricas con sus decimales.
- [ ] Recorrer el flujo del alumno con VoiceOver (iOS) y TalkBack (Android).
- [ ] Contrastar los ejemplos de nota de F12-60 a F12-63 con los 5 docentes de las entrevistas (P-40) y ajustar D12-1, D12-2 y D12-6 antes de implementar.

## Códigos de error nuevos

Se agregan al registro central de `ErrorCode` del [[Plan de implementación - Tribu MVP]]. Los mensajes van con tú (P-41).

| Código | HTTP | Mensaje (es) | Mensaje (en) | Detalle |
|---|---|---|---|---|
| `ASSESSMENT_WITHOUT_QUIZ_QUESTIONS` | 409 | Agrega al menos una pregunta de quiz | Add at least one quiz question |  |
| `ASSESSMENT_QUESTION_WITHOUT_ANSWER` | 409 | Hay preguntas sin respuesta correcta | Some questions have no correct answer | Con `questionIds` |
| `ASSESSMENT_NOT_OPEN` | 409 | Esta evaluación todavía no abrió | This assessment isn't open yet | Con `opensAt` |
| `ASSESSMENT_NOT_CLOSED` | 409 | Podrás publicar las notas cuando cierre la evaluación | You can publish grades once the assessment closes |  |
| `INVALID_ASSESSMENT_TRANSITION` | 409 | Esa acción no corresponde al estado de la evaluación | That action isn't valid for this assessment's state |  |
| `ATTEMPT_TIME_EXPIRED` | 409 | Se terminó tu tiempo | Your time is up | Con `deadlineAt` |
| `ATTEMPT_ALREADY_SUBMITTED` | 409 | Ya entregaste esta evaluación | You already submitted this assessment | Al guardar una respuesta después de entregar; `submit` repetido responde 200 |
| `ASSESSMENT_RETENTION_ACTIVE` | 409 | Esta presentación tiene evaluaciones que se deben conservar | This presentation has assessments that must be kept | Con `retainUntil` |
| `ASSESSMENT_NOT_ENROLLED` | 403 | Tu cuenta no está en la lista de esta evaluación | Your account isn't on this assessment's list | Con `email` de la cuenta actual |
| `EMAIL_NOT_VERIFIED` | 403 | Verifica tu email para continuar | Verify your email to continue |  |
| `ASSESSMENT_CLOSED` | 410 | Esta evaluación ya cerró | This assessment is closed |  |

El límite de alumnos y la exportación usan el `UPGRADE_REQUIRED` (402) existente, siempre con `feature` y `requiredPlan`. Los cambios bloqueados por intentos usan el `RESULTS_LOCK` existente, con `change`.

## Cambios a otros documentos

**[[Spec - Grilla de planes, promociones y beneficios]]** — grupo nuevo **Evaluaciones** en el catálogo, con su migración de seed ✅ aplicado 27-nov:

| Grupo | Feature key | Tipo | Free | Básico | Pro | Empresas |
|---|---|---|---|---|---|---|
| **Evaluaciones** | `assessments.students_per_assessment` | LIMIT | 30 | ∞ | ∞ | ∞ |
| | `assessments.export` (XLSX de notas, P-38) | BOOLEAN | – | ✓ | ✓ | ✓ |
| | `assessments.custom_retention` (retención por organización, P-37) | BOOLEAN | – | – | – | ✓ |

`assessments.custom_retention` deja a `results.custom_retention` *(futuro)* como la retención general de resultados; si Gabriel prefiere una sola feature, se unifican. ✅ aplicado 27-nov (nota en la grilla)

**[[Spec - Quiz competitivo]]** (Fase 4):
- F4.1 y `QuizConfig`: campo "Explicación (opcional)" (`explanation`, hasta 500 caracteres) en Elegir respuesta y Escribir respuesta. ✅ aplicado 27-nov
- F4.4 / F4-33: en una sesión con `accountRequired` (evaluación en vivo), las preguntas anteriores a la llegada quedan "Sin responder", no 0 puntos de incorrecta. ✅ aplicado 27-nov
- Reglas: aclarar que "una sola respuesta por pregunta" (F4-13) aplica al modo en vivo; a ritmo propio rige R12.9. ✅ aplicado 27-nov
- Lobby (F4-09): con `accountRequired`, el nombre es el de la cuenta y no se pide avatar obligatorio. ✅ aplicado 27-nov
- `SubmitResponse`: si la sesión pertenece a una evaluación, también escribe `assessmentAnswer`. ✅ aplicado 27-nov

**[[Spec - Sesión en vivo y unión por código]]** (Fase 1): `participant.userId` y `liveSession.accountRequired`; la unión con `accountRequired` redirige a ingresar y vuelve a la sesión (lo referencia F12-50). ✅ aplicado 27-nov

**[[Spec - Resultados, historial y exportación]]** (Fase 7):
- F7-31: `anonymize-participants` excluye las sesiones vinculadas a una evaluación (R12.17). ✅ aplicado 27-nov
- El límite `results.history_sessions` (P-8) no cuenta ni oculta sesiones de evaluaciones. ✅ aplicado 27-nov
- La página de Resultados muestra "Ver evaluación" en las sesiones vinculadas. ✅ aplicado 27-nov (F7-45)
- `export.params.kind` suma `ASSESSMENT_GRADES`. ✅ aplicado 27-nov
- La matriz de participantes pasa a usar `DataTable`. ✅ aplicado 27-nov

**[[Sistema de diseño y biblioteca de componentes]]**: agregar `DateTimeRangeField`, `AttemptTimer`, `QuestionNavigator`, `GradeBadge`, `StudentStatusChip`, `DataTable`, `GradeDistributionChart` y `TextAnswerReviewList` al catálogo, con su motion y su accesibilidad. ✅ aplicado 27-nov

**[[Plan de implementación - Tribu MVP]]**:
- Fila en la tabla de fases: `| 12 | [[Spec - Evaluaciones]] | Evaluaciones en vivo y a ritmo propio con fecha límite, alumnos con cuenta, nota en escala configurable, revisión y ajuste, publicación con visibilidad configurable, reportes y XLSX de notas | 4, 7, 8.1, 9 |`.
- Fila en la tabla de criterios: `| 12 · Evaluaciones | 90 | F12-01 a F12-90 |`; total de 737 a **827**.
- Prefijos: agregar `F12-{nn}` y las decisiones `D12-{n}`.
- Registro de `ErrorCode`: los 11 códigos de la sección anterior.
- Catálogo de eventos: `assessment.status`, `assessment.attempt.updated`, `attempt.deadline.changed` y `attempt.answer.saved`.
- "Fuera del MVP": quitar "modo encuesta asincrónica" en lo que respecta al quiz (el quiz a ritmo propio entra con la Fase 12) y aclarar que "integración con LMS" llega en la fase siguiente (P-36).

**[[Indice]]**:
- Fila en "Estado por fase": `| [[Spec - Evaluaciones\|Fase 12 · Evaluaciones]] | 📋 |`.
- Cuando Gabriel valide las decisiones D12-1 a D12-17, registrarlas como P-56 en adelante.
- Anotar que las entrevistas de P-40 pueden ajustar D12-1, D12-2, D12-6 y D12-8.
