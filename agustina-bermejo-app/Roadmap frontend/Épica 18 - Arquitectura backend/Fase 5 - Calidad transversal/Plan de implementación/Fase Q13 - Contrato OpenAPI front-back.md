---
proyecto: agustina-bermejo-app
tipo: spec de fase
estado: diseñada, no implementada
---

# Fase Q13 — Contrato OpenAPI front-back

Parte de [[Plan de implementación - Pruebas de sistema]]. Dos PRs, un agente por PR:
**Q13a** (backend: spec, instantánea, cambios incompatibles) y **Q13b** (front: los mocks
de MSW validados contra el spec). Verificado en `origin/develop` `b5ee88e2`.

## Depende de

- Q13a: nada. Q13b: Q13a mergeado.
- Conviene que Q13a mergee **antes de V2-02d2** (DTO nuevo + front del Motor v2): es el
  primer cambio grande de contrato planificado y el que más se beneficia de ver el diff
  del spec en el PR.
- **Queda sin resolver al terminar:** las respuestas de error (`ApiError`, códigos de
  negocio) quedan en el spec pero no se validan los mocks de error en Q13b si el backend
  no los declara por endpoint (ver riesgos). No se genera cliente ni tipos para el front.

## Pregunta de riesgo que responde

¿El front y el back hablan el mismo idioma, o un cambio del backend rompe al front en
silencio? Hoy los dos lados se prueban **cada uno contra su propia idea del otro**: Karate
verifica la respuesta real del backend, y los 69 archivos de test del front verifican
pantallas contra **157 URLs mockeadas a mano en MSW** (`frontend/src/test/mocks/handlers.js`
y handlers locales de cada test). Si el backend renombra `dueDate` a `dueOn`, Karate se
actualiza, el mock del front sigue diciendo `dueDate`, todos los tests quedan verdes y la
pantalla muestra vacío en producción.

## Contexto verificado

- `backend/pom.xml`: Spring Boot 3.5.7, **sin springdoc**.
- `frontend/package.json`: React 19 + Vite, **JavaScript sin TypeScript**; `msw ^2.15.0`,
  `zod ^3.25.76` ya instalado.
- `frontend/src/test/setup.js:50`: `server.listen({ onUnhandledRequest: 'error' })`: un
  request sin handler ya falla. Falta que el handler **coincida con el backend real**.
- `frontend/src/api/client.js:5`: base `VITE_API_BASE_URL ?? 'http://localhost:8080'`,
  sin prefijo de API: las rutas del front son las rutas del controller tal cual.
- Seguridad: `SecurityConfig` no tiene `permitAll` para `/v3/api-docs`.

## Flujo (spec funcional)

El "usuario" es quien cambia un endpoint o una pantalla:

1. **Cambio de backend compatible** (agrega un campo opcional a una respuesta): el test
   de instantánea falla con "el spec cambió, regenerá con `-Dopenapi.update=true`". El
   desarrollador regenera, el diff de `contracts/openapi.json` aparece en el PR y el
   revisor ve el cambio de contrato en una línea.
2. **Cambio de backend incompatible** (renombra o borra un campo, cambia un tipo, agrega
   un parámetro obligatorio): además, `oasdiff breaking` contra el spec de la rama base
   falla. El PR solo pasa si **en el mismo PR** se adapta el front (y sus mocks, que Q13b
   valida contra el spec nuevo), o si se agrega la etiqueta `contract-break-approved`
   (pregunta abierta 5).
3. **Cambio de front** que agrega un mock con una ruta o un campo que el backend no tiene:
   el test de Vitest de esa pantalla falla diciendo qué ruta o qué campo no existe en el
   spec.

Criterios de aceptación:

- Dado un PR que cambia un DTO de respuesta sin regenerar la instantánea, entonces falla
  `verify`.
- Dado un PR que borra un campo usado por una respuesta, entonces falla el paso
  `oasdiff breaking` con el nombre del campo y la operación.
- Dado un handler de MSW para `GET /me/program-enrollments/:id/invoices` que devuelve
  un campo que el spec no declara, entonces el test que lo usa falla con la operación y la
  ruta JSON del campo sobrante.
- Dado un handler de MSW para una ruta o método que no existe en el spec, entonces el
  test falla.
- Dado un request del front con un cuerpo que no cumple el `requestBody` del spec,
  entonces el test falla.
- Dado el perfil de producción, entonces `/v3/api-docs` y Swagger UI no se exponen.

## Patrón de diseño usado

- **Golden Master / instantánea**: el spec generado se compara contra el versionado; el
  diff es la conversación del PR.
- **Contrato del proveedor + verificación del consumidor**: el backend publica el
  contrato (springdoc, desde el código real, no escrito a mano); el front verifica sus
  dobles de prueba contra ese contrato. No es consumer-driven (Pact) a propósito: hay un
  solo consumidor en el mismo repo y no hace falta un broker.
- **Decorator** (GoF) sobre los handlers de MSW: `withContract(handler)` envuelve el
  handler original y valida request y respuesta sin reescribir ningún handler ni ninguna
  pantalla.

## Diseño técnico — Q13a (backend)

- Dependencia `org.springdoc:springdoc-openapi-starter-webmvc-api` (la serie 2.8.x, la
  que corresponde a Boot 3.5). Sin Swagger UI en el jar de producción salvo decisión
  contraria (pregunta abierta 8).
- Propiedades: `springdoc.api-docs.enabled=false` por defecto; `true` en los perfiles
  `local` y `test`. `SecurityConfig` hace `permitAll` de `/v3/api-docs/**` **solo cuando**
  la propiedad está activa (bean condicional), así el perfil de producción no lo expone.
- `OpenApiCustomizer` del proyecto (en `config/`):
  - marca como `required` todo componente de un `record` de respuesta que no sea
    `Optional` ni lleve `@Nullable`, para que "el campo puede faltar" sea explícito;
  - publica los `enum` como `enum` del schema (los valores que el front traduce al
    castellano);
  - declara el esquema de seguridad `bearerAuth`.
- `OpenApiSnapshotTest` (`AbstractIntegrationTest` + MockMvc): pide `/v3/api-docs`,
  normaliza (orden de claves, sin `servers`) y compara con
  `contracts/openapi.json` en la raíz del repo. Con `-Dopenapi.update=true` lo reescribe.
  Ubicación en la raíz (no en `backend/`) porque es de los dos lados.
- Paso nuevo en el job `backend` de `ci.yml`, solo en `pull_request` (con `git fetch origin ${{ github.base_ref }} --depth=1` antes, porque el checkout es superficial):
  `git show origin/${{ github.base_ref }}:contracts/openapi.json > base.json` y
  `oasdiff breaking base.json contracts/openapi.json --fail-on ERR` (imagen Docker
  oficial de oasdiff, versión fijada). Si la base todavía no tiene el archivo, el paso se
  saltea.
- Q13a **no** agrega anotaciones `@Operation`/`@Schema` a los 62 controllers: el spec sale
  de las firmas reales. Se anota solo lo que springdoc no infiere bien (multipart,
  respuestas `ResponseEntity<?>`), con la lista en el PR.

## Diseño técnico — Q13b (front)

- `frontend/src/test/contract/` (solo tests, no entra al bundle):
  - `loadContract.js`: lee `../../../contracts/openapi.json` (ruta relativa al repo, el
    front no copia el archivo).
  - `matchOperation.js`: dada `method` + URL del request mockeado, encuentra la
    operación del spec (`/me/invoices/{id}/...` contra `/me/invoices/42/...`).
  - `validateAgainstContract.js`: compila con **Ajv** (dependencia de desarrollo nueva,
    con `ajv-formats`) el schema del `requestBody` y de la respuesta del status que
    devuelve el mock; para la validación de respuestas inyecta
    `additionalProperties: false` en los objetos, porque el riesgo real es el mock con un
    campo que el backend no manda.
  - `withContract.js`: el Decorator. Recibe un handler de MSW y devuelve otro que llama
    al original, valida request y respuesta y lanza un error legible si no cumplen.
- `frontend/src/test/mocks/server.js` envuelve **todos** los handlers con `withContract`,
  y `setup.js` intercepta `server.use(...)` para que los handlers locales de cada test
  también se validen. Ninguna pantalla ni hook cambia.
- **Línea base de desvíos**: `frontend/src/test/contract/contract-baseline.json` lista
  los desvíos que existen al implementar (operación + motivo). Un desvío listado no hace
  fallar; uno nuevo sí. Cada entrada de la línea base es deuda: va a
  [[Deuda técnica y gaps de QA]] y se arregla en su propio PR. La línea base solo puede
  achicarse (test que lo verifica contra la versión de la rama base).
- Zod no se usa para esto: duplicaría el contrato a mano. Ajv lee el spec generado.

## Cómo se evita que un cambio de backend rompa al front en silencio

1. El cambio de DTO obliga a regenerar `contracts/openapi.json` (Q13a, instantánea).
2. Si es incompatible, `oasdiff` lo marca en el mismo PR (Q13a).
3. Al regenerar el spec, los tests del front que mockean esa operación **dejan de pasar**
   porque sus mocks ya no cumplen el contrato nuevo (Q13b). El PR de backend no puede
   mergearse con el front roto: el job `frontend` corre en el mismo PR.
4. Lo que sigue sin cubrir (que la pantalla **lea** bien un campo que sí existe) lo
   cubren los tests de componente actuales y los flujos E2E de Q14.

## Observabilidad

No agrega nada en producción. En CI: el diff de `contracts/openapi.json` en el PR y el
reporte de `oasdiff` en el log del paso.

## Migración

No aplica.

## Tests

Q13a:
- `generatedSpecMatchesCommittedSnapshot`.
- `apiDocsAreNotExposedWithoutTheProperty` (contexto con `springdoc.api-docs.enabled=false` ⇒ 404 o 401).
- `recordComponentsAreRequiredUnlessNullable` (customizer, sobre un DTO conocido).

Q13b:
- `mockWithUndeclaredFieldFailsContractValidation`.
- `mockForUnknownOperationFailsContractValidation`.
- `requestBodyNotMatchingSchemaFailsContractValidation`.
- `baselinedDeviationDoesNotFailButNewOneDoes`.
- `baselineCanOnlyShrink`.
- La suite completa del front (69 archivos) en verde con la línea base.

## Criterio: cuándo un PR tiene que tocar esto

- Todo PR que cambie un controller, un DTO o un enum expuesto regenera la instantánea (lo
  fuerza el test). No hay que escribir tests nuevos de contrato: el contrato es el spec.
- Todo PR de front que agrega un mock lo valida solo. Si el endpoint todavía no existe en
  el backend (front primero, regla del proyecto), el mock entra a la línea base con el
  motivo "endpoint planificado en <fase>" y sale cuando el backend se mergea.

## Riesgos y mitigaciones

| Riesgo | Mitigación |
|---|---|
| El spec inferido es pobre (todo opcional, `object` genérico) y la validación no atrapa nada | `OpenApiCustomizer` con `required` por defecto en records; revisión en el PR de Q13a de 5 operaciones críticas (facturas, pagos, solicitudes) |
| Primera corrida de Q13b con decenas de desvíos | Línea base que solo se achica; Q13b no corrige mocks, los registra |
| Fixtures que no siguen el contrato a propósito (probar que la pantalla tolera un campo nulo) | El test declara el desvío con `withContract.allow(...)` local y motivo |
| Ruido de `oasdiff` en cambios intencionales (V2-02a ya hizo renombres masivos) | Etiqueta `contract-break-approved` (pregunta abierta 5), siempre con el front adaptado en el mismo PR |
| Respuestas de error no declaradas por endpoint | Fuera de alcance de Q13b; se documenta en Deuda técnica si se quiere declararlas |

## Verificación

- [ ] Q13a: `./mvnw clean verify` en verde (semáforo); `contracts/openapi.json` versionado; `oasdiff` corre en un PR de prueba con un campo borrado y falla.
- [ ] Q13a: con perfil sin `local`/`test`, `curl localhost:8080/v3/api-docs` no responde el spec.
- [ ] Q13b: `npm ci && npm run lint && npm run build && npm run test` en verde.
- [ ] Q13b: prueba negativa: agregar un campo inventado a un mock rompe el test que lo usa.
- [ ] Fila "OpenAPI + validación en ambos lados" del mapa en `testing.md` en "En uso".

**Estimado:** Q13a ~180k, Q13b ~220k tokens.
