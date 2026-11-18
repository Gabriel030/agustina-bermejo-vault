---
proyecto: agustina-bermejo-app
tipo: fase
estado: 5a en implementación (rama feat/section-shift-and-code, agente a50fb1938e8a8361c); 5b-5d pendientes
plan: "[[Plan de implementación - Modalidad de cursada]]"
---

# Fase 5 — Turno, identificador de comisión y modelo de horarios híbrido

Decisiones de Gabriel del 4-nov-2026 (D-MOD-8 a D-MOD-13, ver tabla en el plan). Se agrega como fase nueva porque no cabe en las 4 originales sin inflarlas; toca las mismas entidades (`SubjectSection`, `CourseSubjectSection`, `SectionScheduleSlot`).

## 1. Depende de
- 5a (turno + identificador): independiente de Fases 1-2; ya se implementa. Migración: la elige el agente (mirar `origin/develop` y `origin/master`; si Fase 1 toma V175 antes, quien llegue segundo renumera, Flyway exige crecientes).
- 5b/5c: Fase 1 (franjas con `delivery`, `classroom_id` nullable) y 5a (rangos de turno).
- 5d (front): mockups aprobados (ver sección 7).

## 2. Turno estructurado (D-MOD-8)
- Enum `Shift`: `MORNING`, `AFTERNOON`, `EVENING`. Columna `shift` en `SubjectSection` y `CourseSubjectSection`.
- Rango horario **por instituto** (tabla de configuración): defaults 08:00–12:30, 13:30–18:00, 18:30–22:30. Lo configura el **DIRECTOR**. Validación: inicio < fin y **sin solapes** entre los tres turnos.
- Una comisión = un turno, **independiente de las franjas**; pero **cada franja debe caer dentro del rango del turno** de su comisión (error nuevo `SLOT_OUTSIDE_SHIFT`).
- El turno **nunca va dentro del identificador**.
- Comisiones existentes: backfill del turno a definir por el agente (propuesta: inferirlo de la hora de inicio de la primera franja; sin franjas, queda nulo y la comisión cae en "incompleta", ver Q2).

## 3. Identificador de comisión (D-MOD-9)
- Formato `<código materia>-<período>-<correlativo>`, ej. `MAT1-2026C1-01`. Generado, **solo lectura**, no aparece en requests.
- **Único por instituto**: restricción única en la base (`institute_id`, `code`) + generación con manejo de concurrencia (lock/secuencia por materia+período o reintento ante violación de unicidad; test de concurrencia obligatorio).
- El **nombre legible** se hereda de la materia/curso; **descripción** opcional.
- El campo `name` actual **se conserva sin cambios de contrato**; el código es un campo nuevo aditivo en las respuestas.

## 4. Modelo de horarios híbrido (D-MOD-10)
- **El dato sigue siendo inicio/fin**: no cambian V62 ni `findOccupyingSlots`. La grilla es **regla de validación**, no de almacenamiento.
- **Carreras**: grilla de módulos del instituto. Módulo de **40 min** por defecto, configurable por instituto; **recreos configurables**; materia **mínimo 2 h**; franja = **módulos contiguos**.
- **Cursos**: paso de **15 min**, sin mínimo.
- **Horarios existentes**: se validan contra la regla y se **listan los que no encajan**, sin reescribirlos (reporte de solo lectura para el director; no bloquea lo ya cargado, sí valida altas y ediciones nuevas).

## 5. Endpoints para elegir aula y horario (D-MOD-11)
- Ampliar `GET /terms/{id}/classrooms/availability` con: **capacidad**, **ocupante** (comisión/código) y **solape**. Cambio aditivo.
- **Endpoint nuevo** de ocupación por aula y día: devuelve por franja la comisión, su código, el tipo (carrera/curso) y las fechas del período; alimenta la línea de tiempo. Agregar a `authorization-matrix.csv` y al catálogo OpenAPI.

## 6. UI de selección (D-MOD-12)
- **Buscador de aula** como base (accesible, mobile) + **línea de tiempo del día** como vista de escritorio. Cupo vs aula: **bloquea en presencial, solo advierte en híbrida** (Q4 decidida).

## 7. Mockups
- "Preceptor · Editar comisión" v2 (https://claude.ai/artifact/T8sb2rc4zkxV8qXPJMpCyG): **aprobado** con turno y nomenclatura.
- "Disponibilidad de aula y horario": **en rehacer**; sin aprobación no se codifica 5d ni la parte de selección de Fase 3b.

## 8. PRs, tamaño y tokens
| PR | Contenido | Estado | Tokens est. |
|---|---|---|---|
| 5a | Turno + identificador (back) + config de rangos por instituto | en implementación | ya presupuestado por el agente (~100k, tope 150k) |
| 5b | Config de módulos/recreos + validador híbrido + reporte de horarios que no encajan | bloqueado por Q-grilla (ver 10) | ~80k |
| 5c | Availability ampliado + endpoint de ocupación por aula/día | desbloqueado tras Fase 1 | ~70k |
| 5d | Front: buscador + línea de tiempo + turno/código en editar comisión | espera mockup de disponibilidad | ~100k |

Total agregado a la feature: ~350k (el plan pasa de ~700-800k a ~1.05-1.15M con revisiones).

## 9. Riesgos
1. Colisión de numeración Flyway entre 5a y Fase 1 (reconfirmar V antes de abrir PR).
2. Carrera de concurrencia en el correlativo del identificador (restricción única es la red de seguridad; test obligatorio).
3. Backfill de turno ambiguo en comisiones sin franjas.
4. Regla de módulos rechaza horarios reales ya cargados: por eso se listan y no se reescriben; la validación solo corre en altas/ediciones.
5. Franja fuera de turno puede romper fixtures de Karate/Bruno/seed: actualizarlos en el mismo PR.
6. Endpoint de ocupación puede ser pesado (todas las aulas x día): paginar/filtrar por aula y fecha; medir antes de cachear.

## 10. Preguntas abiertas de esta fase
Configuración de los rangos de turno por instituto (¿pantalla propia del director o solo semilla?); **quién configura la grilla de módulos** (director vs admin de plataforma); duración 40/45 (default 40 decidido, falta confirmar si hay caso con 45), recreos dentro o fuera del módulo; ¿materia partida en dos bloques el mismo día?; ¿2 h mínimas fijas o por materia?; ¿curso puede cruzar el límite de turno? (las preguntas 1-3 y 6-8 de [[Turnos, módulos y horarios - propuestas]] que no fueron resueltas arriba).
