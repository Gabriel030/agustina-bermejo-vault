# PR-04 Oferta académica (bandeja) - Ángulo B (producto → backend)

Base verificada: `origin/develop`. Pantalla: `frontend/src/features/academic-structure/pages/PreceptorOfertaAcademica.jsx` (ruta `/preceptor/oferta-academica`, registrada en `features/academic-structure/routes.jsx:34`, solo rol preceptor). No se corrió la app.

## Qué hay hoy
- Título, botón "Iniciar alta de ciclo" (`:134-136`), buscador por nombre en cliente, tabs Carreras / Cursos (`:17`, tab en la URL `:107,116`).
- Datos: `GET /programs?status=ACTIVE` y `GET /courses?status=ACTIVE` (`hooks/useCatalogo.js:7-13`); cada fila hace su propio `GET /academic-offering-cycles?programId=` o `?courseId=` (`PreceptorOfertaAcademica.jsx:30-47,69-70`), es decir 1 + N pedidos.
- Cada fila muestra nombre, años o duración y UN badge de estado de ciclo: el primero (más reciente por `createdAt DESC`, `AcademicOfferingCycleReader.java:48-52`) entre APPROVED / PENDING_APPROVAL / DRAFT (`:47,70`). Un ciclo REJECTED o CLOSED no produce badge (el estado está definido en `:22-28` pero se excluye al elegir).
- La fila no dice de qué período es el ciclo, cuántas comisiones tiene, ni cuántos inscriptos. `AcademicOfferingCycleResponse` trae `termName`, `createdByName`, `decidedAt`, `rejectionReason` pero no cantidad de comisiones, cupos ni inscriptos.
- Modalidad: `ProgramResponse.teachingMode` y `CourseResponse.teachingMode` existen (`ProgramResponse.java`, `CourseResponse.java`) y la pantalla no los muestra.

## Qué necesita el preceptor al entrar
Preguntas del rol: (1) "¿Qué ofertas todavía no tienen ciclo armado para el próximo período?", (2) "¿Qué tengo en borrador o me rechazaron y debo retomar?", (3) "¿Qué está esperando al Director?", (4) "¿Cómo viene la inscripción de lo que ya está aprobado?", (5) "¿Hay cambios de comisión pendientes?". Hoy la pantalla responde solo "¿cuál es el estado del ciclo más reciente de cada carrera?", y obliga a entrar al detalle para cualquier otra respuesta. Referencias de mercado (planificadores de oferta de SIS universitarios, tableros de aprobaciones tipo kanban): tablero por estado con acciones en línea, alerta de "sin planificar" por período y trazabilidad de quién decidió y por qué. No se tomó de una fuente pública específica. Ver 25.D en la nota de la Épica 25.

## Lista priorizada
| # | Qué | Archivo:línea | Valor | Backend | Esfuerzo | Riesgo | Dependencias |
|---|---|---|---|---|---|---|---|
| 1 | Bandeja por estado: resumen arriba con conteos "En construcción / En revisión / Rechazados / Aprobados" y atajo a lo que hay que retomar; filtro por estado y por período. Corrige que un ciclo rechazado hoy desaparece (sin badge) | Front: `PreceptorOfertaAcademica.jsx:47,70` (excluye REJECTED). Backend: `GET /academic-offering-cycles?status=` ya filtra (`AcademicOfferingCycleController.java:82-90`), pero la pantalla no lo usa | Muy alto: es la función de "bandeja" que el nombre promete | Listo (filtro por `status`); el listado completo sin filtros también (`findAll`, `AcademicOfferingCycleReader.java:58`) | M | Bajo; el listado `findAll` no tiene paginación (ver #8) | Se funde con Q-08 de Épica 28 (retomar DRAFT/REJECTED con motivo) |
| 2 | Un solo pedido en vez de 1 + N, y fila que dice período, estado y motivo de rechazo del ciclo vigente | Front: un `useCiclos` por fila (`:30-47,69-70`). Backend: `GET /academic-offering-cycles` sin filtro trae todos con `termName`, `rejectionReason` | Alto: velocidad (25.A) y datos que hoy se pierden | Listo: pedir una vez y agrupar por `programId`/`courseId` en el front; mejor aún un endpoint que devuelva el ciclo vigente por oferta | S front (agrupar) / M si se quiere endpoint | Bajo; crece con el historial de ciclos | Medición base A0 (Épica 25) |
| 3 | Alerta "sin ciclo para el período": ofertas activas sin ciclo APPROVED/PENDING/DRAFT en el período abierto o próximo | Front: no existe. Backend: se deduce de ciclos + `GET /terms` (`TermController.java:90`, `TermResponse` con fechas e inscripción) | Muy alto: evita que una carrera quede sin oferta el día que abre la inscripción | Parcial: derivable en el front con ciclos + términos; falta definir qué es "período a planificar" | M | Medio: regla de negocio ambigua | Decisión de Gabriel: qué período cuenta como "a planificar" |
| 4 | Cuenta de comisiones y de inscriptos/cupo por ciclo aprobado (cuánta oferta hay y cuánta se llenó) | Front: no existe. Backend: `CycleSectionResponse` tiene `capacity` (`GET /academic-offering-cycles/{id}/sections`) pero no inscriptos; roster en `StaffSectionRoster` (ruta `routeTable.test.jsx.snap:76`) | Alto: decide abrir/cerrar comisiones y detecta vacías | Parcial: falta `sectionCount`, `totalCapacity`, `enrolledCount` en `AcademicOfferingCycleResponse` | M (backend M + front S) | Medio: consulta agregada, N+1 en backend | #2 |
| 5 | Modalidad visible por fila y filtro: Presencial / Híbrida / Online | Backend: `teachingMode` en `ProgramResponse`/`CourseResponse`; front no lo usa | Medio-alto (con Modalidad de cursada, la modalidad define aula, enlace y reglas) | Listo | S | Bajo; depende de que Fase 1 de Modalidad haga el campo obligatorio | Épica 4 Modalidad Fase 1 y 3 |
| 6 | Notificación al preceptor cuando el Director aprueba o rechaza un ciclo, y al Director cuando se envía uno | Backend: sin eventos en `usecase/cycle/` (ni `publishEvent` ni listener de ciclo en `notification/`); solo hay notificaciones de aprobación de matrícula (`EnrollmentEventsNotificationListener.java:38-44`) | Alto: hoy el preceptor tiene que reabrir la bandeja para enterarse | Falta: eventos `CycleSubmitted/Approved/Rejected` y listener (patrón Outbox ya existe) | M | Medio: módulo `notification` y contrato de eventos | Épica 18 (modularización), I-03 de Épica 28 |
| 7 | Acción en la fila: "Retomar borrador", "Ver motivo de rechazo", "Crear ciclo para esta carrera" (con la oferta ya elegida) en lugar de ir al detalle y luego al botón global | Front: la fila solo navega al detalle (`:52,75`); el botón global ignora la oferta (`:134`) | Alto | Listo (rutas y endpoints existen) | S-M | Bajo | #1, Q-08 |
| 8 | Paginación/orden y "ver ofertas inactivas": hoy solo `status=ACTIVE`; no se puede ver una carrera dada de baja que aún tiene ciclo | Front: `useCatalogo.js:7-13`. Backend: `GET /programs` y `/courses` sin paginación (`ProgramController.java:67-70`) | Bajo-medio | Parcial: filtro `status` existe, paginación falta | S | Bajo | Ninguna |
| 9 | Pedidos de cambio de comisión pendientes (`modification-request`) visibles en la bandeja | Backend: `POST /subject-sections/{id}/modification-request` y `CycleSectionResponse.pendingModification` solo por ciclo (`AcademicOfferingCycleController.java:132`) | Medio-alto | Parcial: no hay listado transversal "propuestas pendientes"; hay que agregarlo | M | Bajo | I-03 de Épica 28 |
| 10 | Estados vacíos y orientación: sin carreras activas, sin resultados de búsqueda y sin ciclos con mensajes distintos y acción; error de carga con reintento | Front: un solo `EmptyState` genérico (`:97-100`); no hay estado de error | Medio | No | S | Ninguno | Épica 24 |
| 11 | Accesibilidad y móvil: fila como `<button>` con badge sin texto accesible largo, resultado de búsqueda sin `aria-live`, buscador sin label visible | Front: `:49-64`, `:119-130` | Medio | No | S | Ninguno | Épica 25.E |

## Modalidad de cursada
La pantalla hoy no depende de la modalidad. Con Modalidad de cursada (spec escrita el 4-nov, pendiente de decisiones) conviene mostrarla por fila (#5). Los ciclos pasan a guardar un snapshot de la modalidad (Fase 1), por lo que el filtro por modalidad sería sobre el ciclo, no sobre la oferta.

## Facturación
No depende de facturación. Las fechas de inscripción vienen de `TermResponse` (módulo académico), no del motor de cuotas (pausado).

## Top 3 por valor
1. #1 Bandeja por estado con conteos y rechazados visibles (y #7 acciones en la fila): hoy un ciclo rechazado desaparece de la vista.
2. #3 Alerta de oferta sin ciclo para el período: evita quedarse sin oferta cuando abre la inscripción.
3. #6 Notificaciones del ciclo de aprobación (preceptor y Director): hoy no existen y el flujo depende de entrar a mirar.

## Huecos de backend
- Eventos y notificaciones de ciclo enviado, aprobado, rechazado (#6).
- `sectionCount`, `totalCapacity`, `enrolledCount` y ciclo vigente por oferta en la respuesta del listado (#2, #4).
- Listado transversal de propuestas de modificación pendientes (#9).
- Regla de "período a planificar" (#3) y paginación del listado de ciclos y de ofertas (#8).

## No verificado
No se corrió la app ni los tests. No se midió el costo real del 1 + N (requiere Épica 25 A0). No se verificó que `findAll` de ciclos tenga volumen problemático (hoy es sin datos productivos). La existencia de otros consumidores de `status=` en el front se verificó solo por `git grep` de `useCiclos(`.

## Decisiones para Gabriel
1. ¿Qué período se considera "a planificar" para la alerta de oferta sin ciclo (siguiente al vigente, el que tiene inscripción próxima, ambos)?
2. ¿El preceptor debe recibir notificación por email/push o solo en la app al aprobar/rechazar un ciclo?
3. ¿Se muestra al preceptor la ocupación (inscriptos/cupo) o eso queda para administrativo/director?
