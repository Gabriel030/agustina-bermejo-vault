---
proyecto: agustina-bermejo-app
tipo: spec (funcional + técnica en una nota)
estado: borrador para revisión de Gabriel (14-nov-2026); bloqueada por la definición de "deserción" (sección 13)
fecha: 2026-11-14
esfuerzo: L (en tres entregas S, M, M)
prioridad: P2 (R1 sube a P1 si el Director lo pide para el primer cuatrimestre)
---

# Analítica académica y de deserción

Índice: [[Indice]]. Épica previa sin spec: [[Épica 15 - Analytics académico]] (esta nota la concreta y la reemplaza en lo que se contradiga). Relacionadas: [[Spec - Inicio del Director y del personal]] (tarjeta de riesgo), [[Importación inicial de datos del instituto - técnica]] (datos históricos), [[Análisis - Normalización de base de datos y vistas materializadas (8-nov)]] y [[Épica 33 - Base de datos: índices, consultas y paralelización]].

## Paso previo obligatorio

`ux-advisor` + mockup aprobado por Gabriel (Artifact, dirección B). Los gráficos van con Recharts, animados y con "Ver como tabla" (decisión vigente), y las tarjetas con poco texto. No se codifica pantalla sin diseño aprobado.

---

# Parte A — Funcional

## 1. Problema

El módulo `ANALYTICS` existe solo como bandera en `/me/modules`; no hay pantalla ni endpoint de analítica académica. El Director no puede responder "¿cuántos alumnos de la cohorte 2025 siguen?", "¿qué materia frena más?", "¿a quién tengo que llamar esta semana?". El informe de mercado marca la analítica de deserción y riesgo como una oportunidad: ningún proveedor argentino revisado la documenta (asistencia + notas + mora).

## 2. Usuarios

Director (todos los indicadores), Administrativo y Preceptor (lista de alumnos en riesgo para contactar; sin indicadores estratégicos), Docente (riesgo solo de sus comisiones, fase posterior). El alumno no ve analítica.

## 3. Indicadores concretos (todos calculables con datos del sistema)

Definiciones operativas propuestas. Entre paréntesis, la tabla de origen verificada.

| Id | Indicador | Definición | Origen |
|---|---|---|---|
| R1 | Alumnos en riesgo de asistencia | Inscripciones activas cuyo porcentaje de ausencias supera el 80% del máximo permitido de la materia (la regla ya existe: `AttendanceStanding.exceedsAbsenceLimit`, `maxAbsencePercent`); se listan con materia, porcentaje y última asistencia | `attendance`, regla por materia en la oferta |
| R2 | Riesgo combinado | Alumno con 2 o más señales: asistencia en riesgo, 2 o más materias desaprobadas en el período, sin actividad en 30 días, mora (solo si facturación ON) | las anteriores |
| A1 | Aprobación por materia | Por materia y período: inscriptos al cierre, aprobados, desaprobados, abandonos (`WITHDRAWN`), tasa de aprobación | `subject_section_enrollment.status`, `final_score` |
| A2 | Cuellos de botella | Materias ordenadas por tasa de reprobación más abandono; indicar si son correlativa de otras | A1 + `ProgramSubjectPrerequisite` |
| D1 | Retención por cohorte | Por carrera y año de ingreso: alumnos que ingresaron, siguen activos al fin de cada cuatrimestre, egresaron, se dieron de baja | `program_enrollment` (`enrollmentDate`, `status`, `completionDate`, `withdrawalEffectiveDate`) |
| D2 | Deserción | Ver la definición abierta en la sección 13; propuesta: baja registrada (`WITHDRAWN`) más inscripciones `ENROLLED` sin ninguna inscripción a comisión en los últimos 2 cuatrimestres | ídem |
| D3 | Tiempo a egreso | Mediana y percentiles 25/75 de meses entre `enrollmentDate` y `completionDate`, por carrera y cohorte, comparado con la duración nominal del plan (`totalYears`) | `program_enrollment`, `program` |
| D4 | Embudo de cohorte | Ingresó, cursó el primer cuatrimestre, llegó a mitad de carrera, egresó | ídem |

## 4. Los datos históricos importados alimentan los indicadores

La importación inicial (13-nov) escribe en las mismas tablas de negocio: `ImportEntityType` incluye `PROGRAM_ENROLLMENTS`, `SECTION_ENROLLMENTS`, `GRADE_ITEMS` y `ATTENDANCES` (verificado en `dataimport/domain/ImportEntityType.java` y migraciones `V231`, `V245`). Por eso los indicadores se calculan sin distinguir el origen, con tres reglas:

1. Se calculan sobre las tablas de negocio, no sobre las de staging.
2. Se muestra el rango de datos disponible ("datos desde marzo 2019") y una marca "incluye datos importados" cuando hay filas con trazabilidad de importación (`import_created_entity`).
3. Un indicador que necesite un dato que la importación no trae (por ejemplo asistencia por fecha en un período donde solo se importó un resumen, o la causa de una baja) se muestra como "sin datos suficientes", nunca como cero. Es una decisión de integridad para no inventar números.

## 5. Flujo

1. El Director abre Analítica desde el menú (visible solo con `ANALYTICS` habilitado).
2. Elige filtros: carrera, cohorte, período.
3. Ve tarjetas de resumen (retención, deserción, tiempo a egreso, alumnos en riesgo) y, debajo, gráficos y tablas.
4. Desde "alumnos en riesgo" abre la lista, la exporta o la deriva a seguimiento (la campaña de contacto vive en [[Épica 13 - Segmentación y campañas]]; esta spec solo entrega el segmento).
5. Cada indicador tiene un tooltip con su definición exacta.

## 6. Alcance mínimo vs completo

- **Entrega 1 (S-M):** R1 con lista de alumnos en riesgo y la tarjeta del Inicio.
- **Entrega 2 (M):** A1 y A2 (aprobación por materia y cuellos de botella).
- **Entrega 3 (M):** D1 a D4 (cohortes, deserción, tiempo a egreso, embudo) y R2.
- **Completo posterior:** proyección de egresos, comparación entre cohortes, alertas automáticas al preceptor, modelo predictivo (no recomendado: sin historial suficiente).

## 7. Criterios de aceptación

- Dado un alumno con 28% de ausencias y un máximo permitido de 30% en una materia, cuando se calcula R1, entonces aparece en riesgo (supera el 80% del máximo) y no aparece como libre.
- Dada la cohorte 2024 de una carrera con 40 ingresantes, 6 bajas y 2 egresos, entonces D1 muestra 32 activos (incluyendo cohorte, carrera y período).
- Dado un período importado sin asistencia por fecha, cuando se pide R1, entonces el indicador dice "sin datos suficientes" para ese período.
- Dado que el módulo `ANALYTICS` está apagado, entonces el menú no muestra la entrada y los endpoints responden con el error estándar de módulo no habilitado (`@RequiresModule`).
- Dado un Preceptor, entonces accede a R1 pero no a D1 a D4.
- Todos los números de la pantalla coinciden con el resultado de la consulta SQL de referencia del test.
- Los rangos y filtros no cambian los resultados de otras cohortes (test de aislamiento).

## 8. Fuera de alcance

Modelos predictivos o de machine learning, benchmarking entre institutos (la venta es por instituto separado: infraestructura propia), analítica financiera (ya existe el tablero financiero con facturación), encuestas de satisfacción.

---

# Parte B — Técnica

## 9. Contexto verificado (`origin/develop` 536254ea0)

- Solo la bandera: no hay controllers ni pantallas de analítica. El riesgo de asistencia existe **por inscripción** (`attendance/controller/AttendanceController.java:210` y `:216`; `StudentAttendanceRiskResponse(calculable, libre, absencePercent, maxAbsencePercent)` en `academicrecord/dto`), no agregado.
- Tablas: `attendance` (por fecha, índice único por inscripción y fecha, `V19`), `subject_section_enrollment` (`status`, `attempt_number`, `final_score`, `final_grade_type`), `program_enrollment` (`status` ENROLLED|PAUSED|COMPLETED|WITHDRAWN, `enrollment_date`, `completion_date`, `withdrawal_effective_date`, `withdrawn_by_person_id` por `V115`), `program` (`total_years`), `program_cohort` (billing).
- Índices de rendimiento ya creados: `V201__performance_indexes.sql` (parciales de justificaciones). No se verificó índice por `(program_id, enrollment_date)` ni por `status` en `program_enrollment`.
- Causa de baja: no se verificó que exista motivo guardado en `program_enrollment` (hay `withdrawnByPersonId` y fechas, y `post_withdrawal_summary` de facturación). Si no existe, D2 no distingue "deserción" de "baja administrativa".
- Datos importados: módulo `dataimport` (staging `import_row`, trazabilidad `import_created_entity`). La spec técnica del 13-nov decidió **no agregar columnas en tablas de dominio**, por lo que "es dato importado" se resuelve por join con `import_created_entity`.
- Arquitectura (`docs/context/modules.md`): un módulo lee otros solo por `api`. Un módulo de reportes que hace joins entre tablas de varios módulos no tiene todavía precedente salvo `notification/reporting`.
- Épica 33 y el análisis de vistas materializadas (8-nov) son las referencias para decidir cuándo materializar; el criterio vigente es medir antes de cachear.

## 10. Decisiones

| # | Decisión | Motivo |
|---|---|---|
| AN1 | Nuevo módulo de composición `analytics`, de solo lectura, protegido con `@RequiresModule(ANALYTICS)` | La bandera ya existe; un módulo aparte evita contaminar los dominios |
| AN2 | Cada módulo dueño de los datos expone en su `api` un lector concreto de hechos (`AttendanceFactsReader`, `EnrollmentFactsReader`, `GradeFactsReader`) que devuelve filas agregadas; `analytics` solo compone | Respeta Modulith y mantiene a cada módulo dueño de su SQL |
| AN3 | Consultas SQL agregadas (GROUP BY en la base), nunca traer filas al servidor para agregar en Java | Presupuesto de rendimiento |
| AN4 | Primero consultas en vivo con índices; si el presupuesto no se cumple, **tabla de instantáneas** `analytics_cohort_snapshot` recalculada de noche (no vista materializada de Postgres, para poder versionar y testear el cálculo) | Evita complejidad antes de medir; precedente de jobs nocturnos existentes |
| AN5 | El resultado lleva siempre `dataFrom`, `includesImportedData` y `insufficientData` | Honestidad de los números con histórico incompleto |
| AN6 | R1 reutiliza la regla de `AttendanceStanding`; no se reimplementa el cálculo | Una sola definición de "riesgo/libre" |

**Patrón:** *Query Object + Read Model* (CQRS liviano, solo lado de lectura): cada indicador es una clase `...Query` con su SQL y su DTO de resultado; la composición es un servicio por pantalla. Motivo: el cálculo analítico tiene forma distinta a las entidades de dominio, y mezclarlo con ellas obligaría a cargar agregados completos. No se usan entidades JPA para estos resultados.

## 11. Modelo de datos y endpoints

Entrega 1 y 2: sin tablas nuevas.

```
GET /analytics/attendance-risk?programId&termId&page&size      (DIRECTOR, ADMINISTRATIVO, PRECEPTOR)
GET /analytics/subjects/pass-rate?programId&termFrom&termTo     (DIRECTOR)
GET /analytics/subjects/bottlenecks?programId&termFrom&termTo   (DIRECTOR)
GET /analytics/cohorts/retention?programId&entryYear            (DIRECTOR)
GET /analytics/cohorts/time-to-graduation?programId             (DIRECTOR)
GET /analytics/cohorts/funnel?programId&entryYear               (DIRECTOR)
```

Todas devuelven `{ data, dataFrom, includesImportedData, insufficientData }`. La lista de R1 es paginada y con orden en SQL (patrón ya aplicado a morosos: commit `3eb71fd93`).

Consulta de referencia para D1 (retención por cohorte; ejemplo, a validar contra el esquema real en el primer paquete):

```sql
SELECT date_part('year', pe.enrollment_date) AS entry_year,
       count(*)                                         AS entered,
       count(*) FILTER (WHERE pe.status = 'COMPLETED')  AS graduated,
       count(*) FILTER (WHERE pe.status = 'WITHDRAWN')  AS withdrawn,
       count(*) FILTER (WHERE pe.status IN ('ENROLLED','PAUSED')) AS active
FROM program_enrollment pe
WHERE pe.program_id = :programId
GROUP BY 1
ORDER BY 1;
```

Consulta de referencia para A1 (aprobación por materia):

```sql
SELECT s.id, s.name, t.id AS term_id,
       count(*)                                            AS enrolled,
       count(*) FILTER (WHERE sse.status = 'APPROVED')     AS approved,
       count(*) FILTER (WHERE sse.status = 'FAILED')       AS failed,
       count(*) FILTER (WHERE sse.status = 'WITHDRAWN')    AS withdrawn
FROM subject_section_enrollment sse
JOIN subject_section ss ON ss.id = sse.program_section_id
JOIN subject s          ON s.id = ss.subject_id
JOIN term t             ON t.id = ss.term_id
WHERE ss.term_id BETWEEN :termFrom AND :termTo
GROUP BY s.id, s.name, t.id;
```

Si el plan lo pide, migración de índices: `program_enrollment (program_id, enrollment_date)` y `subject_section_enrollment (program_section_id, status)` (verificar que no existan; numerar después del último de `origin/develop` y `origin/master`, hoy V246).

Entrega 3, solo si no se cumple el presupuesto: `analytics_cohort_snapshot(program_id, entry_year, as_of date, entered, active, withdrawn, graduated, computed_at)` con job nocturno.

## 12. Seguridad y privacidad

- El listado R1 contiene datos personales y de rendimiento: acceso solo a DIRECTOR, ADMINISTRATIVO y PRECEPTOR, y registro en el `audit_log` de las exportaciones (la tabla tiene un CHECK sobre acciones: `V243` y `V246`; agregar la acción exige migración).
- Los indicadores de cohorte son agregados; no devolver filas individuales en esos endpoints.
- Un docente solo vería sus comisiones (fase posterior), resueltas desde el JWT.
- Menores: el riesgo del alumno menor de edad no se envía al tutor desde esta spec; ver preguntas abiertas.
- No guardar etiquetas de "desertor" en el legajo: el riesgo se calcula, no se persiste, para no estigmatizar ni quedar desactualizado.

## 13. Rendimiento

Presupuesto de referencia con 5.000 alumnos, 150.000 inscripciones a comisión y 1,5 millones de filas de asistencia:

| Consulta | Presupuesto p95 | Estrategia |
|---|---|---|
| R1 lista paginada | 500 ms | Agregar `attendance` por inscripción con filtro de período y de inscripciones activas; índice por inscripción ya existe (único con fecha) |
| A1/A2 | 400 ms | Un GROUP BY sobre inscripciones del rango de períodos |
| D1/D3/D4 | 300 ms | Solo `program_enrollment` (decenas de miles de filas máximo) |

Medición obligatoria con `EXPLAIN (ANALYZE, BUFFERS)` en el primer paquete; si R1 supera el presupuesto se pasa a instantánea nocturna. No se pagina en memoria. Sin consultas N+1: un lector devuelve filas ya agregadas.

## 14. Cómo se prueba (Definition of Ready)

- Integración con datos sembrados: `riskIncludesStudentAboveEightyPercentOfLimit`, `riskExcludesWithdrawnEnrollments`, `retentionCountsEachStatusOnce`, `passRateIgnoresWaitlistedEnrollments`, `timeToGraduationUsesMedian`, `importedPeriodWithoutAttendanceReportsInsufficientData`, `analyticsDisabledReturnsModuleNotEnabled`, `preceptorCannotReadCohortIndicators`, `exportIsWrittenToAuditLog`.
- Escenario "histórico importado": cargar un lote por el módulo `dataimport` y comprobar que A1 y D1 lo incluyen y que `includesImportedData` es verdadero.
- Comparación contra SQL de referencia escrita a mano en el test (no contra el mismo código).
- Prueba de volumen con el presupuesto de la sección 13.
- Front: tarjetas, "Ver como tabla", estado "sin datos suficientes", filtros.
- ArchUnit: cero violaciones nuevas.

## 15. Esfuerzo, prioridad y preguntas abiertas

**Esfuerzo: L en total** (tres entregas). **Prioridad P2:** es un diferencial real frente al mercado, pero depende de que el instituto cargue datos (la importación del 13-nov es bloqueante para producción) y de definir deserción. R1 es barato y de alto valor operativo, por eso se entrega primero y alimenta el Inicio del Director.

| Pregunta | Recomendación |
|---|---|
| ¿Qué es "deserción" para este instituto? | Baja registrada o sin ninguna inscripción a comisión en 2 cuatrimestres seguidos; configurable luego. Decide Gabriel con el Director |
| ¿El umbral de riesgo es 80% del máximo permitido? | Sí como valor inicial; guardarlo como configuración del instituto en `InstitutionAcademicSettings` cuando haya demanda |
| ¿Hay motivo de baja guardado? | Verificar; si no existe, agregar un motivo opcional al flujo de baja antes de la Entrega 3 |
| ¿Se avisa al tutor del menor en riesgo? | No en esta spec; depende de la política legal y de consentimiento |
| ¿Instantánea nocturna desde el inicio? | No; medir primero (decisión vigente de no cachear sin medición) |
| ¿Módulo de lectura con SQL propio o por lectores en cada `api`? | Lectores por `api` (AN2); consultar a Gabriel si prefiere una excepción al ADR 0002 para SQL directo |
