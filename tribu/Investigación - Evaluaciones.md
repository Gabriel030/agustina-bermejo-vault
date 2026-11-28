---
proyecto: tribu
tipo: investigación
estado: vigente (27-nov-2026)
---

# Investigación — Evaluaciones

Índice: [[Indice]] · Relevamiento: [[Relevamiento - Productos, soluciones e integraciones]] · Quiz actual: [[Spec - Quiz competitivo]] · Resultados: [[Spec - Resultados, historial y exportación]]

Objetivo: juntar lo necesario para escribir la spec de la solución "Evaluaciones" (formativa y sumativa) con criterios de aceptación. Este documento **no** tiene criterios todavía.

Convención: lo marcado **Observado** sale de una fuente citada; lo marcado **Recomendación** es opinión para Tribu.

---

## 1. Criterios de investigación

| # | Pregunta que guió la investigación | Cómo se respondió |
|---|---|---|
| C1 | ¿Qué promete y qué hace de verdad la página "Evaluaciones" de la referencia? | Página pública leída con Chrome (`/education/assessments`; la URL `es-ES/solutions/...` da 404) |
| C2 | ¿Cómo convierte la referencia un quiz en una **nota**? | Centro de ayuda: "Grade syncing options for LMS sessions", "LMS integrations FAQ" |
| C3 | ¿Se puede evaluar **a ritmo propio** (tarea con fecha límite)? | Centro de ayuda: "Survey mode" y guía de escenarios de Canvas |
| C4 | ¿Cómo se identifica al alumno (anónimo vs. nominal vs. verificado)? | Centro de ayuda: "Choosing participant identity settings", "The results page" |
| C5 | ¿Qué reportes y exportaciones hay por alumno y por pregunta? | Centro de ayuda: "The results page", "Export results to Excel" |
| C6 | ¿Qué hacen los competidores en tipos de pregunta, modos, calificación, feedback, bancos, intentos, antitrampa, reportes, exportación y accesibilidad? | Ayudas oficiales de Kahoot, Wayground, Microsoft, Google, Moodle, Blooket, Gimkit; foro de Slido; guías de terceros para Socrative |
| C7 | ¿Qué es lo **mínimo** de LTI 1.3 para pasar notas y asistencia? | Especificación IMS LTI AGS 2.0 + FAQ LMS de la referencia |
| C8 | ¿Qué escala y umbral de aprobación esperan docentes de Argentina? | Normativa provincial (Santa Fe) y reglamento universitario (UNCuyo) |
| C9 | ¿Qué le falta a la Fase 4 para servir como evaluación? | Cruce de C1–C8 contra los flujos y reglas de [[Spec - Quiz competitivo]] y [[Spec - Resultados, historial y exportación]] |

Fuera de alcance: precios de competidores, proctoring con cámara, corrección con IA.

---

## 2. Qué hace la referencia

### 2.1 La página de la solución (Observado)

Fuente: https://www.mentimeter.com/education/assessments

- Es una página de marketing **liviana**: 4 beneficios (reflexión, comprensión, conocimiento, feedback), 3 usos (formativa con abiertas y escalas; pop quiz con leaderboard; pin en imagen / adivinar el número para "bajo riesgo"), 4 plantillas y FAQ.
- No hay ninguna función exclusiva de "evaluación": todo es el quiz de siempre + preguntas comunes. El mensaje es "evaluar sin estrés" y destaca el **anonimato** como valor.
- El cierre promete "seguir el progreso de los alumnos", pero la página no muestra cómo.

### 2.2 Lo que hay debajo (Observado, centro de ayuda)

**Calificación solo vía LMS** (Enterprise):
- Tres tipos de nota sincronizable, **uno por sesión**: *Asistencia* (respondió al menos una pregunta → presente; si no, 0), *Participación* (% de slides interactivas respondidas) y *Precisión del quiz* (correctas ÷ preguntas de quiz; 4 de 5 = 80 %; **la velocidad no cuenta**). Solo cuentan Select Answer y Type Answer.
- La sincronización es **manual** (botón "Sync to LMS" en Resultados), se puede repetir y **pisa** la nota anterior, incluso si el docente la editó en el LMS. Hay un reporte de cada sincronización.
- Solo se sincroniza la **sesión actual**, no sesiones pasadas.
- Requiere que el alumno entre **desde el LMS y logueado**; con Menti anónimo no hay notas.
- LTI 1.3 Advantage, soportado oficialmente en Canvas, Moodle, Blackboard y Brightspace. En Canvas hay tres ubicaciones (link, tarea, menú de módulo); en Moodle una (actividad/recurso).
- Privacidad: el admin del LMS decide si manda nombre/email; si no, la referencia guarda un id opaco y el LMS lo resuelve al recibir la nota.
- Problema conocido: cookies de terceros bloqueadas dentro del iframe del LMS; recomiendan abrir en pestaña nueva.

**Ritmo propio**:
- "Survey mode" = cada participante avanza solo, sin límite de tiempo, se cierra a mano.
- **Los slides de quiz no funcionan en Survey mode** ("requieren responder en vivo al mismo tiempo"). Es decir: la referencia **no tiene quiz asincrónico con corrección**; para tarea con fecha en Canvas usa Survey + nota de *Participación*.

**Identidad del participante** (tres interruptores):
- Nombre obligatorio · nombres visibles para el resto · login obligatorio (SSO, solo Enterprise).
- Para educación recomienda: formativa = login sí / nombre no (verificado pero anónimo); seguimiento individual = login sí / nombre sí / visible no.

**Resultados**:
- Pestañas Resumen (con "% de respuestas correctas del quiz"), Preguntas (N/M respondieron, % correctas) y Participantes (fila por alumno, columna por pregunta, % de engagement).
- Excel (Basic+) con hojas *Participants* y *By Question*. **No trae columna de nota ni de puntaje total**.
- Opción Enterprise "exportación limitada": sin Excel si la sesión tuvo < 10 participantes.

Cita textual única: el FAQ aclara que en "precisión del quiz" se cuentan solo las correctas, *"answering speed is not taken into account"*.

---

## 3. Comparativa de competidores

Leyenda: ✓ sí · ~ parcial o con condiciones · ✗ no · ? no verificado.

| Dimensión | Referencia | Kahoot | Wayground (ex Quizizz) | Socrative | Slido | Google Forms | MS Forms | Moodle Quiz | Blooket / Gimkit |
|---|---|---|---|---|---|---|---|---|---|
| En vivo | ✓ | ✓ | ✓ | ✓ (teacher-paced, Space Race) | ✓ | ✗ | ✗ | ✗ | ✓ |
| Asincrónico con fecha límite | ✗ en quiz (solo Survey sin corrección) | ✓ "Assign", hasta 28 días | ✓ Práctica / Precisión / **Examen** | ✓ student-paced | ✗ | ✓ | ✓ | ✓ apertura, cierre, vencimiento | ✓ homework (~ pago) |
| Nota ≠ puntaje de juego | ~ precisión % solo al LMS | ~ % de correctas en reporte | ✓ precisión % | ✓ % | ✗ ranking por correctas + velocidad | ✓ puntos por pregunta | ✓ puntos por pregunta | ✓ puntos, ponderación, nota máxima | ~ objetivos de juego |
| Crédito parcial | ✗ | ✗ | ? | ? | ✗ | ~ manual | ~ manual (multi-respuesta todo o nada) | ✓ por opción | ✗ |
| Abierta corregida a mano | ✗ | ✗ | ✓ | ✓ | ✗ | ✓ | ✓ | ✓ ensayo | ✗ |
| Feedback / explicación por pregunta | ✗ | ~ | ✓ (incluye explicación con IA) | ✓ | ✗ | ✓ | ✓ | ✓ | ✗ |
| Banco y preguntas aleatorias | ✗ | ✗ | ~ "rotating question set" | ✗ | ✗ | ✗ | ✗ | ✓ banco + random | ✗ |
| Orden aleatorio | ✗ | ✓ respuestas | ✓ preguntas y respuestas | ✓ | ? | ✓ | ✓ | ✓ | ? |
| Intentos | 1 | 1 por asignación | ✓ configurable | 1 | 1 | ~ "limitar a 1" | ~ | ✓ N, con método (más alta, promedio, primera) | Gimkit cuenta solo el 1.º |
| Antitrampa | login SSO | quitar jugadores | ✓ monitor antitrampa | ? | ~ auth | ✓ locked mode (Chromebook gestionado) | ~ | ✓ Safe Exam Browser, IP, contraseña | ✗ |
| Tiempo extra / adecuaciones | ✗ | ~ sin timer | ✓ por alumno, reutilizable | ? | ✗ | ✗ (sin timer) | ✗ | ✓ overrides por usuario/grupo | ✗ |
| Reporte por alumno | ✓ | ✓ "necesitan ayuda" | ✓ | ✓ | ✓ export | ✓ | ✓ | ✓ | ✓ |
| Reporte por pregunta | ✓ % correctas | ✓ "difíciles" (< 35 %) | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ análisis de ítem | ✓ |
| Exportación | XLSX (Basic+) | XLSX | ✓ | XLSX / Drive | pago | Sheets | Excel | CSV / XLSX / ODS | ~ pago |
| Devolución de notas a LMS | LTI 1.3 Enterprise | Google Classroom (add-on) | ✓ (Classroom, Canvas, Schoology) | ? | ✗ | Classroom (import) | Teams Assignments | es el LMS | ✗ |
| Identificación del alumno | anónimo por defecto; SSO Enterprise | nickname o cuenta | cuenta / clase | nombre | ID aleatorio + nombre opcional | cuenta Google | cuenta M365 | cuenta | cuenta / nickname |

Notas de confianza:
- Socrative y Slido se verificaron con guías de terceros y foros; tómese como aproximado.
- Las celdas de LMS de Wayground provienen de conocimiento general del producto, no de una página leída hoy (marcar "?" si se exige verificación).

**Patrones que se repiten (Observado)**:
1. Todos los que sirven para evaluar **separan juego de nota**: la velocidad da puntos para el ranking, pero la nota es % de correctas.
2. El asincrónico con fecha límite es estándar (Kahoot, Wayground, Socrative, Forms, Moodle). La referencia es la excepción.
3. Wayground es el que más se parece a lo que pide una evaluación seria sin dejar de ser juego: **tres modos** (Práctica, Precisión, Examen), adecuaciones por alumno guardadas y monitor antitrampa.
4. "Publicar notas" es un paso explícito (Forms: "Post scores"; Classroom: "Import grades"); el alumno no ve la nota hasta que el docente la libera.

---

## 4. LTI 1.3 — mínimo viable para notas y asistencia

Fuentes: IMS LTI 1.3 Core, LTI Advantage (AGS 2.0, NRPS 2.0, Deep Linking 2.0) y el FAQ de la referencia.

### 4.1 Piezas

| Pieza | Para qué | ¿MVP? |
|---|---|---|
| **LTI 1.3 Core** (OIDC login + `id_token` JWT firmado, JWKS de ambos lados, registro de la plataforma: issuer, client_id, deployment_id, URLs de auth y JWKS) | Lanzar Tribu desde el LMS con el alumno ya identificado (`sub`, rol, curso, resource link) | **Sí** |
| **AGS — Assignment and Grade Services** | Devolver la nota al libro de calificaciones | **Sí** (solo `score` + `lineitem`) |
| **Deep Linking 2.0** | El docente elige desde el LMS qué presentación de Tribu agregar y crea la columna en el libro | Sí, recomendado: sin él, el admin pega links a mano |
| **NRPS — Names and Role Provisioning** | Traer la lista de inscriptos (para marcar ausentes con 0 / "no entregó") | Después |
| Registro dinámico (Dynamic Registration) | Que el admin del LMS registre Tribu pegando una URL | Después (Moodle y Canvas lo soportan, ahorra soporte) |

### 4.2 Flujo mínimo para pasar una nota

1. El docente, en el LMS, agrega "Tribu" a una tarea → **Deep Linking**: Tribu devuelve un `ltiResourceLink` con `lineItem { scoreMaximum: 10, label }`; el LMS crea la columna.
2. El alumno abre la tarea → lanzamiento LTI. Tribu recibe en el `id_token` el claim `https://purl.imsglobal.org/spec/lti-ags/claim/endpoint` con la URL `lineitem` de esa columna. Tribu vincula `sub` del LMS ↔ participante de la sesión.
3. Al publicar notas, Tribu pide un token OAuth2 (client credentials con JWT firmado) con el scope `https://purl.imsglobal.org/spec/lti-ags/scope/score` y hace `POST {lineitem}/scores` con `userId`, `scoreGiven`, `scoreMaximum`, `activityProgress` (`Completed`/`Submitted`), `gradingProgress` (`FullyGraded` o `PendingManual` si hay abiertas sin corregir), `timestamp` y `comment` opcional.
4. Re-publicar manda un `timestamp` posterior y el LMS reemplaza el valor. (Así funciona el "pisa la nota" de la referencia.)

### 4.3 Asistencia

LTI no tiene un servicio de asistencia. La referencia lo resuelve como **otra columna de nota** (1 = presente, 0 = ausente). Para Tribu alcanza lo mismo: columna "Asistencia" con `scoreMaximum: 1`. Con NRPS se puede además marcar **ausentes** (inscriptos que nunca abrieron).

### 4.4 Moodle y Canvas

- **Moodle** (≥ 3.10 soporta LTI 1.3 Advantage; 4.x trae Dynamic Registration): una sola ubicación (actividad "Herramienta externa"); el admin define si comparte nombre y email.
- **Canvas**: se registra con "Developer Key" LTI y JSON de configuración; ubicaciones de link, tarea y menú de módulo. Puede mandar id anonimizado.
- Ambos exigen que el iframe funcione sin cookies de terceros → **la sesión del participante tiene que viajar en el token, no en cookie**, o abrir en pestaña nueva (lección observada en la referencia).

### 4.5 Mínimo absoluto

Core + AGS(score) + Deep Linking, certificado en **Moodle** primero (el LMS más usado en universidades e institutos de Argentina) y Canvas después. NRPS y Dynamic Registration en una segunda vuelta.

---

## 5. Escala de notas en Argentina (Observado + límites)

- **Secundaria**: escala numérica **1 a 10**; la aprobación más común es **6** (reglamento de Santa Fe). Algunas jurisdicciones o modalidades usan 7.
- **Universidad**: depende de cada casa de estudios. Ejemplo verificado: UNCuyo aprueba exámenes con **7**. El 4 como aprobación aparece en otras universidades (ej. promoción/aprobación en varias facultades de la UBA usan 4), pero **no lo verifiqué con una fuente oficial hoy**.
- Conclusión: el umbral **no se puede fijar**; tiene que ser configurable por evaluación (o por institución/organización).
- No encontré estudios sobre preferencias de docentes de LatAm respecto de herramientas tipo quiz; queda como hueco (proponer entrevistas).

---

## 6. Brechas respecto de lo que Tribu ya especificó (Fase 4 y Fase 7)

| # | Brecha | Dónde está hoy | Por qué importa para evaluar |
|---|---|---|---|
| B1 | **El puntaje es por velocidad** (`1000 − 500·t/T`) y no existe "nota" | Fase 4, reglas | Un alumno que sabe pero lee lento saca menos. Toda la competencia separa puntos de juego de nota |
| B2 | **No hay modo asincrónico**: todo es en vivo, el presentador avanza | Fase 4, F4.2 | Tarea con fecha límite es el caso de uso más pedido; y la referencia **no lo tiene en quiz** (oportunidad) |
| B3 | **Identidad débil**: nickname libre + avatar; "Pedir nombre" opcional | Fase 3 R3.9, Fase 7 F7-10 | Sin identidad estable no hay nota por alumno ni se puede unir con una lista de curso |
| B4 | Llegar tarde = **0 puntos** en las preguntas anteriores | Fase 4, F4.4 | En evaluación debería quedar "no respondió" y poder distinguirse de "respondió mal" |
| B5 | **Una sola respuesta, sin crédito parcial** en varias correctas (todo o nada) | Fase 4, reglas | Docentes esperan crédito parcial o al menos poder elegir |
| B6 | **Contradicción interna**: la regla dice "elegir exactamente las correctas" y F4-54 dice "acierta quien elige cualquiera de ellas (o todas, según la config)" | Fase 4, reglas vs. F4-54 | Hay que resolverlo antes de la spec de evaluaciones |
| B7 | Escribir respuesta: comparación automática tolerante, **sin corrección manual** del docente | Fase 4, reglas | Falsos negativos ("Bs As" vs "Buenos Aires") sin forma de arreglarlos |
| B8 | **Sin feedback/explicación** por pregunta | Fase 4 | Base de la evaluación formativa |
| B9 | Sin banco de preguntas, aleatorización ni intentos | Fase 4 | Antitrampa básico en modo asincrónico |
| B10 | Sin **tiempo extra** por alumno (accesibilidad) | Fase 4 | Requisito de inclusión; Wayground y Moodle lo tienen |
| B11 | Resultados sin columna de **nota/precisión** ni **libro de calificaciones** entre sesiones | Fase 7 F7.1/F7.2; Fase 4 deja el "ranking acumulado" a la Fase 7 | El docente necesita una planilla alumno × evaluación |
| B12 | **Anonimización a los 12 meses** (P-13) y **Free ve solo 3 sesiones** (P-8) | Fase 7 F7.5, Índice P-8 | Las notas son registros que el docente/institución necesita conservar; chocan con ambas reglas |
| B13 | Sin LTI ni ninguna integración LMS | Relevamiento §4 la marca como Enterprise | Sin LMS no hay devolución de notas |
| B14 | El servidor ya mide `t` y no manda `correct` antes de revelar (bien) | Fase 4 | Es una base sólida: el mismo motor sirve para el modo asincrónico |

---

## 7. Propuesta de alcance para la fase "Evaluaciones"

Todo lo de esta sección es **Recomendación**, salvo donde se cita un dato.

### 7.1 Idea central

"Evaluación" no es un tipo de slide nuevo: es un **modo de la presentación de quiz** que cambia tres cosas: **cómo se identifica** al participante, **cómo se calcula** el resultado (nota, no puntos) y **cuándo se puede responder** (en vivo o con ventana de fechas). Reutiliza los tipos Elegir respuesta y Escribir respuesta de la Fase 4.

### 7.2 MVP

1. **Modo Evaluación** en la presentación (interruptor). Al activarlo:
   - **nombre obligatorio** y, si el docente lo pide, **lista cerrada** de alumnos (pega/importa nombres o emails) → el alumno elige su nombre o entra con link personal;
   - la nota es **% de correctas** convertido a **escala configurable** (por defecto 1–10, aprobación 6, redondeo configurable); los puntos por velocidad siguen solo para el ranking en vivo, si se quiere.
2. **Dos maneras de rendir**:
   - **En vivo** (lo de la Fase 4, con ranking opcional);
   - **A ritmo propio con fecha límite**: link + QR, ventana desde/hasta, temporizador opcional por pregunta o total, 1 intento, cierre automático. (Es lo que la referencia no tiene.)
3. **Orden aleatorio** de preguntas y de opciones (por alumno) en ritmo propio.
4. **Feedback por pregunta**: texto de explicación opcional que el alumno ve **cuando el docente publica**.
5. **Crédito parcial configurable** en varias correctas (todo o nada / proporcional con penalidad por incorrecta, sin bajar de 0). Resuelve B6.
6. **Revisión del docente**: puede marcar como correcta una respuesta de Escribir respuesta (aplica a todos los que escribieron lo mismo) y ajustar la nota de un alumno con motivo.
7. **Tiempo extra por alumno** (×1,5 / ×2) en ritmo propio.
8. **Publicar notas**: paso explícito; antes, el alumno solo ve "Entregado". Después ve su nota, sus respuestas y el feedback (si el docente lo habilita).
9. **Reportes**: por alumno (nota, aciertos, tiempo, estado: entregado / en curso / no entregó / tarde), por pregunta (% de correctas, distractores más elegidos, marca "difícil" si < 35 % como Kahoot) y por clase (promedio, distribución, aprobados).
10. **Exportar** XLSX con hoja de notas (alumno, nota, aprobado, % correctas, entregado a las) además de lo de Fase 7.
11. **Retención**: las sesiones en modo Evaluación quedan **fuera** de la anonimización a 12 meses y del límite de 3 sesiones de Free (o se define otra regla; ver preguntas).

### 7.3 Después (en orden sugerido)

1. **LTI 1.3** (Core + AGS + Deep Linking) con Moodle primero; columna de nota y de asistencia. Luego NRPS y Canvas.
2. **Libro de calificaciones** de un curso: varias evaluaciones, ponderación, promedio.
3. **Banco de preguntas** con etiquetas y "N preguntas al azar del banco".
4. **Varios intentos** con método (más alta / promedio / última) y modo "Práctica" con reintento hasta dominar (tipo Precisión de Wayground).
5. **Respuesta abierta larga** corregida a mano con rúbrica.
6. **Antitrampa**: detectar salida de pestaña (aviso al docente, no bloqueo), pantalla completa sugerida.
7. Devolución a Google Classroom y Microsoft Teams.
8. IA: explicación automática por pregunta y sugerencias de aceptadas en Escribir respuesta (enganche con Fase 11).

### 7.4 Explícitamente fuera

Proctoring con cámara o micrófono, bloqueo del navegador (tipo Safe Exam Browser), certificados.

---

## 8. Preguntas para Gabriel

| # | Decisión | Opciones | Recomendación |
|---|---|---|---|
| Q1 | ¿El MVP incluye **ritmo propio con fecha límite**? | a) Sí, es el diferencial frente a la referencia · b) Solo en vivo, asincrónico después | **a**: la referencia no lo tiene en quiz y es lo que más usan docentes para tareas |
| Q2 | ¿Cómo se **identifica** al alumno en el MVP? | a) Nombre obligatorio libre · b) Lista cerrada pegada por el docente + link personal · c) Cuenta Tribu del alumno · d) Solo vía LTI | **b**: identidad estable sin obligar cuentas; LTI la reemplaza cuando llegue |
| Q3 | ¿Qué **nota** se calcula? | a) % de correctas · b) Escala 1–10 configurable con umbral · c) Puntos libres por pregunta con ponderación | **b** con % de base; ponderación por pregunta para "Después" |
| Q4 | ¿La **velocidad** afecta la nota? | a) Nunca (solo ranking) · b) Configurable | **a**: así lo hacen la referencia (en LMS) y todos los competidores |
| Q5 | **Varias correctas** (resuelve la contradicción B6) | a) Todo o nada · b) Proporcional con penalidad · c) Configurable por pregunta, default todo o nada | **c** |
| Q6 | ¿**LTI 1.3** en esta fase o en una posterior? | a) MVP con Moodle · b) Fase siguiente · c) Solo para plan institucional | **b** y atado a un plan institucional: es costoso (certificación, soporte de admins) y la referencia lo reserva a Enterprise |
| Q7 | **Retención de notas** frente a P-13 (anonimizar a 12 meses) y P-8 (Free ve 3 sesiones) | a) Excepción completa para evaluaciones · b) Mismas reglas · c) Retención configurable por organización con mínimo de 2 años | **c** para organizaciones, **a** para cuentas individuales con aviso |
| Q8 | ¿**En qué plan** va Evaluaciones? | a) Todos (Free con límite de alumnos) · b) Desde Básico · c) Solo educación/organización | **a** con exportación de notas desde Básico, como hoy el XLSX (P-22) |
| Q9 | ¿El alumno ve **las respuestas correctas** después de publicar? | a) Siempre · b) Configurable (nota sola / nota + respuestas / nota + respuestas + feedback) | **b** |
| Q10 | ¿Hacemos **entrevistas a 5 docentes** argentinos antes de cerrar la spec? | a) Sí, 30 min cada una · b) No, seguimos con esta investigación | **a**: no hay datos públicos de LatAm y define Q2, Q3 y Q7 |

---

## 9. Fuentes

Referencia (leídas con Chrome el 27-nov-2026):
- https://www.mentimeter.com/education/assessments
- https://help.mentimeter.com/en/articles/15955891-grade-syncing-options-for-lms-sessions
- https://help.mentimeter.com/en/articles/12268667-lms-integrations-faq
- https://help.mentimeter.com/en/articles/14287314-using-mentimeter-in-canvas-a-scenario-based-guide-for-instructors
- https://help.mentimeter.com/en/articles/6385721-how-to-run-a-survey-with-mentimeter-survey-mode
- https://help.mentimeter.com/en/articles/10774022-choosing-participant-identity-settings-for-your-use-case
- https://help.mentimeter.com/en/articles/6448359-the-results-page
- https://help.mentimeter.com/en/articles/410566-export-results-to-excel

Competidores:
- Kahoot: https://support.kahoot.com/hc/articles/360039411334 · https://support.kahoot.com/hc/articles/360035063054 · https://kahoot.com/blog/2020/05/14/manage-student-paced-challenges-assess-results/ · https://kahoot.com/blog/2025/08/25/grade-passback-kahoots-google-classroom-add-on/
- Wayground: https://help.wayground.com/support/solutions/articles/158000404919-async-homework-session-modes-on-wayground · https://help.wayground.com/support/solutions/articles/158000404955-accommodations-available-on-wayground
- Socrative (guías de terceros): https://www.uab.edu/icac/images/How-to_Guides/Socrative_How-to_Guide.pdf · https://www.socrative.com/blog/space-race
- Slido (foro): https://community.slido.com/community-knowledge-archive-255/can-i-export-quiz-scores-of-all-participants-4137
- Google: https://support.google.com/edu/classroom/answer/9095575 · https://blog.google/outreach-initiatives/education/get-quizzing-locked-mode-and-grade-away-classroom/
- Microsoft: https://support.microsoft.com/en-us/forms/check-and-share-your-quiz-results · https://support.microsoft.com/en-us/education/assignments/assign-quizzes-to-students-through-microsoft-teams · https://techcommunity.microsoft.com/discussions/microsoftforms/partial-scoring-for-multiple-choice-questions-in-forms/185273
- Moodle: https://docs.moodle.org/en/Quiz_settings
- Blooket / Gimkit: https://help.blooket.com/hc/en-us/articles/16179771027863 · https://help.gimkit.com/en/article/assignment-reports-180nh4c

LTI:
- IMS LTI AGS 2.0: https://www.imsglobal.org/spec/lti-ags/v2p0
- IMS LTI NRPS 2.0: https://www.imsglobal.org/spec/lti-nrps/v2p0
- IMS LTI Deep Linking 2.0: https://www.imsglobal.org/spec/lti-dl/v2p0
- IMS LTI 1.3 Core: https://www.imsglobal.org/spec/lti/v1p3

Argentina:
- Santa Fe, régimen de calificación secundaria: https://www.santafe.gov.ar/index.php/educacion/content/download/227542/1191995/file/5º%20Pesca%20y%20Acuicultura.pdf
- UNCuyo, régimen de evaluación: https://cuc.uncuyo.edu.ar/upload/regimen-de-evaluacion.pdf
