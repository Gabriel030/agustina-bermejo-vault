---
proyecto: agustina-bermejo-app
tipo: auditoría de pantalla (descubrimiento, solo lectura)
pantalla: PR-08 Períodos (`/preceptor/periodos`)
angulo: B (usuario/producto hacia backend)
fecha: 2026-11-04
base: origin/develop
---

# PR-08 Períodos - B producto

Parte de [[Épica 27 - Auditoría de pantallas (descubrimiento)]]. No se corrió la app: todo es lectura de `origin/develop`.

## 0. Cómo funciona hoy
- **Corrección al inventario:** la fila PR-08 dice "Placeholder", pero en `origin/develop` la pantalla está implementada: `frontend/src/features/academic-structure/pages/PreceptorPeriodos.jsx` (lista), `PreceptorPeriodoForm.jsx` (alta/edición con paso de confirmación por diff), rutas en `routes.jsx:39-41`, solo rol `preceptor` (el administrativo tiene el permiso en backend pero no la ruta).
- Lista (`PreceptorPeriodos.jsx:103`) = `GET /terms` completo, ordenado en cliente por año desc (`:106-109`). Columnas: período, tipo, fechas, estado, inscripción (`:29-86`). Acciones por fila (`TermRowMenu.jsx:22-31`): editar, activar/desactivar, abrir/cerrar inscripción "ahora", quitar apertura manual.
- Backend: `TermController.java:63-114` (9 endpoints; escritura `PRECEPTOR` o `ADMINISTRATIVO`, lectura cualquier autenticado). Un `Term` tiene año, descripción, tipo (anual / 1.º / 2.º cuatrimestre / intensivo, `TermType.java`), fechas de cursada, ventana de inscripción y `enrollmentOverride` (`Term.java:18-52`).
- Reglas: un solo período activo por año+tipo (`ActiveTermUniquenessGuard.java:19-33`); cambiar fechas pasa por el validador de facturación (`UpdateTermService.java:32-34`, `BillingTermScheduleChangeValidator.java:26-38`); la ventana de inscripción es obligatoria (`CreateTermRequest.java:22`).

## 1. Qué necesita el preceptor en esta pantalla
"Dejar listo el calendario del año: ver de un vistazo qué períodos hay y en qué estado, abrir la inscripción a tiempo, y no equivocarme (superposiciones, fechas incoherentes) ni romper algo que ya tiene alumnos." Referencias de mercado (Moodle/Canvas "terms", SIS tipo Alma/Gestión Académica): clonar el año anterior, ver cuánta oferta y alumnos cuelgan de cada período, cierre de período con consecuencias claras, alertas de vencimientos.

## 2. Ítems priorizados

| # | Qué | Archivo:línea | Valor | Backend | Esfuerzo | Riesgo | Dependencias |
|---|---|---|---|---|---|---|---|
| 1 | **Ver qué cuelga de cada período**: cantidad de comisiones, inscriptos y cupo usado, para decidir si abrir/cerrar/desactivar con información | Front: `PreceptorPeriodos.jsx:29-86` (no hay columna de uso); Back: `TermResponse.java:10-14` (solo datos propios); existen `CourseSubjectSectionRepository.java:23` y `SubjectSectionRepository.java:23` (`findByTermId`) pero no hay conteo expuesto | Muy alto: hoy el preceptor decide a ciegas | **Falta**: campos agregados `sectionCount`/`enrolledCount` en la respuesta o `GET /terms/{id}/summary` (cruza academic-structure con enrollment: respetar fronteras Modulith, vía `api/`) | M | Módulos: dependencia a enrollment solo por api | Ninguna |
| 2 | **Advertir antes de desactivar** un período con comisiones/inscripciones vigentes (hoy `deactivate` no valida nada y la confirmación solo dice "deja de estar disponible") | Front: `lib/terms.js:13-21`, `TermActionDialog.jsx:35-46`; Back: `DeactivateTermService.java:25` (`setStatus(INACTIVE)` directo) | Alto: acción destructiva con efecto en inscripción | **Falta**: validación o al menos conteo previo (ítem 1) para mostrar "N comisiones y M alumnos afectados"; decidir si bloquea | S front / S-M back | Regresión: cambiar semántica de desactivar | Ítem 1; decisión de Gabriel |
| 3 | **Duplicar período del año anterior** (misma estructura, fechas corridas un año) en un clic | Front: solo "Nuevo período" (`PreceptorPeriodos.jsx:20-27,124`); Back: `CreateTermService.java:25-32`; el flujo "Nuevo ciclo" (PR-07) ya cubre oferta pero no el período en sí | Alto: se repite 2 a 4 veces por año con los mismos tipos | **Parcial**: se puede hacer en cliente leyendo el anterior y llamando `POST /terms`; sin endpoint nuevo | S | Ninguno | Coordinar con PR-07 (nuevo ciclo) |
| 4 | **Validar coherencia de fechas** al crear/editar: ventana de inscripción que cierra después del inicio de cursada, períodos del mismo tipo superpuestos, cursada de 1.er cuatrimestre dentro del año equivocado | Front: `lib/terms.js:106-122` (solo "fin < inicio"); Back: `Term.java:54-62` (solo `end < start`), `CreateTermService.java:25` (solo unicidad activo año+tipo); `defineEnrollmentWindow` valida solo ventana propia (`EnrollmentWindow`) | Alto: un error acá se propaga a comisiones, cobro y cursadas | **Falta**: reglas de dominio (año del período = año de las fechas, inscripción termina antes de fin de cursada, sin solape entre activos del mismo tipo) con códigos de error propios | S-M | Datos existentes que hoy violen las reglas (migración/tolerancia) | Ninguna |
| 5 | **Estado calculado visible** del período: "Próximo / En inscripción / En curso / Finalizado", hoy solo Activo/Inactivo e Inscripción "Según ventana" sin decir si está abierta ahora | Front: `PreceptorPeriodos.jsx:57-78,89-99` (pill "Según ventana" no indica si la ventana está abierta); Back: `TermResponse.java:14` ya trae `enrollmentOpen` (calculado en `from()`), el front **no lo usa** | Alto: es la pregunta más común ("¿está abierta la inscripción ahora?") | **Listo**: `enrollmentOpen`, fechas, status; el estado "en curso/finalizado" se deriva en cliente | S | Ninguno | Cruza con ángulo A |
| 6 | **Avisos de calendario**: recordatorio al preceptor ("la inscripción del 2.º cuatrimestre abre en 7 días", "cierra mañana", "período sin comisiones") | No existe | Medio-alto | **Falta**: job + notificación (hay outbox de notificaciones según decisiones de infraestructura); alternativa barata: tarjeta en el home del preceptor derivada de `GET /terms` | M | Ninguno | Home del preceptor (sección 4.2 del inventario) |
| 7 | **Historial de cambios** del período: quién abrió la inscripción manualmente o corrió fechas y cuándo (hoy el override manual queda sin rastro, y reabrir/cerrar es una decisión de alto impacto) | `OpenTermEnrollmentService.java:25` / `CloseTermEnrollmentService.java:25` (solo setean el campo); `Term.java` no tiene `updatedBy/updatedAt` | Medio: auditoría y disputa ("¿quién cerró la inscripción?") | **Falta**: auditoría del módulo (no se verificó un mecanismo común de auditoría reutilizable; `git grep` de `AuditLog/@Audited` no devolvió nada en backend) | M | Datos personales mínimos, retención | Decisión de Gabriel |
| 8 | **Cierre de período** como acto explícito (pasar a "Finalizado": cierra inscripción, congela comisiones, habilita cierre de actas/mesas) en vez de solo activar/desactivar | `TermController.java:76-88` (solo activate/deactivate); `StatusType` Activo/Inactivo | Medio: hoy un período viejo "queda activo" para siempre salvo que alguien lo desactive | **Falta**: estado `CLOSED`/`FINISHED` y reglas aguas abajo (mesas, asistencia, notas) | L | Alto: toca evaluación, asistencia y facturación (pausada) | Decisión de producto; dependencias entre módulos |
| 9 | Disponible también para **administrativo y director**: el backend ya permite la escritura al administrativo (`TermController.java:63-65` etc.) pero la ruta es solo `preceptor` | `routes.jsx:39-41` | Medio | **Listo** | S | Roles: confirmar con Gabriel si el director solo mira | Decisión de roles |
| 10 | Eliminar un período cargado por error (sin comisiones ni inscripciones) | No existe `DELETE`; `TermController.java` | Bajo-medio: hoy el error de carga queda como "Inactivo" permanente y ensucia la lista | **Falta**: `DELETE /terms/{id}` con validación de que no tenga dependencias (ítem 1) | S-M | Borrado de datos: requiere confirmación y solo sin dependencias | Ítem 1 |

## 3. Modalidad de cursada y facturación
- **Modalidad (Épica 4)**: el período es independiente de la modalidad; los tipos (anual, cuatrimestre, intensivo) sí condicionan la oferta y el cobro. No hay concepto de períodos "por modalidad" (ej.: cursada a distancia con calendario propio): no cubierto, anotar si Épica 4 lo pide.
- **Facturación (pausada)**: **depende**. El cambio de fechas llama a `BillingTermScheduleChangeValidator.java:26-38` (plantillas de cobro por período; rechaza con 409 si la configuración queda incoherente o congelada). Si el módulo de facturación está apagado para un instituto, hay que confirmar que ese validador no bloquee la edición (no verificado). El front ya traduce el 409 (`lib/terms.js:181-183`) pero con mensaje genérico: no dice qué plantilla bloquea (cruza con ángulo A).

## 4. Decisiones para Gabriel
1. Ítem 2: desactivar un período con inscripciones, ¿bloquea o solo advierte?
2. Ítem 8: ¿se quiere un estado "Finalizado" con efectos aguas abajo, o alcanza con derivarlo de las fechas?
3. Ítem 9: ¿administrativo y director gestionan períodos o solo el preceptor?
4. Ítem 4: reglas exactas de solapamiento (¿puede coexistir un intensivo de verano con un anual del mismo año?).

## Top 3 por valor
1. Ítem 1 + 2: mostrar qué cuelga de cada período (comisiones/inscriptos) y advertir antes de desactivar (M, falta endpoint de agregados).
2. Ítem 5: estado calculado "abierta ahora / en curso / finalizado" usando `enrollmentOpen`, que el backend ya manda y la pantalla ignora (S, backend listo).
3. Ítem 3 + 4: duplicar el período del año anterior y validar coherencia de fechas/solapes (S-M).

## Huecos de backend (lo que no existe)
Conteos de comisiones/inscriptos por período; validación de solape y coherencia año/fechas/ventana; `DELETE /terms/{id}`; estado de cierre de período; auditoría de cambios del período; recordatorios de calendario.

## No verificado
No se corrió la app ni los tests. No se verificó la existencia de un mecanismo común de auditoría ni cómo se comporta el validador de facturación con el módulo apagado. No se leyó `PreceptorPeriodos.test.jsx`. Números de línea del backend tomados de `git show origin/develop:` (con imports incluidos); del front, de la misma fuente.
