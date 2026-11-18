---
proyecto: agustina-bermejo-app
tipo: índice de épica
estado: en curso (83 % sin verificar, relevado el 14-nov-2026; ver Tablero de control)
---

# Épica 3 — Paneles operativos de staff

Las 4 pantallas de staff que no son "Oferta académica" (esa es su propia épica, la Épica 4, por el tamaño y por depender de backend nuevo): Docente, Preceptor · Mesa de examen, Administrativo · Facturación, Director · Aprobaciones. Las cuatro mapean a backend **ya existente** (Fases 2/3/4). Depende únicamente de la Fase 1 de la **[[Épica 1 - Login y autenticación]]**.

## Fases de esta épica

Se separó una fase por rol — cada una es autocontenida (una sola pantalla, un solo layout ya definido en la fundación técnica) y ninguna depende de las otras, así que un agente distinto puede tomar cada una en paralelo.

1. 🔲 **[[Spec - Docente, tomar asistencia]]**. **Diseñada, todavía no implementada.**
2. 🔲 **[[Spec - Preceptor, mesa de examen]]**. **Diseñada, todavía no implementada.**
3. 🔲 **[[Spec - Administrativo, facturación]]**. **Diseñada, todavía no implementada.**
4. 🔲 **[[Spec - Director, aprobaciones]]**. **Diseñada, todavía no implementada.**
5. 🔲 **[[Spec - Docente, configuración de evaluación y mesas]]**. **Sin mockup, gap de backend confirmado.** Cierra el pendiente ya anotado en la Fase 1 ("setear fecha de parciales, definir notas de finales") — encontrado durante la Épica 2 Fase 2 (Alumno · Mis carreras, PR #30): hoy ni `SubjectSectionController` ni `ExamBoardController` aceptan el rol `DOCENTE`, así que un Docente no tiene forma de configurar TPs/parciales/llamados de su propia comisión.

## Próximos pasos

Las 4 primeras fases son independientes entre sí y de la Épica 2 (Autoservicio del alumno) — todas dependen únicamente de la Épica 1, Fase 1. Se pueden repartir entre varios agentes en simultáneo sin coordinación adicional. La Fase 5 conviene diseñarla (mockup) después de la Fase 1, ya que comparte pantalla/rol Docente.


## Mockups pendientes de aprobación (2-nov, prueba #465)
- [[Docente · Carga de notas]]
- [[Preceptor · Inscriptos de una comisión]]
