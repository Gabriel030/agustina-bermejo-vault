# PR-01 Padrón de alumnos - A backend (backend → pantalla)

Base: `origin/develop`. Pantalla: `frontend/src/features/identity/pages/PadronAlumnos.jsx` (157 líneas), compartida por preceptor, administrativo y director (ruta `/{rol}/alumnos`). Módulo: `identity`.

## Qué consume hoy la pantalla
- Solo `GET /students?status&onboardingStatus&search` (`useAlumnos.js:4-16`). Cada fila muestra apellido, nombre, email, DNI y estado de onboarding (`PadronAlumnos.jsx:33-57`).
- Tres tabs fijos: Activos, Prospectos, Bajas (`PadronAlumnos.jsx:13-17`). Búsqueda con debounce 300 ms (`:24-31`).
- Botón "Nuevo alumno" solo para preceptor y administrativo (`:116-118`).

## Qué ofrece el backend
- `StudentController.list` (`identity/controller/StudentController.java:44-52`): devuelve `List<StudentResponse>` sin paginar, orden fijo apellido+nombre (`ListStudentsService.java:38`).
- `StudentResponse` (`identity/dto/StudentResponse.java:6-9`): id, personId, nombre, apellido, dni, username, email, onboardingStatus, status, emailVerified.
- Acciones por alumno: `POST /students/{id}/withdraw` (administrativo/director, `StudentController.java:60-65`) y `POST /students/{id}/reset-password` (preceptor/administrativo, `:67-72`).
- Búsqueda: todos los términos deben coincidir (AND) en nombre, apellido (sin acentos), DNI o legajo (`StudentSpecifications.java:48-67`).
- Endpoints por alumno: `/students/{id}/billing-overview`, `/course-enrollments`, `/program-enrollments`, `/documents` (openapi); `StudentController.getRecord` devuelve legajo, teléfono, domicilio, motivo de baja (`StudentRecordResponse.java:7-24`).

## Ítems

| # | Qué | Archivo:línea | Valor | Backend | Esfuerzo | Riesgo | Dependencias |
|---|---|---|---|---|---|---|---|
| 1 | Mostrar el legajo en la fila y en la búsqueda visible (la búsqueda ya lo soporta, el placeholder lo promete, pero la fila no lo muestra ni el DTO de lista lo trae) | Front `PadronAlumnos.jsx:44-52,125`; back `StudentResponse.java:6-9` (sin `legajo`), `StudentSpecifications.java:66` | Alto: el legajo es el identificador cotidiano en secretaría | Parcial: falta `legajo` en `StudentResponse` (campo `person.file` existe) | S | Bajo, cambio aditivo del contrato | Regenerar `contracts/openapi.json` |
| 2 | Indicador "email sin verificar" en la fila (el campo ya llega y no se usa) | `StudentResponse.java:9`; front sin uso (`grep emailVerified` solo en tests) | Medio: detecta alumnos que no pueden recuperar contraseña ni recibir avisos | Listo | S | Bajo | Ninguna |
| 3 | Acción rápida "Restablecer contraseña" desde la fila, hoy solo está dentro del legajo | `StudentController.java:67-72`; front `useAccionesLegajo.js:22` | Medio: ahorra un clic y una navegación al preceptor | Listo | S | Bajo: el endpoint responde 202 y envía mail, falta confirmar antes | Conviene unir con ítem 2 |
| 4 | Paginación y orden por columna: el listado carga todos los alumnos de una vez | `ListStudentsService.java:38`, `StudentRepository.java` (`findAll(spec, sort)` sin Pageable), `PadronAlumnos.jsx:79-87` | Alto cuando el instituto crece (render y red crecen lineal) | Falta: `Pageable` + `Page` en el endpoint (otros listados del repo, p. ej. `/student-discounts`, ya tienen `page`/`size`) | M | Medio: cambia contrato; hay que migrar el hook y los tests | Decisión de tamaño de página |
| 5 | Filtros por carrera / ciclo / estado de matrícula: el padrón no puede responder "¿quiénes cursan X?" | Back: `/students/{id}/program-enrollments` solo por alumno; `ListStudentsCommand.java:6` solo status/onboarding/search | Alto: pregunta frecuente de preceptor | Falta: filtros por `programId`/`cycleId` en `GET /students` (cruce con módulo enrollment, respetar límites de módulos ADR 0002) | L | Medio: query entre módulos, performance | ADR 0002; ítem 4 |
| 6 | Dar de baja (withdraw) desde el padrón con motivo, sin entrar al legajo | `StudentController.java:60-65`, `WithdrawStudentRequest.java:6`; front `useAccionesLegajo.js:8` | Medio | Listo (con guarda de matrículas activas, `WithdrawStudentGuard`/`StudentHasActiveEnrollmentsException`) | S | Medio: acción destructiva; solo administrativo/director, ocultar para preceptor | Reutilizar modal del legajo |
| 7 | Mostrar el motivo de baja en la tab Bajas (hay motivo y detalle guardados pero la lista no los trae) | `StudentRecordResponse.java:23-24`, `Student.java:46-51`; `StudentResponse.java` no los incluye | Medio: auditoría de por qué se fue cada alumno | Parcial: falta `motivoBaja` en `StudentResponse` | S | Bajo | Ninguna |
| 8 | Bug latente: la tab Bajas no muestra prospectos dados de baja, porque `onboardingStatus` por defecto es CONFIRMADO cuando no se envía | `ListStudentsService.java:26-28`; tab `PadronAlumnos.jsx:16` | Medio: pérdida de visibilidad | Parcial: backend asume CONFIRMADO; hay que decidir si Bajas debe mostrar todos | S | Bajo | Decisión de producto (D1) |
| 9 | Exportar el listado filtrado a CSV/Excel | No existe endpoint de export en `identity` | Alto para secretaría (listados, actas) | Falta | M | Bajo/medio: datos personales, auditar descarga | Ítem 4 (export sin paginar) |
| 10 | Chip de situación de pago (mora) por alumno | `/students/{id}/billing-overview` solo por alumno; no hay agregado para el listado | Medio | Falta (agregado en lista) | L | Alto: facturación pausada | Facturación pausada, no priorizar |

## Modalidad de cursada
La pantalla no cambia con la modalidad: el padrón es de personas, no de cursadas. Un filtro por carrera/ciclo (ítem 5) sí dependería de ciclos con modalidad.

## Facturación
Solo el ítem 10 depende de facturación (pausada). El resto no.

## Roles
`GET /students` lo ven preceptor, administrativo y director; baja solo administrativo/director; reset solo preceptor/administrativo (director no puede). La pantalla no adapta nada de esto salvo el botón "Nuevo alumno" (`:116`).

## Top 3 por valor
1. Paginación y orden (ítem 4) con el legajo visible (ítem 1).
2. Filtros por carrera/ciclo (ítem 5).
3. Exportación a CSV (ítem 9).

## Huecos de backend
`legajo` y `motivoBaja` en `StudentResponse`; paginación; filtros por carrera/ciclo; export; agregado de estado de pago.

## No verificado
No se corrió la app ni los tests. No se leyó `LegajoAlumno.jsx` ni `NuevoAlumno` (otras pantallas). No se verificó el orden de la lista en el cliente ni si el mapeo de rol del director a reset-password es intencional.
