---
estado: borrador, sin aprobar
fecha: 2026-11-04
---

# Elegir aula y horario — benchmark y patrones

Artifact comparativo (3 patrones, datos de ejemplo): https://claude.ai/artifact/PxoTWgLNLN9QqsbzDGYpRW
Contexto previo: [[Turnos, módulos y horarios - propuestas]] (modelo híbrido C, turno estructurado, id MAT1-2026C1-01; no se discuten acá).

Gabriel (4-nov): el mockup "Disponibilidad de aula y horario" no deja claro en qué aula estoy ni qué aulas tengo disponibles. Este documento compara cómo lo resuelven otros productos.

## 1. Benchmark (principios, no capturas)

Limitación: se leyeron páginas de ayuda y documentación; no se vieron las pantallas reales de los productos, salvo lo que describe el texto.

| Producto | Qué hace | Principio útil | Fuente |
|---|---|---|---|
| Outlook, Buscador de salas | Panel lateral: filtra por edificio, capacidad, piso y equipamiento; cada sala lista su disponibilidad | Primero criterios, después lista de salas con estado | https://support.microsoft.com/outlook/use-the-scheduling-assistant-and-room-finder-for-meetings-in-outlook |
| Outlook, Asistente de programación | Una fila por asistente y por sala sobre una línea de tiempo; celdas por color según disponibilidad | Todas las filas con la franja propuesta cruzándolas | misma fuente; guía de universidad: https://help.illinoisstate.edu/technology/support-topics/communication-and-collaboration-tools/calendar/using-the-scheduling-tool-in-outlook |
| 25Live (CollegeNET) | Vista de disponibilidad diaria y semanal, matriz de espacios ordenada por capacidad, casilla blanca = libre; guías recomiendan sala igual o apenas mayor al cupo | Orden por capacidad, "mejor ajuste", espacio en blanco = libre | https://www.undergradstudies.pitt.edu/searching-open-classrooms-25live y https://studentdocs.ucr.edu/ucrbanner/25LivePro-How_to_Run_Space_%20Avail_Matrix_111919.pdf |
| Untis (horarios escolares) | Al arrastrar una clase pinta las celdas posibles en verde y las que fallan por el aula en violeta; el detalle dice si choca docente, grupo o aula | Feedback de choque mientras se arrastra, con la causa | https://webhelp.untis.at/HTML/WebHelp/uk/untis/mpstunden_verschieben.htm |
| Skedda | Mapa de espacios con control de hora; elegir fecha y hora marca los libres; filtro por tamaño y equipamiento | Elegir cuándo primero, ver después qué sirve | https://www.skedda.com/platform/room-scheduling-software |
| Google Calendar | Pestaña Salas con lista; sin filtro de capacidad (algunas organizaciones la meten en el nombre) | Antipatrón: la capacidad no se puede filtrar | https://it.stonybrook.edu/help/kb/booking-a-roomresource-in-google-calendar |
| DHTMLX Scheduler | Vista Timeline con recursos (salas) como filas, arrastre entre filas | Aulas como filas | https://dhtmlx.com/docs/products/dhtmlxScheduler/ |
| FullCalendar | `eventOverlap` bloquea el solape al arrastrar o redimensionar | El choque se impide en el gesto | https://fullcalendar.io/docs/eventOverlap.md |
| Banner / Ad Astra | Patrones de reunión fijos; Ad Astra muestra % de ocupación de cupo para asignar sala | Cupo contra capacidad como porcentaje | https://reg.uga.edu/faculty-staff/course-scheduling/banner-course-scheduling-time-period-table y https://aais.com/solutions/room-scheduling-space-management |

No se pudo verificar: Robin, Teem/Eptura, Condeco, Workday Student, Bryntum (no hubo documentación con esos detalles), aSc Timetables (la ayuda no mostró el comportamiento) ni Notion Calendar.

## 2. Los tres patrones

1. **Grilla semanal del aula**: pastillas con las aulas y su estado; debajo la semana del aula elegida (Lun a Vie) con bloques ocupados y mi comisión arrastrable. Inspirado en Untis y 25Live semanal.
2. **Buscador de aula**: día, módulo/hora de inicio y cupo; la lista ordena libres primero, marca "mejor ajuste", muestra quién ocupa las demás y barra de capacidad con marca en el cupo. Inspirado en Outlook Room Finder, Skedda y 25Live.
3. **Línea de tiempo del día**: aulas como filas, eje horizontal con módulos (carrera) o pasos de 15 min (curso), banda vertical con mi franja. Inspirado en Asistente de programación, DHTMLX y 25Live diario.

Los tres muestran el modelo híbrido (módulos M1–M6 con zona "fuera de grilla" 12:00–12:30 para carrera; 15 min para curso), el turno Mañana, y los estados normal, con choque y cargando. Datos de ejemplo: Matemática I (MAT1-2026C1-01, 3 módulos, cupo 28) y Excel Intermedio (XLS2-2026C1-01, 10:00–11:30, cupo 18); choque real con Álgebra en Aula 101; Aula 201 ocupada por Inglés Técnico en el 2.º cuatrimestre (no solapa).

## 3. Cómo responde cada patrón las cinco preguntas

| Pregunta | 1. Grilla semanal | 2. Buscador | 3. Línea de tiempo del día |
|---|---|---|---|
| Qué aulas están disponibles | Pastillas con estado; se mira un aula por vez | Respuesta directa: lista ordenada | De un golpe: banda cruza todas las aulas |
| Qué hay en cada aula en la semana | La mejor: semana completa, quién y fechas | Solo la franja buscada | Un día por vez, todas las aulas |
| Dónde está mi comisión | Bloque dentro de la grilla | Solo texto | Banda y bloque en la fila |
| Por qué choca | Bloque rojo y aviso con comisión, horario, fechas | Tarjeta con ocupante y fechas | Bloque rojo en la fila elegida y aviso |
| Capacidad contra cupo | Lugares en la pastilla y aviso | La mejor: barra con marca del cupo y filtro | Lugares y estado por fila |
| Datos | Ocupación por aula y semana (nuevo) | `GET /terms/{id}/classrooms/availability` ampliado con capacidad, ocupante y solape | Ocupación de todas las aulas por día (nuevo) |
| Costo | Alto | Bajo | Medio |
| Mobile | Regular | Muy bueno | Bueno, con scroll lateral |

Endpoint nuevo necesario para los patrones 1 y 3: ocupación por aula y rango de fechas. Hoy `ClassroomAvailabilityReader` y `SectionConflictChecker.findOccupyingSlots` solo responden libre/ocupada para una franja; hay que exponer los slots con comisión, código, tipo y fechas del período. La respuesta es chica (slots de un período), sin necesidad de paginar.

## 4. Revisión de ux-advisor (4-nov) y qué se incorporó
- Teclado: se agregó movimiento del bloque con flechas (incorporado). Pendiente en versión real: selectores de día, hora y aula visibles también en los patrones 1 y 3.
- Estado no solo por color: glifos ✓ ! × en estados (incorporado parcialmente).
- "Capacidad mínima" confundía filtro con cupo: ahora el campo se llama "Cupo de la comisión" (incorporado). Decisión abierta: ¿se necesita un filtro de capacidad separado del cupo?
- Mobile: en pantallas táctiles el arrastre se desactiva y se coloca tocando; en producción la grilla semanal debería pasar a un día por vez (pendiente).
- Copy: "Chica" pasó a "Cupo insuficiente", "Confirmar de todos modos" (incorporado).
- Pendiente sin tocar: regiones `role="status"` persistentes, `radiogroup` en vez de `aria-pressed` para elección única, estilo distinto entre "mi comisión" y "otro período".

## 5. Recomendación (borrador, la decisión es de Gabriel)
Patrón 2 como base de la selección (responde la pregunta 1 directo, es el más accesible y barato, reusa el endpoint de disponibilidad) más el patrón 3 como "ver el día" para escritorio. El patrón 1 solo si hace falta editar la semana de un aula; es el más caro en accesibilidad y mobile.

## 6. Preguntas abiertas
- Aula con capacidad menor al cupo: ¿bloquea o solo advierte? El mockup advierte y deja "Confirmar de todos modos".
- ¿La zona 12:00–12:30 (fuera de grilla) se puede usar en cursos? El mockup dice que sí.
- No se vio el render real del mockup en pantalla (el navegador integrado no abrió el archivo local).


## Actualización 4-nov: decisión
Gabriel eligió buscador de aula como base + línea de tiempo de solo lectura (escritorio). Rehecho en [[Preceptor · Disponibilidad de aula y horario]] (estado: mockup en revisión): https://claude.ai/artifact/VDCC7Fj3ir6fmdzxeaqjkB. El Artifact comparativo queda como referencia histórica; no se rehizo.
