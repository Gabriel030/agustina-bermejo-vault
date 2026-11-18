---
proyecto: agustina-bermejo-app
tipo: spec técnica
estado: para implementar
rama base: la que integre la Fase 2 de esta épica (Ciclo académico y aprobación)
---

# Spec — Frontend, bandeja y detalle de oferta

**Este documento es solo diseño.** Cablea 4 de las 10 pantallas de Oferta académica de [[Diseño UI - Vidrio Líquido]] contra el backend nuevo de las Fases 1 y 2 de esta épica. Asume la Fase 1 de la Épica 1 (fundación técnica) ya mergeada. No incluye el wizard de alta/modificación — eso es la Fase 4 de esta épica.

## Pantallas

### 1. Preceptor · Oferta académica (bandeja de ciclos)
Mockup: [[Preceptor · Oferta académica (bandeja de ciclos)]].
- **Datos**: `GET /academic-offering-cycles?program={id}` por cada carrera (o el equivalente que agregue el backend si expone un listado global en vez de por-carrera — verificar contra la implementación real de la Fase 2, la spec de esa fase deja el endpoint como `?program=`/`?course=` filtrado, no global). Tabs Carreras/Cursos cambian el filtro. El link "Ver ciclos anteriores" trae los ciclos con `status IN (APPROVED, REJECTED, CLOSED)` de esa misma carrera (el listado por defecto muestra solo el ciclo `DRAFT`/`PENDING_APPROVAL`/`APPROVED` más reciente).
- **Navegación**: fila de Carreras → **Detalle de carrera** (pantalla 2). Fila de Cursos → **Detalle de curso** (pantalla 3). Botón "Iniciar alta de ciclo" → wizard, Fase 4 de esta épica.
- **Criterios de aceptación**: los 4 estados (`DRAFT` se muestra como "En construcción" — no en el mockup original, revisar si hace falta ese badge además de los 3 que sí están: Pendiente de aprobación/Aprobado · En curso/Cerrado — o si un ciclo `DRAFT` simplemente no aparece en la bandeja hasta que se envía a aprobación, a definir en la implementación) usan colores semánticos consistentes con el resto del sistema. Una carrera sin ningún ciclo todavía no rompe la bandeja (fila ausente, no vacía con error).

### 2. Preceptor · Detalle de carrera (materias)
Mockup: [[Preceptor · Detalle de carrera (materias)]].
- **Datos**: comisiones del ciclo seleccionado — listar las `SubjectSection` vinculadas a ese `academicOfferingCycleId` (necesita que el backend de Fase 2 exponga esta relación en una respuesta de listado, ej. `GET /academic-offering-cycles/{id}/sections` — si no existe, es un gap a sumar sobre la Fase 2 antes de poder terminar esta pantalla).
- **Interacción**: la pantalla es **solo lectura** (decisión de diseño explícita, no hay edición inline en la tabla). El lápiz de cada fila navega al flujo de modificación (Fase 4 de esta épica, precargado con los datos de esa comisión). El toggle "Lista / Calendario" cambia a la pantalla 4 (Calendario), pasando el `cycleId`/`classroomId` de contexto.
- **Criterios de aceptación**: el banner de advertencia sobre re-aprobación (visible solo si el ciclo está `APPROVED`) coincide con el comportamiento real del backend (decisión 7 de la Fase 2: modificar una comisión de un ciclo aprobado la marca `pendingApproval=true` a ella sola). Una comisión con `pendingApproval=true` se distingue visualmente en la lista (badge, ya sugerido en el mockup con fondo `--accent-soft`).

### 3. Preceptor · Detalle de curso
Mockup: [[Preceptor · Detalle de curso]].
- **Datos**: a diferencia de la pantalla 2, un curso no tiene lista de materias — trae directo los datos de SU comisión (modalidad, docente, aula/horario si es presencial, cupo, duración). Requiere que la respuesta del backend distinga modalidad Presencial/Virtual — **campo no definido todavía en ninguna spec de backend de esta épica, agregar como campo del ciclo o de la comisión antes de poder completar esta pantalla** (gap a resolver, probablemente sumándolo a la Fase 2 como un campo `modality` en `AcademicOfferingCycle` o en `CourseSubjectSection`).
- **Criterios de aceptación**: si la modalidad es Virtual, los campos Aula/Día y horario no se muestran (ni vacíos ni "—" — directamente ausentes de la grilla de key-value, coherente con que un curso virtual nunca tuvo esos datos).

### 4. Preceptor · Calendario (vista secundaria)
Mockup: [[Preceptor · Calendario (vista secundaria)]].
- **Datos**: `GET /terms/{id}/classrooms/availability` (Fase 1) para la lista de aulas con su conteo de libres, y las franjas ocupadas de la aula seleccionada (`GET /classrooms/{id}/schedule?term={id}` o el endpoint equivalente que exponga las franjas de una aula puntual — verificar si la Fase 1 ya lo cubre o si hace falta sumarlo).
- **Criterios de aceptación**: **no es la pantalla principal** — solo se llega desde el toggle "Calendario" del Detalle de carrera (pantalla 2), nunca es un destino directo desde la bandeja. El selector de aula es una lista buscable (filtro de texto client-side sobre la lista ya cargada, no un nuevo request por tecla) — no tabs, para que escale a 20+ aulas sin degradar la UI.

## Verificación (cuando se implemente)

- Navegar bandeja → Detalle de carrera → Calendario → volver (breadcrumbs/links "Volver a X" en cada paso, sin romper el historial del navegador).
- Un ciclo con 0 comisiones cargadas (recién iniciado, antes de pasar por el wizard) no debería aparecer clickeable desde la bandeja de la misma forma que uno con comisiones — a definir el tratamiento exacto en la implementación.
- Las 4 pantallas navegables sin ningún modal, consistente con el resto del sistema de diseño.
