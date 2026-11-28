---
proyecto: agustina-bermejo-app
tipo: spec
epica: E15
fecha: 2026-11-28
---

# E15 — Brecha y rebanadas (28-nov)

Relacionadas: [[Épica 15 - Analytics académico]], [[Spec - Analítica académica y de deserción]] (la spec del 14-nov manda sobre la nota de la épica donde se contradigan), [[Tablero de control]].

## 1. Resumen

Casi todo falta. **Avance real estimado: 8 %.** Lo que existe es la base: la bandera `ANALYTICS` (V165, `FeatureCode`, `EffectiveModules`, `@RequiresModule`), el riesgo de asistencia **por inscripción** (`AttendanceRiskCalculator`, `StudentAttendanceRiskPolicy`, endpoint `/section-enrollments/{id}/attendance/risk`), la señal "Asistencia en riesgo / Libre" por fila del padrón (#1641, #1629) y los datos de origen (`program_enrollment` con `enrollment_date`, `completion_date`, `withdrawal_effective_date`, `withdrawal_reason`; `subject_section_enrollment.status`). No hay módulo `analytics`, ni endpoints agregados, ni pantalla. La spec del 14-nov sigue en borrador y la bloquea la definición de "deserción".

Cambios del código posteriores a la spec que hay que incorporar:
- **Nuevo estado `APPROVAL_PENDING`** en las inscripciones (V511, E34-A): A1 (aprobación por materia) tiene que decidir cómo lo cuenta; no es aprobada ni desaprobada.
- **Planes versionados** (E34-B, `curriculum_plan`, `program_enrollment.plan_id`, V495): A2 (cuellos de botella y correlativas) debe leer las correlativas del plan de cada matrícula, no un plan único por carrera.
- **Motivo de baja:** la spec dudaba si existía. Existe: `program_enrollment.withdrawal_reason` (String) y `WithdrawalReason` (ABANDONO, CAMBIO_CARRERA, OTRO) en `Student`. Se puede separar deserción de cambio de carrera sin migración; hay que verificar que el String de la matrícula sea ese mismo vocabulario.
- **Índices:** hay `ix_program_enrollment_program`, `ix_program_enrollment_status` y `ix_subject_section_enrollment_section_status`; no hay `(program_id, enrollment_date)`. Última migración en develop: V512.

## 2. Paquetes de la spec

| Paquete | Estado | Evidencia / qué falta |
|---|---|---|
| Módulo `analytics` de composición con `@RequiresModule(ANALYTICS)` | FALTA | solo existe el flag |
| Lectores de hechos en `api` de cada módulo (AN2) | FALTA | |
| R1 riesgo de asistencia, agregado y paginado | PARCIAL | cálculo por inscripción y señal por fila del padrón; falta endpoint agregado, lista y exportación auditada |
| Tarjeta de riesgo en Inicio del Director | FALTA | `StaffHome` existe; la spec de Inicio del Director es borrador |
| A1 aprobación por materia y período | FALTA | |
| A2 cuellos de botella | FALTA | |
| D1 retención por cohorte, D3 tiempo a egreso, D4 embudo | FALTA | |
| D2 deserción | FALTA | bloqueada por la definición de negocio |
| R2 riesgo combinado | FALTA | necesita R1 más señales de notas, actividad y mora |
| Proyección de egresos, comparación de cohortes (épica) | FALTA | la spec los pone en "completo posterior" |
| Dashboard front con Recharts y "Ver como tabla" | FALTA | |

## 3. Propuesta de rebanadas

Orden recomendado: 15-0, 15-1, 15-2, 15-3, y recién después lo demás. Tag **[Opus negocio]** donde se interpretan estados académicos.

### E15-0 — Definiciones y esqueleto del módulo
- **Alcance:** módulo `analytics` vacío con `package-info`, gate `@RequiresModule(ANALYTICS)`, envoltorio de respuesta `{data, dataFrom, includesImportedData, insufficientData}`, índice `program_enrollment (program_id, enrollment_date)` si el `EXPLAIN` lo pide, y la nota de definiciones (deserción, umbral de riesgo, tratamiento de `APPROVAL_PENDING`) aprobada por Gabriel.
- **Tipo / tamaño:** A / S. **Depende de:** respuestas 1 y 2. **[Opus negocio]** por las definiciones.
- **Aceptación:**
  - Dado `ANALYTICS` apagado, cuando se llama a cualquier endpoint de analytics, entonces responde el error estándar de módulo no habilitado.
  - Dado `ANALYTICS` encendido y un rol sin permiso, entonces 403.
  - Dado `ModularityTest`, entonces sin violaciones nuevas.

### E15-1 — R1: alumnos en riesgo de asistencia (backend)
- **Alcance:** `GET /analytics/attendance-risk` paginado y ordenado en SQL; reusa la regla de `AttendanceStanding` (AN6); excluye matrículas dadas de baja; indica "sin datos suficientes" si el período no tiene asistencia por fecha; exportación con acción nueva en `audit_log` (migración).
- **Tipo / tamaño:** A / M. **Depende de:** E15-0. **[Opus negocio]** (estado de asistencia y libre).
- **Aceptación:**
  - Dado un alumno con 28 % de ausencias y máximo 30 %, cuando se pide R1, entonces aparece en riesgo y no como libre.
  - Dada una matrícula en baja, entonces no aparece.
  - Dado un período importado sin asistencia por fecha, entonces `insufficientData = true`, no cero.
  - Dado un Preceptor, entonces accede; dado un Docente, entonces 403.

### E15-2 — R1: lista de riesgo y tarjeta del Inicio
- **Alcance:** pantalla "Alumnos en riesgo" con filtros, exportación y enlace a la ficha; tarjeta con el total en el Inicio del Director y del staff.
- **Tipo / tamaño:** C / M. **Depende de:** E15-1. **Mockup: sí** (pantalla nueva y tarjeta en Inicio).
- **Aceptación:**
  - Dado un Director con módulo encendido, cuando entra a Analítica, entonces ve la lista con porcentaje, materia y última asistencia.
  - Dado el módulo apagado, entonces el menú no muestra la entrada.
  - Dado un Preceptor, entonces ve la lista pero no los indicadores estratégicos.
  - Dada una lista vacía, entonces estado vacío con texto, no tabla en blanco.

### E15-3 — A1 y A2: aprobación y cuellos de botella (backend)
- **Alcance:** consultas agregadas por materia y período (inscriptos, aprobados, desaprobados, abandonos, pendientes de aprobación, tasa) y ranking por reprobación más abandono con marca de si es correlativa de otras, leyendo el plan de cada matrícula.
- **Tipo / tamaño:** A / M. **Depende de:** E15-0. **[Opus negocio]** (qué cuenta como aprobado y abandono).
- **Aceptación:**
  - Dado `APPROVAL_PENDING`, entonces no suma a aprobados ni a desaprobados y se informa aparte.
  - Dadas inscripciones en lista de espera, entonces no entran en el denominador.
  - Dados dos planes versionados con correlativas distintas, entonces el flag de correlativa se calcula por plan.
  - Los números coinciden con una consulta SQL de referencia escrita a mano en el test.

### E15-4 — A1 y A2: pantalla
- **Alcance:** tabla de aprobación por materia, ranking de cuellos de botella, gráfico Recharts con "Ver como tabla", tooltips con la definición.
- **Tipo / tamaño:** C / M. **Depende de:** E15-3. **Mockup: sí.**
- **Aceptación:**
  - Dado un Director, cuando filtra por carrera y período, entonces tabla y gráfico muestran los mismos números.
  - Dada una materia sin inscriptos en el rango, entonces "sin datos", no 0 %.
  - A11y y 390 px verificados.

### E15-5 — Cohortes: D1, D3, D4 y D2 (backend)
- **Alcance:** retención por cohorte, mediana y percentiles 25/75 de meses a egreso contra `totalYears`, embudo, deserción según la definición aprobada (separando CAMBIO_CARRERA).
- **Tipo / tamaño:** A / M. **Depende de:** E15-0 y respuesta 1. **[Opus negocio]** (estados de matrícula).
- **Aceptación:**
  - Dada la cohorte 2024 con 40 ingresantes, 6 bajas y 2 egresos, entonces D1 informa 32 activos.
  - Dada una baja por CAMBIO_CARRERA, entonces no cuenta como deserción.
  - Dado un cambio de plan de la matrícula, entonces la cohorte no se mueve.
  - Un rango o filtro no altera los resultados de otras cohortes.

### E15-6 — Cohortes: pantalla
- **Alcance:** funnel, comparación entre cohortes, tiempo a egreso frente al nominal, aviso "incluye datos importados".
- **Tipo / tamaño:** C / M. **Depende de:** E15-5. **Mockup: sí.**
- **Aceptación:**
  - Dado un Director, cuando elige carrera y año de ingreso, entonces ve embudo y retención con los datos del backend.
  - Dado un lote de importación en el rango, entonces se muestra la marca y el rango "datos desde".
  - Dado un Preceptor, entonces la sección no aparece.

### E15-7 — R2: riesgo combinado (después)
- **Alcance:** alumno con 2 o más señales (asistencia, 2 o más desaprobadas, 30 días sin actividad, mora si billing está ON), calculado, nunca persistido.
- **Tipo / tamaño:** A / M. **Depende de:** E15-1 y E15-3. **[Opus negocio].**
- **Aceptación:**
  - Dadas dos señales, entonces entra; con una sola, no.
  - Dado billing apagado, entonces la señal de mora no existe y no rompe el cálculo.
  - Dado un alumno en riesgo, cuando se consulta su legajo, entonces no hay etiqueta persistida de "desertor".

Fuera de las rebanadas, por la spec: proyección de egresos, alertas automáticas, modelo predictivo, BI externo.

## 4. Preguntas de negocio para Gabriel

1. ¿Qué es deserción para el instituto? **Recomendación:** baja registrada con motivo ABANDONO, o sin ninguna inscripción a comisión en 2 cuatrimestres seguidos; CAMBIO_CARRERA y egreso nunca cuentan. Si el Director no tiene definición, arrancar con la primera.
2. ¿Umbral de riesgo de asistencia 80 % del máximo permitido? **Recomendación:** sí, valor fijo en código; configurable por instituto solo si lo piden.
3. ¿`APPROVAL_PENDING` cuenta como aprobada en A1? **Recomendación:** no, se informa en columna aparte.
4. ¿Se entrega solo R1 (E15-0 a E15-2) y el resto espera? **Recomendación:** sí; es lo que el Director usa a diario y el resto necesita historial real que hoy no hay. Entrar a E15-3 en adelante cuando haya al menos un cuatrimestre de datos importados o reales.
5. ¿La exportación de la lista de riesgo debe quedar auditada y limitada a quién? **Recomendación:** Director y Administrativo, con auditoría; Preceptor solo ve en pantalla.
6. ¿Se avisa al tutor de un menor en riesgo? **Recomendación:** no en esta épica; es decisión legal y de consentimiento.
