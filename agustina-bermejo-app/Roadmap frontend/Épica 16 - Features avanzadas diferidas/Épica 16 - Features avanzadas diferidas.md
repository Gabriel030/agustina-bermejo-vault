---
proyecto: agustina-bermejo-app
tipo: backlog diferido
épica: 16
estado: diferido (sin spec, sin fecha)
---

# Épica 16 — Features avanzadas diferidas

Esta épica registra funcionalidades que el mercado valida como importantes o diferenciadoras, pero que se difieren por alta complejidad de implementación, bajo volumen esperado en el corto plazo, o dependencia de otras épicas que todavía no están completas.

No tienen spec ni fecha. Se convierten en épicas propias cuando hay demanda concreta.

---

## Features diferidas

### 1. Versionado del plan de estudios (Catalog Year)

**Qué es:** Cada alumno queda ligado a la versión del plan de estudios vigente cuando ingresó. Si el plan cambia, los alumnos anteriores siguen bajo su versión original.

**Por qué es importante:** Estándar en todos los SIS serios (Banner, PeopleSoft, Workday, SIU Guaraní). Sin esto, un cambio en el plan de estudios afecta retroactivamente a alumnos en curso.

**Por qué se difiere:** Requiere un rediseño profundo de cómo se relacionan alumnos, inscripciones y plan de estudios. Afecta el cálculo de progreso curricular, el circuito de egreso y las equivalencias. Es el cambio de modelo más disruptivo del sistema. Implementar antes de tener volumen real de cambios de plan sería costo sin retorno.

**Referencia:** Decisión 6 del plan maestro de [[Épica 10 - Gestión académica]].

---

### 2. Circuito de egreso y titulación

**Qué es:** Verificación automática de que el alumno cumplió todos los requisitos del plan (materias aprobadas, créditos, etc.) antes de habilitar la tramitación del título. Genera el expediente de egreso y el diploma digital.

**Por qué es importante:** SIU Guaraní lo cubre. Sin esto, la verificación es manual y propensa a errores.

**Por qué se difiere:** Depende de que el progreso curricular ([[Épica 2 Fase 3]]) y el versionado de plan (feature 1 de esta épica) estén completos primero.

---

### 3. Micro-credenciales y badges digitales

**Qué es:** Credenciales parciales emitidas al completar módulos, cursos libres o agrupaciones de materias. Verificables digitalmente (ej. Open Badges, Credly).

**Por qué es importante:** Tendencia creciente en educación continua y posgrado. Workday y Canvas ya lo soportan.

**Por qué se difiere:** Requiere integrar con un estándar de badges externo y redefinir qué constituye una "credencial" en el modelo. Sin demanda explícita de alumnos aún.

---

### 4. Educación por competencias (CBE — Competency-Based Education)

**Qué es:** El alumno avanza por competencias demostradas, no por materias cursadas. Cada materia o actividad mapea a una o más competencias del perfil del egresado.

**Por qué es importante:** Tendencia global; Workday Student y Akari lo soportan. Útil para acreditaciones internacionales.

**Por qué se difiere:** Requiere rediseñar el modelo de evaluación completo. Solo aplica si la institución adopta explícitamente un enfoque CBE.

---

### 5. Workflow de cambios curriculares (Curriculog-style)

**Qué es:** Las modificaciones al plan de estudios (agregar/quitar materias, cambiar correlativas) pasan por un workflow de propuesta → revisión → aprobación institucional antes de entrar en vigencia. Control de versiones del catálogo.

**Por qué es importante:** Sistemas como Modern Campus Curriculum y Curriculog (Digarc) lo ofrecen. Asegura trazabilidad de los cambios del plan.

**Por qué se difiere:** El volumen de cambios al plan es bajo en instituciones chicas. La complejidad del workflow no justifica el esfuerzo hasta que la institución tenga procesos formalizados de revisión curricular.

---

### 6. Reconocimiento de aprendizajes previos (RPL / PLA)

**Qué es:** Un alumno puede acreditar conocimientos adquiridos fuera del sistema formal (experiencia laboral, cursos no formales) como equivalentes a materias del plan.

**Por qué es importante:** Banner y PeopleSoft lo soportan. Relevante para educación de adultos y posgrado ejecutivo.

**Por qué se difiere:** Variante avanzada de [[Épica 14 - Equivalencias y reconocimiento de créditos]]. Se implementa después de que el flujo de equivalencias estándar esté funcionando.

---

## Criterio para sacar una feature de este backlog

Una feature de esta épica pasa a tener su propia épica con spec cuando:
1. Hay una solicitud explícita de la institución (no especulativa), O
2. Una épica nueva la desbloquea (ej. circuito de egreso se desbloquea cuando progreso curricular esté completo), O
3. El volumen de datos real muestra que el problema se está volviendo operativo.
