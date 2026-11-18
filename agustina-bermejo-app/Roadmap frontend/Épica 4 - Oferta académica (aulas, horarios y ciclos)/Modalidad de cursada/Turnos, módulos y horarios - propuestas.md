---
estado: borrador, sin aprobar
fecha: 2026-11-04
---

# Turnos, módulos y horarios — propuestas de modelado

Comparativo visual: https://claude.ai/artifact/VYcJ6zvDpKerVLukWKRQcp

## 1. Decisiones de Gabriel (4-nov)
1. El **turno** de una comisión es un campo estructurado y separado del nombre. Lista fija Mañana/Tarde/Noche; el rango horario de cada turno es configurable por instituto; define en qué tramo del día se usa un aula.
2. Dentro del turno el horario se define en **módulos**. Conviven carreras (organización rígida: hora cátedra de 40/45 min, módulos fijos, materias de mínimo 2 h) y cursos (flexibles, p. ej. 10:00 a 11:30).

## 2. Investigación

### 2.1 Cómo se organizan los horarios (Argentina)
- La Ciudad de Buenos Aires usa "módulos" de 40 minutos en su documentación de gestión privada: https://sinigep.bue.edu.ar/docs/adjuntos/2023/MODULOS2024.pdf (fuente de nivel escolar, no superior; no se pudo verificar para terciarios).
- La Resolución 2280/2010 del Ministerio de Educación porteño habla de horas cátedra por turno en institutos de Nivel Superior de Formación Docente: https://boletinoficial.buenosaires.gob.ar/normativaba/norma/153180
- UADE publica turnos con rangos fijos (mañana 08:15 a 12:15, tarde 14:00 a 18:00, noche 18:30 a 22:30) en un documento de cursos de verano/primavera de 2022: https://dre.uade.edu.ar/FAQ.pdf. Su carrera online usa clases sincrónicas de 2 horas: https://www.uade.edu.ar/media/x0ufadtp/administración-de-empresas-online.pdf
- No encontré una fuente pública que confirme recreos dentro del módulo en terciarios. Es un dato que debe dar el instituto.
- Patrón universitario general: tablas de "meeting patterns" con códigos de bloque fijos (p. ej. 55 min, 80 min, 160 min): https://reg.uga.edu/faculty-staff/course-scheduling/banner-course-scheduling-time-period-table, https://registrar.unl.edu/faculty-and-staff/course-leaf-section-scheduler/meeting-patterns. Algunas universidades prohíben desviarse de esos bloques sin aprobación: https://registrar.charlotte.edu/?p=957. Banner permite además varios patrones por sección: https://ucrbanner.ucr.edu/media/166/download

### 2.2 Software de horarios
- FET es de código abierto y trabaja con restricciones de horarios preferidos: https://en.wikipedia.org/wiki/FET_(timetabling_software)
- aSc TimeTables maneja duración ajustable por actividad (1, 2, 3 h), recreos y no-disponibilidad: https://alternativeto.net/software/asc-timetables/
- Conclusión: el software escolar parte de una grilla de períodos con duración por actividad en períodos; los ERPs universitarios (Banner) parten de patrones de reunión fijos pero permiten excepciones. Ninguno lo trata como un binario: la grilla es una regla de planificación sobre horas reales. No encontré documentación que compare grilla vs franja libre; esta conclusión es inferencia de las fuentes anteriores.

### 2.3 Modelo actual (origin/develop)
- `section_schedule_slot` (V62): `classroom_id`, `day_of_week`, `start_time`, `end_time`, CHECK `end_time > start_time`, sin fechas propias (hereda el rango del Term); exactamente una de `subject_section_id` / `course_section_id`. Índice por aula y día.
- `SectionConflictChecker`: toma el Term y llama a `findOccupyingSlots(termId, startDate, endDate, day, start, end)`; `occupiedClassroomIds` devuelve las aulas ocupadas.
- `ClassroomAvailabilityReader.readAvailability(termId, day, start, end)` alimenta el endpoint de disponibilidad.
- `CreateCycleSectionRequest.slots` es `List<ScheduleSlotRequest>`.
- Modalidad de cursada Fase 1: agrega `delivery` (IN_PERSON/ONLINE) y aula nullable; `findOccupyingSlots` ignora franjas online.
- No existe hoy ningún concepto de turno, módulo ni duración mínima.

## 3. Propuestas

Ejemplo común: turno Mañana 08:00 a 12:30, módulo de 40 min. Materia de 2 h el lunes 10:00 a 12:00 en el Aula 101, curso 10:00 a 11:30 en el Aula 102, recreo de 10 min.

### A. Grilla rígida de módulos por instituto
- **Modelo:** tabla `time_module(institute, shift, ordinal, start_time, end_time)`. La franja guarda `start_module` y `module_count` (o se derivan start/end de los módulos). Cursos también usan módulos.
- **Ejemplo:** módulos M1 08:00, M2 08:40, M3 09:20, M4 10:00, M5 10:40, M6 11:20. Materia = M4 a M6 (3 módulos = 2 h). Curso 10:00 a 11:30 no existe: queda 10:00 a 11:20 (2 módulos) o 10:00 a 12:00. Los 30 min de 12:00 a 12:30 quedan sin uso. El recreo cae dentro de un módulo o requiere un módulo especial no asignable.
- **Choques:** comparar enteros de módulo; `findOccupyingSlots` y `ClassroomAvailabilityReader` cambian de firma.
- **UI:** selector de módulos clickeables por día.
- **Migración:** pesada; hay que mapear cada franja existente a módulos (redondeo, casos que no entran).

### B. Franja libre con validación
- **Modelo:** se mantiene `start_time`/`end_time`. Se agrega `shift` en la comisión y reglas de servicio: la franja debe caer dentro del turno; duración mínima por tipo de oferta (materia de carrera 120 min, curso sin mínimo).
- **Ejemplo:** materia 10:00 a 12:00 válida; 10:07 a 12:07 también (nada lo impide). Curso 10:00 a 11:30 válido. El recreo no existe en el modelo.
- **Choques:** sin cambios.
- **UI:** dos campos de hora, con el rango del turno como ayuda.
- **Migración:** mínima (columna turno, backfill por hora de inicio).

### C. Híbrido (recomendada a evaluar)
- **Modelo:** un solo dato (`start_time`/`end_time`). El instituto configura (1) el rango de cada turno, (2) la grilla de módulos y recreos para ofertas de carrera, (3) la granularidad para cursos (p. ej. 15 min). El tipo de oferta decide qué regla se aplica. La grilla es regla de validación, no tabla referenciada por la franja.
- **Ejemplo:** materia = M4 a M6, guardada como 10:00 a 12:00 (el selector muestra módulos, el servicio verifica que inicio y fin coincidan con bordes de módulo y duración mínima de 2 h). Curso 10:00 a 11:30 válido por ser múltiplo de 15 min.
- **Choques:** `findOccupyingSlots` y V62 no cambian; se agrega validación previa. Una materia de 10:00 a 12:00 y un curso de 11:30 a 12:30 chocan por intervalo en el mismo aula, sin traducir módulos.
- **UI:** carrera = selector de módulos; curso = horas con paso de 15 min.
- **Migración:** no se reescriben franjas. Las existentes se validan contra la regla y se listan las que no calzan.

### Tabla comparada

| | A. Grilla | B. Franja libre | C. Híbrido |
|---|---|---|---|
| Fidelidad a terciarios | Alta | Baja | Alta |
| Flexibilidad de cursos | No (no existe 11:30) | Total | Total (con paso de 15 min) |
| Cambio en choques | Alto | Ninguno | Ninguno |
| Impacto en datos | Tabla nueva y FK | Columna turno | Columna turno más configuración de grilla |
| Migración | Pesada | Mínima | Baja |
| Riesgo principal | Rigidez | Horas arbitrarias | Dos reglas |

Recomendación: **C**. Mantiene el contrato de datos y de detección de choques que ya existe y concentra la rigidez en una regla configurable por tipo de oferta.

## 4. Preguntas abiertas para Gabriel
1. ¿Duración de la hora cátedra: 40 o 45 min? ¿Configurable por instituto?
2. ¿Recreos: dentro del módulo (el aula sigue ocupada) o como módulo propio? ¿Fijos por turno?
3. ¿Una materia puede partirse en dos bloques en un mismo día?
4. ¿Quién configura la grilla: administración del instituto o el admin de plataforma?
5. ¿Qué pasa con los horarios existentes que no calzan: se bloquean, se marcan o se grandfather?
6. ¿Los 30 min finales de un turno que no completan módulo se pueden usar (cursos)?
7. ¿La duración mínima de 2 h es regla fija o por materia?
8. ¿Un curso puede cruzar el límite de turno?

## 5. Pendiente
Ver mockup de pantalla solo tras aprobar el modelo (flujo con `ux-advisor`).
