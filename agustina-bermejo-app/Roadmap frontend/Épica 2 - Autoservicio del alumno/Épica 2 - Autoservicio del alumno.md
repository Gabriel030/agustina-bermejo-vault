---
proyecto: agustina-bermejo-app
tipo: índice de épica
estado: en curso (40 %, relevado el 14-nov-2026; ver Tablero de control)
---

# Épica 2 — Autoservicio del alumno

Las 9 pantallas del rol Alumno de [[Diseño UI - Vidrio Líquido]], cableadas contra el backend **ya existente** (Fases 2/3/4 del backend, todas mergeadas). Es la épica de mayor valor con menor riesgo de todo el roadmap: casi ninguna pantalla necesita backend nuevo. Depende únicamente de la Fase 1 de la **[[Épica 1 - Login y autenticación]]**.

## Fases de esta épica

1. 🔲 **[[Spec - Núcleo académico del alumno]]** — Inicio, Mi carrera, Detalle de materia, Inscribirme a materias, Mis cursos. El corazón del autoservicio: ver el estado académico propio y poder inscribirse. **Diseñada, todavía no implementada.**
2. 🔲 **[[Spec - Seguimiento y perfil del alumno]]** — Asistencia, Notas (historial completo), Mesas de examen, Opciones. Seguimiento del progreso y configuración personal — depende de que la Fase 1 ya tenga resuelta la navegación entre materias. **Diseñada, todavía no implementada.**
3. 📋 **[[Fase 2.3 - Backend, progreso curricular del alumno]]** — Endpoints de cálculo de avance: % de plan completado, créditos acumulados, materias aprobadas/pendientes/en curso, proyección de egreso. Depende de [[Épica 10 - Gestión académica]] completa. **Sin spec todavía.**
4. 📋 **[[Fase 2.4 - Frontend alumno, mapa curricular y progreso]]** — Vista interactiva del plan de estudios con el estado de cada materia para ese alumno: aprobada (con nota), en curso, desbloqueada (puede inscribirse), bloqueada (le falta prerequisito). Incluye barra de progreso general y créditos acumulados. Depende de Fase 2.3. **Sin spec todavía.**

## Por qué separadas así

La Fase 1 agrupa las pantallas que giran alrededor de "¿qué estoy cursando y cómo voy?" — son las que un alumno necesita el primer día. La Fase 2 agrupa seguimiento más detallado (asistencia clase por clase, historial completo de notas, mesas de examen) y configuración de cuenta, que tiene sentido después de que la navegación básica ya funcione — **Detalle de materia** (Fase 1) es el punto de entrada natural hacia Asistencia y Notas de esa materia puntual.

## Gaps de backend a resolver dentro de esta épica

Verificados contra el código real (no asumidos) — el desglose completo está en cada spec de fase, resumen acá:

- Falta `GET /me/course-enrollments` (autoservicio de inscripciones a `Course`, hoy solo existe la versión staff) — bloquea **Mis cursos**, Fase 1.
- Falta confirmar si existe un endpoint de "cambiar mi contraseña estando logueado" (distinto del flujo de recuperación por token) — bloquea esa sub-sección de **Opciones**, Fase 2.
- El resto de los gaps son menores y no bloquean el arranque — ver detalle en cada spec.

## Próximos pasos

Puede avanzar en paralelo con la **[[Épica 3 - Paneles operativos de staff]]** — ninguna de las dos depende de la otra, ambas solo de la Épica 1.
