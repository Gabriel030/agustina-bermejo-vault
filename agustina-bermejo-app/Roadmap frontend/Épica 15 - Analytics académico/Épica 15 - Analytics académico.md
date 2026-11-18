---
proyecto: agustina-bermejo-app
tipo: plan de implementación
épica: 15
estado: sin spec (a definir)
---

# Épica 15 — Analytics académico

## Concepto

Dashboard analítico para el DIRECTOR que responde preguntas estratégicas sobre la oferta y el rendimiento académico: ¿qué materias frenan más alumnos?, ¿cuánto tarda una cohorte en egresar?, ¿cuál es la tasa de retención por carrera?

Presente en sistemas avanzados (Ellucian Analytics, Workday Student, EAB Navigate). Diferenciador en el mercado LATAM — SIU Guaraní cubre reportes básicos pero no tiene analytics interactivo.

## Depende de

- [[Épica 10 - Gestión académica]] completa.
- [[Épica 2 - Autoservicio del alumno]] Fases 3 y 4 (progreso curricular) — algunos endpoints de analytics se construyen sobre la misma lógica de avance.
- Suficiente historial de datos (cohortes con alumnos reales que hayan avanzado en el plan).

## Tabla de fases

| Fase | Contenido | Tipo |
|---|---|---|
| [[Fase 15.1 - Backend, endpoints de analytics académico]] | Endpoints: tasa de retención por cohorte, tiempo promedio a egreso, materias con mayor tasa de reprobación o bloqueo curricular, distribución de avance por cohorte | Backend |
| [[Fase 15.2 - Frontend director, dashboard de analytics académico]] | Visualizaciones interactivas: gráfico de funnel de cohorte, ranking de cuellos de botella, proyección de egresos, comparación entre cohortes | Frontend |

## Métricas clave a implementar

| Métrica | Descripción |
|---|---|
| **Tasa de retención por cohorte** | % de alumnos que siguen activos al final de cada año respecto al total de ingresantes |
| **Tiempo a egreso** | Distribución de la cantidad de años que tardan los alumnos en completar la carrera |
| **Cuellos de botella curriculares** | Materias en las que se concentra la mayor proporción de alumnos con 0 aprobaciones o reprobaciones repetidas |
| **Tasa de avance curricular** | Distribución del % de plan completado por los alumnos activos de una cohorte |
| **Proyección de egresos** | Estimación de cuántos alumnos están en condiciones de egresar en los próximos 1-2 años, basado en su progreso actual |

## Lo que queda fuera de esta épica

- Alertas tempranas de riesgo de abandono (Early Alert) — nivel de sofisticación mayor, requiere modelo predictivo.
- Integración con herramientas de BI externas (Tableau, Power BI) — a evaluar si hay demanda.
- Analytics financiero — ya cubierto en [[Épica 8 - Gestión financiera avanzada (precios, mora y dashboard del Director)]].
