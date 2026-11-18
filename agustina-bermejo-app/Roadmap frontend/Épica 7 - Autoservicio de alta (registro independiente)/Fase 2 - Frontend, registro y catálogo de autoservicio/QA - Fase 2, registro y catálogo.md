---
proyecto: agustina-bermejo-app
tipo: QA de fase
fase: "[[Spec técnica - Frontend, registro y catálogo de autoservicio]]"
fecha: 2026-08-27
PR: https://github.com/Gabriel030/agustina-bermejo-app/pull/15 (Fase 2), PR de fix/qa-bruno-y-bugs-registro-independiente (bugs encontrados después)
---

# QA — Fase 2, registro y catálogo de autoservicio

Reporte de todo lo que se probó contra el código antes de pedir el merge
del PR #15 — no solo "los tests pasan", sino qué caso de uso se ejerció,
con qué status code real, y qué quedó explícitamente sin probar.

## Actualización (2026-08-27, post-merge): 2 bugs reales encontrados armando `qa/bruno/`

Después de mergear el PR #15, se armó la colección [Bruno](https://www.usebruno.com/)
(`qa/bruno/`, ver [docs/context/testing.md](../../../../../proyectos/agustina-bermejo-app/docs/context/testing.md))
con TODOS los endpoints de Auth y Autoservicio de esta épica, casos borde
incluidos. Corriendo esa colección por primera vez contra el backend real
aparecieron dos bugs que ningún test de JUnit existente atrapaba:

### Bug 1 — email duplicado con username distinto devolvía `403` en vez de `409`

`RegistrationService.registrar` envolvía en `try/catch` solo el
`studentRepository.saveAndFlush(student)`, no la creación del `Person`.
Como `Person.id` es `GenerationType.IDENTITY`, Hibernate ejecuta el
INSERT de forma inmediata dentro de `personRepository.save(...)` (no
puede diferirlo/batchearlo) — así que el `DataIntegrityViolationException`
por `uk_person_email` se disparaba ANTES del try/catch, sin capturar.

**Fix:** el try/catch ahora envuelve toda la creación de Person+Student en
`RegistrationService.registrar`.

### Bug 2 (sistémico, más grave) — cualquier excepción sin manejar en un endpoint público quedaba enmascarada como `403` vacío

El bug 1 solo se manifestaba como `403` (no como el `500` esperable para
una excepción sin manejar) por una causa separada: `/error` no estaba en
`permitAll()` de `SecurityConfig`, así que la redirección interna de
Spring Boot ante cualquier excepción sin capturar (a `/error`) caía en
`anyRequest().authenticated()` — un error de servidor real quedaba
disfrazado de problema de permisos, en CUALQUIER endpoint público, no
solo en registro.

**Fix real:** no se tocó `SecurityConfig` — se agregó
`DataIntegrityViolationException` al grupo de conflictos (409) de
`GlobalExceptionHandler`. Se descartó un catch-all `@ExceptionHandler(Exception.class)`
porque **rompía la seguridad real**: un `@RestControllerAdvice` corre
dentro del dispatch de Spring MVC, así que también capturaba
`AccessDeniedException` (lanzada por `@PreAuthorize`), convirtiendo `403`
reales en `500` — confirmado porque
`unAlumnoNoPuedeAprobarSuPropiaSolicitud` empezó a fallar apenas se
agregó ese catch-all. Se revirtió y se optó por el fix quirúrgico.

**Regresión:** nuevo test JUnit
`registrarseConEmailYaExistenteYUsernameDistintoDevuelve409` en
`RegistrationFlowTest`, más el caso
`Auth/Registrar - email duplicado con username distinto (409).bru` y el
caso 6 de `Caso de uso - Inscribirse a un curso` en la colección Bruno
(que confirma que `@PreAuthorize` sigue devolviendo `403` real).

**Suite completa:** `./mvnw test` — 186/186 en verde después del fix (no
solo los tests nuevos, la suite entera — un `@ExceptionHandler` nuevo
tiene alcance amplio).

Ver el detalle completo de casos, request por request, en `qa/bruno/`
(carpetas `Auth/` y `Autoservicio - Catalogo y matriculacion/`) — cada
`.bru` documenta su propio criterio de aceptación en su bloque `docs`.

## Endpoints tocados en esta fase

### `GET /institutions` (nuevo)

| Caso | Cómo se probó | Resultado |
|---|---|---|
| Listar sin sesión (sin header Authorization) | `curl -s http://localhost:8080/institutions` contra el backend local real | `200`, `[]` con la base vacía; `200` con `[{"id":1,"name":"Agustina Bermejo"}]` después de sembrar una fila |
| Listar sin sesión, vía test automatizado | `InstitutionControllerTest.listarSinSesionDevuelveLasInstitucionesExistentes` (MockMvc, sin header Authorization) | `200`, body con el id/name esperado |
| Que sea público a propósito (no exige JWT) | Lectura de `SecurityConfig` + confirmado por el `curl` de arriba, que de otro modo hubiera dado `403` (todo lo no listado en `permitAll()` cae en `anyRequest().authenticated()`) | Confirmado — es la única razón de ser de este endpoint (Registrarse.jsx no tiene sesión) |
| Fuga de datos | Revisión del DTO `InstitutionResponse` — solo expone `id` y `name`, nada del resto de la entidad (teléfono, email, credenciales de SMS que sí tiene `Institution`) | OK, no expone campos sensibles |

**Sin probar en esta fase:** comportamiento con 0 instituciones desde la
UI real (el frontend maneja el caso — `errorInstitucion` — pero no hay
test automatizado de ese estado, ni backend ni frontend).

### `POST /auth/register` (existente, Fase 1 — re-ejercido acá de punta a punta)

| Caso | Cómo se probó | Resultado |
|---|---|---|
| Registro real, dos cuentas distintas | Browser real contra backend real + Postgres real: "Sofía Ramírez" (`sofia.ramirez@mail.com`) y "Julián Torres" (`julian.torres@mail.com`) | `201` implícito — token devuelto, usable de inmediato, redirect a `/catalogo` sin volver a loguearse |
| Validación de contraseñas no coincidentes | Test de componente `Registrarse.test.jsx` — contraseñas distintas, sin llegar a pegarle al backend (mock lanza si se llega a llamar) | Error cliente-side, backend nunca llamado |
| Email duplicado | Test de componente, mock del backend devuelve `409` | UI muestra "Ese email ya está registrado." |
| Validación de campos, contraseña débil, rate limiting | **No re-probado en esta fase** — es cobertura de `RegistrationFlowTest` (Fase 1), ya verificada al cerrar esa fase, no se repitió acá | — |

### `POST /me/program-enrollment-applications` (existente, Fase 1)

| Caso | Cómo se probó | Resultado |
|---|---|---|
| Solicitud real desde la UI | Click en "Solicitar alta" con la cuenta de Sofía, contra backend+Postgres reales | UI mostró "Solicitud enviada"; confirmado por SQL directo: fila en `program_enrollment_application` con `status='PENDING'` |
| Duplicado, ownership, aprobar/rechazar | **No re-probado en esta fase** — cobertura de `RegistrationFlowTest` (Fase 1) | — |

### `POST /me/course-enrollments` (existente, Fase 1) — **acá apareció el bug real**

| Caso | Cómo se probó | Resultado |
|---|---|---|
| Inscripción real desde la UI (antes del fix) | Click en "Inscribirme" con la cuenta de Sofía | `CourseEnrollment` creado (confirmado por SQL), pero **`person_role` quedó vacío** — el rol `ALUMNO` nunca se otorgó, a pesar de que `RegistrationFlowTest.inscribirmeAUnCursoConCupoOtorgaRolAlumnoSinAprobacion` pasaba en verde |
| Diagnóstico | Lectura de `MeEnrollmentController` (sin `@Transactional`) + `PersonRoleGranter.otorgarAlumnoSiNoLoTiene` (mutación in-memory sin `save`/flush explícito) | La mutación del rol ocurría fuera de la transacción de `matricular()`, nunca se persistía. El test no lo agarraba porque `RegistrationFlowTest` es `@Transactional` a nivel de clase — toda la prueba (registro + inscripción + `GET /me`) corre en una única transacción compartida, así que Hibernate ve el rol "agregado" en el mismo persistence context aunque nunca hubo un commit real de por medio |
| Fix | `CourseEnrollmentService.matricularComoAutoservicio()` — un único método `@Transactional` que hace `matricular()` + `personRoleGranter.otorgarAlumnoSiNoLoTiene()` en la misma transacción | — |
| Re-verificación del fix, cuenta nueva | Registro de "Julián Torres", click en "Inscribirme", SQL directo después | `person_role` para Julián ahora tiene la fila `ALUMNO` — confirmado |
| Regresión | Suite completa del backend (no solo los tests tocados): `./mvnw test` | 200+ tests, todos en verde, incluida la aserción de `RegistrationFlowTest` que antes era un falso positivo y ahora es un positivo real |
| Status code exacto de la petición HTTP | **No verificado con curl/Postman explícito** — se infirió `201` por el comportamiento de la UI (estado "Inscripción confirmada") y se confirmó el efecto real por SQL, no por inspección directa del código de status | Gap: no hay captura directa del status code numérico en esta ronda de prueba manual |

### `GET /programs?status=ACTIVE`, `GET /courses?status=ACTIVE` (existentes, fase anterior a Épica 7)

| Caso | Cómo se probó | Resultado |
|---|---|---|
| Listado con sesión, datos reales | Sembrado manual de un `Program` ("Diseño Gráfico") y un `Course` ("Illustrator desde cero") por SQL directo, verificado que aparecen en `/catalogo` | Ambos se renderizan correctamente con sus datos reales |
| Sin sesión | `curl` sin token — no se inspeccionó el status code exacto, solo se confirmó que no devuelve body (comportamiento esperado de `401`, no verificado el número exacto) | Gap: no confirmado explícitamente que sea `401` y no otro código |
| Filtro `status=INACTIVE` excluido correctamente | **No probado en esta fase** — endpoint preexistente, fuera de este alcance | — |

## Frontend

| Qué | Cómo se probó |
|---|---|
| `Registrarse.jsx` — validación de contraseñas, error 409 | Tests de componente automatizados (`Registrarse.test.jsx`) |
| Flujo registro → catálogo con datos reales | Test de integración (`test/flows/registro.integration.test.jsx`, MSW) + verificación manual en browser real |
| Link recíproco Login ↔ Registrarse | Click manual en el browser, navegación confirmada en ambos sentidos |
| Redirect si ya hay sesión (`/registrarse` con usuario logueado) | Manual — Sofía logueada, navegó a `/registrarse`, redirigida a `/catalogo` sin ver el form |
| Logout | Manual — botón "Cerrar sesión" en `AutoservicioLayout`, sesión limpiada, formulario de registro en blanco al volver a `/registrarse` |
| Responsive — `Registrarse`/`Catalogo` en mobile (375px) | Manual, `resize_window` a preset mobile — el grid de campos y de cards colapsa correctamente a 1 columna |
| Responsive — `Sidebar`/`RoleShell` compartido en mobile | Manual — **roto**: no colapsa a bottom-tab-bar, el contenido se corta a la derecha. **No corregido en este PR** — es deuda ya documentada de toda la Fase 1 (los 5 layouts de rol la heredan también), el `AutoservicioLayout` nuevo simplemente la hereda al reusar `RoleShell` |
| Lint | `eslint src` sobre todo `frontend/src` — limpio |
| Suite completa de frontend | `npm run test -- --run` — 15/15 verde |

## Seguridad — qué se revisó específicamente

- `GET /institutions` público a propósito, expone solo `id`+`name` — revisado arriba.
- Ownership de `program-enrollment-applications` (404 en vez de 403 para no confirmar que un id ajeno existe) — **no retesteado**, es cobertura heredada de Fase 1, solo se confirmó por lectura de código que sigue vigente (no se tocó ese código en esta fase).
- No se agregó ningún nuevo `@PreAuthorize` ni cambio de autorización en esta fase — los dos endpoints de autoservicio (`/me/program-enrollment-applications`, `/me/course-enrollments`) ya estaban protegidos solo por "hay sesión" desde Fase 1, sin cambios acá salvo el fix transaccional.
- Rate limiting de `/auth/register` — no retesteado, cobertura heredada de Fase 1.

## Resumen de gaps conocidos (explícitos, no implícitos)

1. Status code exacto de `POST /me/course-enrollments` y `GET /programs`/`GET /courses` sin sesión — no verificado con una herramienta que muestre el número (curl -w, Postman), solo inferido por comportamiento observado.
2. `GET /institutions` con 0 filas — sin test automatizado de ese estado específico (ni backend ni frontend).
3. Sidebar/RoleShell no responsive en mobile — deuda conocida, no de esta fase, pero la hereda el `AutoservicioLayout` nuevo.
4. Filtro `status=INACTIVE`/`DELETED` de `/programs` y `/courses` — no revisitado, fuera de alcance de esta fase.
