---
proyecto: agustina-bermejo-app
tipo: spec de fase
estado: diseñada, no implementada
---

# Fase Q12 — Matriz de autorización rol × endpoint

Parte de [[Plan de implementación - Pruebas de sistema]]. Un agente. Verificado en
`origin/develop` `b5ee88e2`.

## Depende de

- **Recomendado después de [[Fase Q13 - Contrato OpenAPI front-back]] (Q13a)**: el spec
  da el cuerpo mínimo válido de cada `POST`/`PUT`/`PATCH` (ver "El problema del 400 antes
  del 403"). Si arranca antes, cada fila con cuerpo lleva su ejemplo a mano en la matriz.
- **Tiene que mergear antes de Q6** ([[Fase Q - Paquetes de calidad transversal]], Q6
  Seguridad declarativa): Q6 reescribe todos los `@PreAuthorize` como meta-anotaciones, y
  hoy su único criterio de no regresión es "los tests de 403 existentes siguen pasando",
  que cubren una parte. Con la matriz, cualquier rol que Q6 abra o cierre por error hace
  fallar una fila.
- **Queda sin resolver al terminar:** las decisiones de acceso por **dato** más finas que
  "dueño del recurso" y "docente de la comisión" (por ejemplo, docente que solo ve las
  mesas donde integra el tribunal) quedan en sus tests de dominio/Karate actuales; la
  matriz no las reemplaza.

## Pregunta de riesgo que responde

¿Existe algún endpoint al que puede llegar un rol que no corresponde, o un anónimo? Hoy
la autorización por rol se prueba **endpoint por endpoint, cuando alguien se acuerda**:
17 archivos `.feature` de Karate y casos sueltos de Bruno afirman algún 403
(`qa/bruno/BACKFILL.md`), pero no hay ningún test que diga "estos son **todos** los
endpoints y esto es lo que puede cada rol". Un endpoint nuevo sin `@PreAuthorize` queda
abierto a cualquier usuario autenticado sin que ningún test lo note.

## Contexto verificado

- `SecurityConfig.java` (`config/`): `permitAll` para `/auth/**`, `POST /prospects`,
  `GET /institutions`, `/error`, `POST /payments/mp-webhook`, `GET /verify-email`; el
  resto `authenticated()`. `@EnableMethodSecurity`: la autorización por rol está en
  `@PreAuthorize` de cada método.
- **312 métodos con `@*Mapping`** en 62 controllers (parseo automático de `src/main`):
  academicstructure 96, enrollment 54, billing 47, identity 35, evaluation 27,
  attendance 26, announcement 12, graduation 9, academicrecord 4, notification 2.
- **87 sin `@PreAuthorize`**: los públicos de arriba, los `/me/**` (dueño por
  construcción, 20 de ellos con `{id}` en la ruta donde la propiedad se valida en el use
  case y responde 404, no 403, según `BACKFILL.md`) y lecturas de catálogo
  (`GET /programs`, `/courses`, `/terms`, `/subjects`, …) abiertas a cualquier
  autenticado.
- Roles reales en las expresiones: `ALUMNO`, `DOCENTE`, `PRECEPTOR`, `ADMINISTRATIVO`,
  `DIRECTOR` (más el rol técnico del actuator, fuera de alcance), escritos de cuatro
  formas distintas (`hasRole`, `hasAnyRole`, `A or B`, `B or A`).
- Acceso por dato del docente: `AttendanceSectionAccess`, `SectionEvaluationConfigInstructorAccess`,
  `GradeItemService` lanzan `NotOwnSectionException` (403).

## Flujo (spec funcional)

El "usuario" es quien agrega o cambia un endpoint:

1. Agrega `POST /foo` en un controller. El test de completitud falla: "endpoint sin fila
   en la matriz: POST /foo".
2. Agrega la fila en `authorization-matrix.csv` diciendo qué espera para anónimo y cada
   rol. El revisor del PR ve en el diff, en una sola línea legible, quién puede llamar
   el endpoint nuevo.
3. Si el `@PreAuthorize` no coincide con la fila, falla la celda concreta: "PRECEPTOR en
   POST /foo: esperado DENY (403), obtenido 200".

Criterios de aceptación:

- Dado cualquier método de controller mapeado en el contexto de Spring, entonces tiene
  exactamente una fila en la matriz (y toda fila corresponde a un mapping existente).
- Dada una fila, cuando se llama el endpoint como anónimo y con un token de cada uno de
  los 5 roles, entonces: `DENY` ⇒ 403 (o 401 para anónimo); `ALLOW` ⇒ cualquier status
  que no sea 401 ni 403; `OWNER` ⇒ permitido al dueño y 404 al no dueño.
- Dado un `DENY` que responde 400 (validación antes de autorización), entonces la celda
  **falla como "no concluyente"**, nunca pasa.
- Dado el estado actual de `develop`, cuando se implementa la matriz, entonces la matriz
  refleja **lo que el código hace hoy**; toda celda que parezca un error se lista como
  hallazgo y no se cambia en este PR (contrato congelado).

## Patrón de diseño usado

- **Prueba guiada por tabla** (table-driven test, `@ParameterizedTest` +
  `@MethodSource`): la regla de acceso es un dato declarativo, no código de test
  repetido 1.900 veces. Es la misma idea que la línea base de violaciones de Modulith
  del repo: un archivo versionado que se revisa en el diff.
- **Registro autoverificado**: el test de completitud cruza la tabla con
  `RequestMappingHandlerMapping.getHandlerMethods()`, así la tabla no puede quedar
  desactualizada en silencio.
- No aplica un patrón GoF.

## Diseño técnico

### Por qué MockMvc y no Karate

`docs/context/testing.md` fija Karate como default del contrato HTTP y MockMvc como
excepción justificada. Esta es una: la matriz necesita **enumerar los mappings desde el
contexto de Spring** (`RequestMappingHandlerMapping`) y generar ~1.900 casos, algo que
Gherkin no puede hacer. Las aserciones de 403 existentes en Karate se dejan como están
(no se limpia retroactivamente).

### Archivos

```
backend/src/test/resources/security/authorization-matrix.csv
backend/src/test/java/com/red_escuela/backend/security/AuthorizationMatrixTest.java
backend/src/test/java/com/red_escuela/backend/security/AuthorizationMatrixCompletenessTest.java
backend/src/test/java/com/red_escuela/backend/security/AuthorizationMatrixFixtures.java
```

### Formato de la matriz

```csv
method,path,anonymous,ALUMNO,DOCENTE,PRECEPTOR,ADMINISTRATIVO,DIRECTOR,ownership,body
GET,/programs,DENY,ALLOW,ALLOW,ALLOW,ALLOW,ALLOW,,
POST,/program-enrollment-applications/{id}/approve,DENY,DENY,DENY,ALLOW,ALLOW,DENY,,{"...":"..."}
GET,/me/program-enrollments/{id}/invoices,DENY,OWNER,DENY?,DENY?,DENY?,DENY?,program-enrollment,
POST,/bank-transfer-receipts/{id}/approve,DENY,DENY,DENY,DENY,ALLOW,ALLOW,,
```

- Valores: `ALLOW`, `DENY`, `OWNER`, `PUBLIC` (solo en la columna `anonymous`).
- `ownership`: tipo de recurso que el fixture crea para el par dueño / no dueño
  (`program-enrollment`, `course-enrollment`, `section-enrollment`, `invoice`,
  `attendance`, `section-instructor`).
- `body`: vacío ⇒ se toma el ejemplo mínimo del spec OpenAPI (Q13a); presente ⇒ manda
  ese JSON. Multipart: `@multipart` y el fixture arma un archivo de 1 byte.
- Los `?` del ejemplo no existen en el archivo real: el agente completa cada celda
  midiendo el comportamiento actual (ver "Cómo se completa").

### Ejecución

- `AuthorizationMatrixTest` extiende `AbstractIntegrationTest` (Postgres compartido,
  `@Transactional`): cada celda es una request, no hay flujo multi-paso, así que el
  problema de la transacción única que motivó a Karate no aplica.
- Tokens: un `Person` por rol creado una vez por clase con `JwtService` (sin pasar por
  `/auth/login`, que tiene rate limit por IP). Para `OWNER`: dos alumnos, A dueño y B no.
- Path variables: ids inexistentes (`999999`) para `ALLOW`/`DENY` (la autorización por
  rol corre antes de buscar el recurso, salvo los `/me/{id}` que son `OWNER`); ids reales
  creados por `AuthorizationMatrixFixtures` para `OWNER` y docente de la comisión.
- Nombre del caso parametrizado: `"{role} {method} {path} -> {expected}"`, para que el
  reporte de Surefire diga la celda exacta.

### El problema del 400 antes del 403

Con `@PreAuthorize` en el método del controller, Spring MVC resuelve y valida los
argumentos (`@Valid @RequestBody`) **antes** de invocar el proxy de seguridad. Un rol sin
permiso que manda un cuerpo inválido recibe 400, no 403. Por eso la matriz manda un
cuerpo **válido** (del spec o de la columna `body`) y trata un 400 en una celda `DENY`
como falla "no concluyente", nunca como éxito.

### Cómo se completa la primera vez

1. Un generador de una sola vez (test `@Disabled` o `main` en `src/test`, borrado antes
   del PR) recorre los mappings × roles y vuelca lo observado al CSV.
2. El agente **revisa celda por celda** contra `@PreAuthorize`, `SecurityConfig` y la
   tabla de rutas del front (`frontend/src/features/*/routes.jsx`) y marca en el reporte
   del PR toda celda sospechosa (por ejemplo, un endpoint de staff sin `@PreAuthorize`
   que hoy deja pasar a un `ALUMNO`).
3. Las sospechosas **no se corrigen en este PR**: quedan en el CSV como `ALLOW` (lo que el
   código hace) y en una lista de hallazgos para que Gabriel decida (pregunta abierta 4).

## Observabilidad

No agrega nada observable en producción. El reporte de Surefire es la salida: una celda
fallida dice rol, método, ruta, esperado y obtenido.

## Migración

No aplica.

## Tests

- `everyHandlerMappingHasExactlyOneMatrixRow` y `everyMatrixRowMatchesAnExistingMapping`
  (completitud en los dos sentidos).
- `roleAccessMatchesMatrix` (parametrizado: filas × 6 columnas).
- `ownerCanAccessAndNonOwnerGets404` (parametrizado: filas `OWNER`).
- `instructorOfAnotherSectionGets403` para los endpoints con `NotOwnSectionException`.
- `deniedCellAnsweringBadRequestFailsAsInconclusive` (prueba del propio arnés con un
  controller de test).

## Costo en CI

~312 × 6 ≈ 1.900 requests MockMvc más ~60 de propiedad, con el contexto ya levantado por
la suite: estimado **+1 a 2 min** al job `backend`. Corre en cada PR dentro de `verify`.

## Criterio: cuándo un PR tiene que tocar esto

- **Siempre** que agregue, borre o cambie la ruta o el método de un endpoint (lo fuerza el
  test de completitud).
- Siempre que cambie un `@PreAuthorize`, una regla de `SecurityConfig` o una
  verificación de propiedad: el diff del CSV es la evidencia de que el cambio de acceso
  fue intencional.

## Riesgos y mitigaciones

| Riesgo | Mitigación |
|---|---|
| Completar 312 filas a mano es caro y propenso a error | Generador de una sola vez que vuelca lo observado; el agente revisa, no tipea |
| La matriz "congela" un agujero existente como `ALLOW` | Lista de hallazgos explícita en el PR y en [[Deuda técnica y gaps de QA]]; la corrección es otro PR |
| Choque con la Fase 3 (Modularización) o con V2-02d1/V2-02d2 que mueven controllers | El CSV indexa por método + ruta, no por clase: mover un controller de paquete no lo rompe; un rename de ruta sí, y es correcto que falle |
| 400 antes del 403 da falsos verdes | Cuerpo válido del spec + 400 en `DENY` = falla no concluyente |
| Tiempo de CI | Celdas en el mismo contexto, sin reinicios; si supera 2 min, paralelizar por módulo con `@Execution(CONCURRENT)` |

## Verificación

- [ ] `./mvnw clean verify` completo en verde (semáforo).
- [ ] Prueba negativa en el PR: quitar un `@PreAuthorize` en una rama local hace fallar la celda correcta.
- [ ] Prueba negativa: un endpoint de test sin fila hace fallar la completitud.
- [ ] Lista de hallazgos (celdas sospechosas) en el cuerpo del PR y en Obsidian.
- [ ] Fila "Seguridad" del mapa en `testing.md`: matriz "En uso"; ZAP sigue "Propuesto".

**Estimado:** ~300k tokens (riesgo de desvío alto por la revisión de 312 filas).
