---
proyecto: agustina-bermejo-app
tipo: spec (funcional + técnica en una nota)
estado: borrador para revisión de Gabriel (14-nov-2026); bloqueada por el mockup y por las preguntas de la sección 13
fecha: 2026-11-14
esfuerzo: M
prioridad: P1 (alta)
---

# Inicio del Director y del personal (tablero "qué hay que hacer hoy")

Índice: [[Indice]]. Hermanas: [[Spec - Analítica académica y de deserción]] (comparte el cálculo de riesgo de asistencia), [[Spec - Calendario académico unificado del alumno]].

> Formato: una sola nota por ítem con Parte A (funcional) y Parte B (técnica), por el tope de tamaño pedido para este lote. Si el ítem se aprueba para implementar, se puede partir en funcional/técnica sin cambiar contenido.

## Paso previo obligatorio (antes de escribir código)

1. Diseño por el agente `ux-advisor`.
2. Mockup como Artifact (skill `vidrio-liquido-mockup`, dirección B vigente) aprobado por Gabriel.
3. Recién ahí se codifica. Esta spec no define píxeles, solo contenido y contrato.

---

# Parte A — Funcional

## 1. Problema

Hoy los roles que no son alumno no tienen un Inicio. `frontend/src/routes/AppRouter.jsx:33-37` (`placeholderElement`) redirige `inicio` a la primera página real del rol. El Director entra directo a Alumnos o a la primera entrada del menú y tiene que ir pantalla por pantalla para saber qué le espera. La única bandeja agregada es `DirectorAprobaciones.jsx`, que dispara 5 consultas (egresos, excepciones, configuraciones de evaluación, ciclos de oferta y autorizaciones de facturación) y solo sirve al Director.

Un instituto espera abrir el sistema y ver, en una pantalla, "esto es lo que tengo que resolver hoy".

## 2. Usuarios

- Director (principal): aprobaciones, cierres, riesgos.
- Administrativo: trámites a verificar y emitir.
- Preceptor: solicitudes de ingreso y de asistencia, mesas próximas.
- Docente: clases de hoy, notas por publicar, cierres por confirmar.
- Dueño de la plataforma (`platform_admin`): fuera de alcance (ya tiene Módulos como primera pantalla).

## 3. Flujo

1. La persona entra, elige rol si tiene varios (`/elegir-rol`) y aterriza en `/{rol}/inicio`.
2. Ve tarjetas de tareas ordenadas por urgencia. Cada tarjeta muestra ícono, título corto, número grande y la antigüedad del más viejo (regla de `feedback_ui_poco_texto`: sin párrafos, las explicaciones en tooltip).
3. Tocar una tarjeta lleva a la pantalla existente que resuelve esa tarea, ya filtrada (por ejemplo `/administrativo/solicitudes-de-asistencia`).
4. Si no hay nada pendiente, estado vacío positivo ("Todo al día").
5. Si una fuente falla, solo esa tarjeta muestra error con reintento; el resto sigue visible (mismo criterio que `PendingCounter` en `DirectorAprobaciones.jsx:27-60`).

Tarjetas propuestas por rol (cada una existe hoy como pantalla; lo nuevo es agregarlas):

| Rol | Tarjetas |
|---|---|
| Director | Aprobaciones pendientes (por tipo, con total), cierres de comisión esperando acta, excepciones elevadas, alumnos en riesgo de asistencia (resumen), mesas de examen de los próximos 7 días, cambios de evaluación sin aprobar. Si facturación está ON: autorizaciones de facturación y alertas de corridas |
| Administrativo | Egresos por verificar, constancias solicitadas, solicitudes de ingreso, justificaciones y cambios de asistencia pendientes, cierres a aprobar (libro y folio), feriados faltantes del año. Si facturación está ON: morosos y emisión pendiente |
| Preceptor | Solicitudes de ingreso, solicitudes de asistencia, mesas próximas, ciclos de oferta en borrador |
| Docente | Comisiones con clase hoy y asistencia sin tomar, notas cargadas sin publicar, configuración de evaluación pendiente o rechazada, cierre de comisión por confirmar |

## 4. Alcance mínimo vs completo

- **Mínimo (recomendado para la primera entrega):** Director y Administrativo, con las tarjetas cuyo dato ya se puede contar hoy sin cálculo nuevo (aprobaciones, egresos, constancias, solicitudes de ingreso y asistencia, cierres, excepciones, evaluaciones, mesas próximas). Sin riesgo de asistencia.
- **Completo:** agrega Preceptor y Docente, la tarjeta de riesgo de asistencia (depende del agregado de la spec de analítica), tarjetas de facturación cuando el módulo está ON, y tarjetas configurables (ocultar/reordenar) por persona.

## 5. Criterios de aceptación

- Dado un Director con 3 egresos y 2 excepciones pendientes, cuando abre `/director/inicio`, entonces ve la tarjeta de egresos con 3 y la de excepciones con 2, y cada una navega a su bandeja.
- Dado un Administrativo, cuando abre Inicio, entonces no ve tarjetas de Director (cierres por aprobar solo aparece si su rol lo permite; ver endpoint `GET /commission-closures` que admite ADMINISTRATIVO y DIRECTOR).
- Dado que facturación está en OFF, cuando cualquier rol abre Inicio, entonces no aparece ninguna tarjeta de facturación (coherente con `routes/moduleGating.js`).
- Dado que la fuente de una tarjeta falla, entonces solo esa tarjeta muestra error y las demás cargan.
- Dado que no hay pendientes, entonces se ve el estado vacío positivo y no una pantalla en blanco.
- Dado un Docente, entonces solo cuenta sus comisiones (nunca las de otro docente).
- La pantalla hace una sola petición de datos al backend (hoy `DirectorAprobaciones` hace 5).

## 6. Fuera de alcance

Gráficos analíticos (van en la spec de analítica), personalización avanzada, notificaciones push, el Inicio del dueño de la plataforma, reemplazar la bandeja `Aprobaciones` (se mantiene como detalle).

---

# Parte B — Técnica

## 7. Contexto verificado (rama `origin/develop` 536254ea0)

- Redirección de Inicio: `frontend/src/routes/AppRouter.jsx:33-37`. Menú: `frontend/src/routes/roleMenu.js` (el ítem `inicio` existe para todos los roles).
- Bandeja actual: `frontend/src/features/workspace/pages/DirectorAprobaciones.jsx` (usa `useConfigsPendientes`, `useEgresosPendientes`, `useExcepcionesPendientes`, `useAuthorizationRequests`, `usePendingOfferCycles`).
- Endpoints que ya existen y sirven como fuente (controllers bajo `backend/src/main/java/com/red_escuela/backend/`):
  - `enrollment/controller/DirectorApprovalRequestController.java` — `GET /director-approval-requests?status` (solo DIRECTOR).
  - `graduation/controller/GraduationRequestController.java` — `GET /graduation-requests`, `verify-debt`, `approve`, `reject`.
  - `evaluation/controller/SectionEvaluationConfigController.java` — `GET /section-evaluation-configs`, `approve`, `reject`.
  - `enrollment/controller/ProgramEnrollmentApplicationReviewController.java:45` — `GET /program-enrollment-applications/pending`.
  - `attendance/controller/AttendanceJustificationController.java:30` — `GET /attendance/justifications?status=PENDING&page&size`.
  - `attendance/controller/AttendanceChangeRequestController.java:66` — `GET /attendance/change-requests`.
  - `evaluation/controller/CommissionClosureListController.java:22` — `GET /commission-closures?status&termId&q&page&size` (ADMINISTRATIVO y DIRECTOR).
  - `evaluation/controller/ExamBoardController.java:59` — `GET /exam-boards`.
  - `academicstructure/controller/HolidayController.java:40` — `GET /holidays`.
  - `academicstructure/controller/MeTeachingSectionController.java:24` — `GET /me/teaching-sections` (base de las tarjetas del docente).
- **Riesgo de asistencia:** solo existe por inscripción (`attendance/controller/AttendanceController.java:210` y `:216`, y `academicrecord/controller/MeAcademicRecordController.java:62` para el alumno). No hay listado agregado ni conteo. Requiere un agregado nuevo (ver spec de analítica, indicador R1).
- Límite arquitectónico (`docs/context/modules.md`, ADR 0002): un controller depende solo de casos de uso de su módulo; un módulo expone solo `api`, `events`, `model`; las capas son `shared < identity < academicstructure < enrollment < attendance < evaluation < billing < graduation < announcement < notification`; `academicrecord` es módulo de composición. Un agregador que cuenta cosas de varios módulos debe ser un módulo de composición.
- Dato no verificado: el costo real de cada conteo con volumen real (las bandejas hoy paginan; un `COUNT` por estado no está medido). Se mide en el primer paquete.

## 8. Decisiones (con motivo)

| # | Decisión | Motivo |
|---|---|---|
| H1 | Un endpoint único `GET /me/home/tasks` que devuelve las tarjetas del rol activo, calculadas en el servidor | Una sola petición en vez de 5 a 8; la regla de qué ve cada rol vive en un solo lugar y no se duplica en el front |
| H2 | Nuevo módulo de composición `staffhome` (mismo nivel que `academicrecord`), que solo usa `api` de los otros módulos | Respeta Modulith: nadie lee repositorios ajenos |
| H3 | Cada módulo de dominio expone en su `api` un contador concreto (por ejemplo `PendingGraduationCounter`, `PendingJustificationCounter`) que devuelve `TaskCount(count, oldestAt)`; sin interfaz (regla T2 de la spec de importación) | Los contadores usan los repositorios propios del módulo y no publican eventos |
| H4 | Sin caché en la primera versión; se mide y recién ahí se decide (decisión vigente de infraestructura: caché solo con medición) | Evita invalidaciones y datos viejos en un tablero que debe ser verdad |
| H5 | El rol que decide las tarjetas es el rol **activo** que manda el front (cabecera o parámetro `role`), validado contra los roles del JWT | El selector de rol es solo de front (el JWT trae todos los roles: `JwtService.java:49-55`); el servidor no debe confiar en el parámetro sin validarlo |
| H6 | Las tarjetas de facturación se incluyen solo si el módulo está habilitado (`BillingMode != OFF`) | Coherencia con `@RequiresModule` y `ModuleGate` |

**Patrón de implementación:** *Composite/Strategy liviano*: una lista de `TaskCardProvider` por rol en el módulo `staffhome` (clase concreta por tarjeta, registradas por Spring en una lista inyectada por rol). Cada provider llama a un contador de `api` y arma una `TaskCard`. Se eligió esto porque agregar una tarjeta es agregar una clase sin tocar las demás (abierto/cerrado). No se usa ningún patrón más pesado: es código directo de lectura.

## 9. Modelo de datos y endpoints

Sin tablas nuevas en el mínimo (todo es conteo sobre datos existentes).

```
GET /me/home/tasks?role=DIRECTOR
200 { "generatedAt": "...", "cards": [
  { "type": "PENDING_GRADUATION", "count": 3, "oldestAt": "2026-11-10T09:00",
    "severity": "NORMAL|WARNING", "target": "/director/aprobaciones" } ],
  "failedSources": ["PENDING_JUSTIFICATIONS"] }
```

- `failedSources` permite degradación parcial: si un contador lanza excepción se registra y se omite esa tarjeta sin tirar abajo toda la respuesta.
- `severity=WARNING` cuando `oldestAt` supera un umbral configurable (propuesta inicial: 5 días hábiles).
- Reuso de pantallas: `target` apunta a rutas que ya existen (`roleMenu.js`).
- Un docente solo ve conteos de sus comisiones, resueltas por `MeTeachingSectionController` (persona del JWT, nunca un id de la URL: regla de `docs/context/backend.md`).

Frontend (a definir con el mockup): `features/workspace/pages/StaffInicio.jsx` (una página para todos los roles no alumno), hook `useHomeTasks`, tarjeta reutilizando `GlassCard`, `EmptyState` y `Skeleton` ya usados en `DirectorAprobaciones.jsx`. Se reemplaza el redirect de `placeholderElement` para `inicio` (solo para roles que ya no son alumno). Para "Componentes a usar" se consulta `docs/context/components.md` al armar el mockup; no se crea componente nuevo salvo la tarjeta de tarea si no existe equivalente.

## 10. Seguridad y privacidad

- Solo conteos y antigüedad; no devuelve datos personales (nombres, notas). Los nombres se ven al entrar a la bandeja, que ya aplica sus propios permisos.
- Validar `role` contra los roles del JWT; rol ajeno responde 403.
- Los contadores no deben ampliar permisos: cada uno aplica el mismo filtro que su bandeja (ejemplo: `commission-closures` admite ADMINISTRATIVO y DIRECTOR; el contador de cierres no se muestra al Preceptor).

## 11. Rendimiento

- Presupuesto: p95 menor a 300 ms con 5.000 alumnos y 20 contadores; cada contador es un `COUNT` más un `MIN(created_at)` sobre un índice parcial por estado pendiente (hay precedente: `V201__performance_indexes.sql` crea `ix_attendance_justification_pending` parcial). Si algún estado no tiene índice parcial, se agrega en una migración nueva (verificar último número en `origin/develop` y `origin/master`, hoy V246).
- Los contadores corren en serie dentro de una transacción de solo lectura; si el presupuesto no se cumple, se paralelizan con el ejecutor existente (ver Épica 33) antes de pensar en caché.
- Frontend: refetch al volver el foco, `staleTime` corto; sin polling (regla de eficiencia).

## 12. Cómo se prueba (Definition of Ready)

Escenarios de integración (nombres en inglés):

- `directorSeesCountsOfEachPendingType`, `administrativeDoesNotSeeDirectorOnlyCards`, `teacherSeesOnlyOwnSections`, `billingCardsHiddenWhenBillingOff`, `oneFailingSourceIsReportedInFailedSources`, `roleNotInTokenIsForbidden`, `emptyStateWhenNothingPending`, `oldestAtDrivesWarningSeverity`.
- Unitarios: cada `TaskCardProvider` con su contador simulado.
- Front (Vitest): render por rol, tarjeta con error aislada, navegación al destino.
- Rendimiento: prueba con datos sembrados al volumen objetivo midiendo el presupuesto.
- Tests de arquitectura: ArchUnit no debe sumar violaciones (el almacén congelado hace fallar el build).

## 13. Esfuerzo, prioridad y preguntas abiertas

**Esfuerzo: M.** Backend S-M (módulo nuevo, unos 10 contadores), frontend S-M. **Prioridad P1:** es lo primero que ve el Director cada día, no tiene dependencias duras, reutiliza endpoints y el informe de mercado destaca que los proveedores argentinos venden "indicadores" y el Director hoy aterriza en una lista de alumnos. Bloquea poco y se nota mucho.

| Pregunta | Recomendación |
|---|---|
| ¿Un solo Inicio para todos los roles de personal o uno por rol? | Un solo componente con tarjetas por rol, para mantener una sola ruta |
| ¿Umbral de "viejo" (WARNING)? | 5 días hábiles, configurable por instituto más adelante |
| ¿Incluir riesgo de asistencia en la primera entrega? | No; entra cuando exista el agregado de la spec de analítica |
| ¿Docente en el alcance inicial? | Sí en el completo, no en el mínimo |
