---
proyecto: agustina-bermejo-app
tipo: spec funcional
estado: para revisar
rama base: develop (PR #4, #5 y #7 ya mergeados/en review — Fase 2 completa)
---

# Spec funcional — Evaluación y asistencia (Fase 3)

**Este documento es solo diseño funcional — todavía no se implementó nada de lo que describe.** Compañero de [[Spec técnica - Evaluación y asistencia]] (esa spec trae el diseño de entidades/servicios/endpoints; esta trae los casos de uso, las reglas de negocio en lenguaje de producto, y la matriz de permisos). Está escrito para que lo pueda tomar un agente o desarrollador que no participó de la conversación donde se armó — cada regla está explicada con su motivo.

**Estado de QA**: ✅ Cubierto (backfill 2026-08-28,
[PR #22](https://github.com/Gabriel030/agustina-bermejo-app/pull/22)) —
detalle completo y deuda técnica relacionada en [[Spec técnica -
Evaluación y asistencia]], sección "Estado de QA (backfill)".

## Contexto

Cierra la Fase 3 del plan de fases de la spec funcional (`spec-funcional-roles-permisos-plan-fases.md`, sección 8): *"Servicio de carga de notas (GradeItem) respetando el EvaluationScheme de la comisión. Entidad y servicio de Attendance. Entidad y servicio de mesas de examen (ExamBoard/ExamSession). Reportes de rendimiento y asistencia por comisión. Pantallas de Docente y ampliación del panel de Preceptor."*

La Fase 2 (Gestión de personas, Estructura académica, Inscripciones académicas) ya está completa. Verificado contra el código real (rama `develop`): las entidades `SubjectSectionEnrollment`/`CourseSubjectSectionEnrollment` ya tienen los campos `status` (con los valores `REGULAR`/`APPROVED`/`FAILED` en el enum `EnrollmentStatus`), `finalScore` y `finalGradeType` — pero **ningún service de todo el código los escribe hoy**: son campos fantasma, cargables solo a mano en tests. La spec de Inscripciones académicas dejó esto documentado explícitamente como deuda técnica: *"el estado APPROVED/REGULAR/FAILED que esta spec ya lee (correlatividades, progreso) no tiene ningún mecanismo que lo produzca todavía."* Esta es la spec que cierra ese hueco.

También ya existe `GradeItem` (entidad completa, con `@Version`, CHECK de integridad XOR curso/carrera, y validación de rango de `weight`) — pero sin ningún repository/service/controller que lo use: es terreno libre a nivel de infraestructura, igual que estaba `ProgramEnrollment` antes de la spec de Inscripciones.

## Actores involucrados

| Rol | Qué hace en esta spec |
|---|---|
| **Docente** | Toma asistencia de sus propias comisiones, carga notas de parciales/TPs según el esquema de evaluación de la comisión, carga la nota final si integra el tribunal de una mesa de examen |
| **Alumno** | Ve su propia asistencia y notas, se inscribe/da de baja de una mesa de examen final |
| **Preceptor** | Justifica inasistencias con motivo, crea y gestiona mesas de examen, cierra el acta de una mesa, ve reportes de asistencia/rendimiento por comisión |
| **Administrativo** | Mismo alcance de lectura que Preceptor sobre asistencia/notas (matriz de permisos, sección 3 del doc funcional) |
| **Director** | Solo lectura de reportes |

**Límite explícito ya establecido en el doc funcional (sección 2.2):** *"el Docente nunca puede editar notas ni asistencia de una comisión que no es propia, ni crear/cerrar comisiones, ni inscribir/dar de baja alumnos."* Esta spec introduce por primera vez una autorización a nivel de fila (no solo de rol): "¿esta comisión es de este Docente?" — hoy el sistema solo valida rol (`@PreAuthorize("hasRole(...)")`), nunca pertenencia. El detalle técnico de cómo se resuelve está en la spec técnica.

## Casos de uso cubiertos (RF)

Trazabilidad completa con el catálogo de funcionalidades del doc funcional (sección 2):

### Docente

| RF | Funcionalidad | Cubierto por |
|---|---|---|
| RF-DO-03 | Tomar asistencia por clase | `AttendanceService.cargarAsistencia` |
| RF-DO-04 | Ver el historial de asistencia que él mismo cargó | `AttendanceService.listarPorComision` |
| RF-DO-05 | Cargar notas de parciales/TPs según el `EvaluationScheme` de la comisión | `GradeItemService.cargarNota` |
| RF-DO-06 | Cargar nota final si integra el tribunal de una mesa de examen | `ExamBoardService.cargarNotaFinal` |
| RF-DO-07 | Ver el promedio/estadística de su comisión (aprobados, en riesgo) | `GradeItemService`/`AttendanceService` — reportes agregados |

### Alumno

| RF | Funcionalidad | Cubierto por |
|---|---|---|
| RF-AL-05 | Inscribirse a una mesa de examen final | `ExamBoardRegistrationService.inscribir` |
| RF-AL-06 | Darse de baja de una mesa de examen | `ExamBoardRegistrationService.darDeBaja` |
| RF-AL-07 | Ver sus notas (parciales, TPs, finales) por materia y comisión | `GradeItemService.listarPorAlumno` |

### Preceptor / Administrativo

| RF | Funcionalidad | Cubierto por |
|---|---|---|
| RF-PR-08 | Cargar justificativos de inasistencia de un alumno | `AttendanceService.justificar` |
| RF-PR-09 | Crear y gestionar mesas de examen (fecha, tribunal, alumnos anotados) | `ExamBoardService.crear`/`asignarTribunal`/`listarAnotados` |
| RF-PR-10 | Cerrar el acta de una mesa de examen | `ExamBoardService.cerrarActa` |
| RF-PR-12 | Ver reportes de asistencia y rendimiento por comisión | `AttendanceService`/`GradeItemService` — reportes |

### Explícitamente fuera de esta spec

- **RF-PR-11 (emitir constancias/analítico)** y **RF-AL-12 (descargar constancia)** — generación de PDF, Fase 4 (junto con `Payment`/emisión de constancias, según el plan de fases).
- **RF-DI-03 (aprobar excepciones: examen fuera de término, condonación de correlatividad)** — es un flujo de aprobación del Director sobre casos de excepción, no una funcionalidad núcleo de evaluación/asistencia. El plan de fases no lo lista explícitamente en la Fase 3 (sí lista aprobaciones del Director en Fase 4, junto con el resto de procesos administrativos). Queda deliberadamente fuera; se documenta acá para que no se pierda de vista.
- **Egreso/emisión de título (sección 6.a del doc funcional, RF-DI-05)** — Fase 4. Esta spec solo tiene que garantizar que `ProgramSubjectSectionEnrollment.status` pueda llegar a `APPROVED` de verdad (paso 1 del proceso de egreso, "el alumno completa todas las `ProgramSubject` del plan en estado `APPROVED`"), no dispara el trámite en sí.
- **Pago de matrícula/cuotas** — Fase 4, no condiciona ninguna funcionalidad de esta spec.
- **Notificaciones al alumno** (nueva nota cargada, promovido de lista de espera, etc.) — mismo criterio que Inscripciones académicas: no hay infraestructura de notificaciones en el sistema todavía.

## Reglas de negocio (lenguaje de producto)

Estas reglas están explicadas acá en términos funcionales; el algoritmo exacto y las decisiones de modelado están en la spec técnica.

1. **La asistencia se carga por clase, no por período.** El Docente toma asistencia de todos los alumnos de su comisión para una fecha de clase puntual. Cargar asistencia dos veces para la misma clase y el mismo alumno no crea un registro duplicado — el sistema lo rechaza (evita que un Docente distraído duplique una clase sin darse cuenta).

2. **Justificar una inasistencia es una operación distinta de tomar asistencia, y la hace otro rol.** El Docente carga el hecho crudo (presente/ausente/tarde) el día de la clase. El Preceptor, después, puede convertir una ausencia en justificada agregando motivo y adjunto opcional (RF-PR-08) — nunca al revés (el Docente no "justifica", el Preceptor no "toma asistencia").

3. **"Queda libre por inasistencias" es un dato que se calcula, nunca se carga a mano.** El doc funcional lo dice explícitamente (sección 7): *"si un alumno supera un % de inasistencias definido por comisión, queda libre automáticamente — esto debería ser un cálculo derivado, no un campo cargado a mano, para evitar inconsistencia."* Cada comisión define su propio porcentaje máximo de ausentismo permitido; el sistema calcula en el momento de la consulta si un alumno lo superó, nunca guarda "libre: sí/no" como una verdad separada que se pueda desincronizar de la asistencia real.

4. **Las notas se cargan según el esquema de evaluación de la comisión, no libremente.** Cada comisión (`SubjectSection`/`CourseSubjectSection`) tiene un `EvaluationScheme` opcional que define cuántos parciales/TPs se esperan, si hay examen final, y cómo se agregan las notas en un promedio. El Docente carga notas puntuales (una por parcial/TP/final); el sistema calcula el resultado de la cursada a partir de esas notas y el esquema — el Docente nunca "decide" directamente si alguien queda regular o aprobado, eso es una consecuencia calculada.

5. **Cursada → resultado: automático, no manual.** Cuando se cargan notas y se completa el número de evaluaciones esperadas por el esquema, el sistema recalcula el estado de la cursada del alumno (`ENROLLED`/`IN_PROGRESS` → `REGULAR` o `FAILED`), y si hay examen final, el resultado del final decide si pasa a `APPROVED` o `FAILED`. Esto reemplaza el estado "fantasma" que hoy nadie produce.

6. **Una materia puede rendirse en un final sin haber cursado en esa comisión puntual.** Las mesas de examen (RF-PR-09) se organizan por materia y período, no por comisión — un alumno regular en "Física I" puede rendir en cualquier mesa de esa materia, sin importar en qué comisión cursó. Esto es coherente con que las materias ya se comparten entre carreras (decisión de Estructura académica).

7. **Inscribirse a una mesa de examen exige estar `REGULAR` en esa materia bajo la carrera correspondiente.** Mismo criterio de scope-por-carrera que las correlatividades de Inscripciones académicas: si el alumno cursa la misma materia compartida en dos carreras, tiene que estar regular en la cursada de la carrera específica por la que se quiere presentar.

8. **Cerrar el acta de una mesa de examen es un punto sin retorno operativo.** Una vez que el Preceptor cierra el acta (RF-PR-10), no se pueden cargar ni editar más notas de esa mesa — evita que una nota se modifique después de que el acta ya se consideró definitiva (una mesa cerrada es un documento oficial).

9. **El Docente nunca ve ni edita datos de una comisión que no es suya.** Por primera vez en el sistema hace falta una autorización de "dueño del recurso" además del rol — un Preceptor/Administrativo sí puede ver/gestionar cualquier comisión, un Docente solo las propias.

## Matriz de permisos (extracto, sección 3 del doc funcional)

`C = crear · R = leer · U = modificar · D = borrar/dar de baja · A = aprobar · — = sin acceso`

| Módulo | Alumno | Docente | Preceptor | Administrativo | Director |
|---|---|---|---|---|---|
| Asistencia | R (propia) | CRU (propias comisiones) | RU | R | R |
| Notas | R (propias) | CRU (propias comisiones) | R | R | R |
| Mesas de examen | CD (anotarse) | R / C nota (si integra tribunal) | CRUD | CRUD | R |

## Casos de uso end-to-end

### A. Docente carga asistencia de una clase

1. El Docente entra a su listado de comisiones propias (RF-DO-01, ya existe desde Estructura académica vía `SubjectSectionInstructor`/`CourseSubjectSectionInstructor`).
2. Elige una comisión y una fecha de clase, ve el listado de alumnos inscriptos activos (`ENROLLED`/`IN_PROGRESS`) de esa comisión (RF-DO-02, ya existe).
3. Marca a cada alumno como `PRESENT`/`ABSENT`/`LATE`.
4. El sistema guarda una fila de asistencia por alumno para esa fecha — si ya existía una para ese alumno+comisión+fecha, se actualiza (permite corregir el mismo día), no se duplica.

### B. Preceptor justifica una inasistencia

1. El Preceptor busca la asistencia de un alumno (por comisión o por alumno).
2. Encuentra una fila en estado `ABSENT`.
3. Carga motivo (obligatorio) y adjunto (opcional).
4. El sistema pasa esa fila a `JUSTIFIED`. Intentar justificar una fila que no está en `ABSENT` (ej. ya `JUSTIFIED`, o `PRESENT`) se rechaza — no tiene sentido de negocio.

### C. Docente carga notas de parciales/TPs

1. El Docente entra a una comisión propia, ve el `EvaluationScheme` asignado (cuántos parciales/TPs se esperan).
2. Carga una nota por alumno, por evaluación (identificada por tipo `EXAM`/`TP` y número de secuencia).
3. Cada carga dispara un recálculo del estado de la cursada de ese alumno: si ya se cargaron todas las evaluaciones esperadas, el sistema decide si queda `REGULAR` o `FAILED` según el promedio y el mínimo configurado en el esquema.

### D. Preceptor organiza una mesa de examen y el Docente carga la nota final

1. El Preceptor crea una mesa de examen para una materia y un período, con fecha y tribunal (uno o más Docentes) — RF-PR-09.
2. Alumnos regulares en esa materia (bajo su propia carrera) se inscriben (RF-AL-05) dentro de la ventana de inscripción de la mesa.
3. El día del examen, un Docente que integra el tribunal carga la nota final de cada alumno anotado (RF-DO-06).
4. Cada nota final cargada dispara el mismo recálculo del punto C: si supera el mínimo de aprobación del esquema, la cursada pasa a `APPROVED`; si no, a `FAILED` (el alumno puede volver a anotarse a otra mesa más adelante, lo que constituye un nuevo intento).
5. El Preceptor cierra el acta (RF-PR-10) — a partir de ahí, ninguna nota de esa mesa se puede volver a tocar.

### E. Alumno consulta sus notas y asistencia

1. El Alumno entra a su portal, ve sus notas por materia/comisión (RF-AL-07, ya con soporte parcial desde `SubjectSectionEnrollment.finalScore`, pero ahora alimentado de verdad).
2. Ve su asistencia y, si corresponde, si está en riesgo de quedar libre por inasistencias (dato calculado, no un campo separado).

## Preguntas abiertas (no bloquean el diseño técnico, pero sí quedan documentadas)

1. **¿Los umbrales de nota mínima para "regular" y para "aprobado" son globales o configurables por comisión/esquema?** El doc funcional no los especifica. La spec técnica propone agregarlos como campos configurables en `EvaluationScheme` (con motivo detallado ahí) en vez de hardcodear un número — pero el valor por defecto (si no se configura) y si el instituto tiene un piso institucional fijo es una decisión de producto pendiente de confirmar con el dueño.
2. **¿`LATE` (llegada tarde) cuenta como presente o como una categoría aparte para el cálculo de "libre por inasistencias"?** Se asume que cuenta como presente (llegó, aunque tarde) y que `JUSTIFIED` no cuenta ni a favor ni en contra del porcentaje — a confirmar.
3. **¿Hay un tope de reintentos para rendir el final de una materia?** Mismo criterio que `attemptNumber` en Inscripciones académicas — no se pidió, se deja sin límite hasta que se pida explícitamente.
