---
proyecto: tribu
tipo: spec técnica
estado: diseño
rama base: develop
---

# Spec — Integración con IA por MCP (Fase 11)

Plan: [[Plan de implementación - Tribu MVP]] · Arquitectura: [[Arquitectura - Monolito modular hexagonal]] · Grilla: [[Spec - Grilla de planes, promociones y beneficios]] · Índice: [[Indice]]

## Qué resuelve

Que una persona pueda decirle a **su** asistente de IA (Claude, ChatGPT o cualquier cliente MCP) "armame un quiz de 8 preguntas para repasar la clase de hoy con estas notas" y obtener una presentación de Tribu lista para editar o presentar, **sin salir del chat**. También puede editarla conversando y preguntar cómo le fue a la sesión. La integración está **incluida en Completo, con un límite diario de llamadas configurable** (P-167).

## Costo (respuesta a "necesito entender el costo")

| Concepto | Costo para Tribu | Por qué |
|---|---|---|
| Tokens de IA | **0** | El modelo corre en la cuenta del usuario (su Claude o ChatGPT). Tribu solo expone herramientas; nunca llama a un LLM en este flujo |
| Infraestructura | **Prácticamente 0** | El servidor MCP es otro adapter de entrada dentro del mismo `api` (como los controllers REST), sin estado y sobre HTTP. Llama a los mismos use cases. El tráfico esperado es mucho menor que el de una sesión en vivo |
| Autenticación | 0 en licencias | OAuth 2.1 con el servidor de autorización que ya tenemos (plugin MCP/OIDC de Better Auth). El usuario conecta con su login de Tribu, sin API keys |
| Desarrollo | Una fase de tamaño medio | Unas 12 herramientas sobre use cases que ya existen, OAuth y un set de pruebas contra clientes reales |
| Mantenimiento | Bajo | Hay que seguir la evolución del protocolo MCP y de los directorios de conectores (Claude, ChatGPT), que piden revisión para aparecer listados |
| **Lo que sí costaría** | Tokens propios | Solo si además se construye la **IA dentro del editor** ("Crear con IA" en la app), porque ahí el que llama al modelo es Tribu. Es otra función, fuera de esta fase: ver "Fuera de alcance" |

Conclusión: el MCP es la forma **más barata** de tener IA en el producto, porque la paga el usuario con su suscripción de IA. La referencia lo incluye en todos los planes; Tribu lo pone en **Completo con un límite diario configurable** (P-167): es la función que diferencia al plan y el límite acota la carga del servidor y el contenido que se genera por cuenta.

## Depende de

- [[Spec - Editor y opción múltiple en vivo]] y los handlers de tipos de las Fases 4 a 6: el MCP crea slides con los mismos `QuestionTypeHandler` y esquemas zod.
- [[Spec - Resultados, historial y exportación]]: la herramienta de resumen de resultados.
- [[Spec - Grilla de planes, promociones y beneficios]]: las features `ai.mcp` (BOOLEAN), `ai.mcp.results` (BOOLEAN) y `ai.mcp.calls_per_day` (QUOTA por día), **las tres en Completo** (P-167), más el interruptor de IA del workspace. La grilla ya las tiene: Gratis = – / – / 0; Completo = ✓ / ✓ / 500 (valor de ejemplo, P-14, editable desde la consola sin deploy); quedan *futuro* hasta la versión de la grilla que acompaña este lanzamiento (G-67).
- `IdentityProvider` y Better Auth (Fase 1), y `RateLimiter` (Fase 1).

## Decisiones de producto (propuestas, alineadas con la referencia)

| # | Decisión |
|---|---|
| IA-1 | Incluido en **Completo, con límite diario configurable** (P-167): `ai.mcp` y `ai.mcp.results` = ✓ solo en Completo, y `ai.mcp.calls_per_day` = QUOTA por día por organización (500 de ejemplo, editable en la grilla). La prueba de 7 días de Completo también lo incluye. Un beneficio o una promoción puede darlo a otra organización, como cualquier feature |
| IA-2 | **Nada se presenta ni se comparte solo.** Crear devuelve un link al editor y un resumen de lo creado, y el asistente pide confirmación antes de cualquier acción destructiva (borrar slides o presentaciones) |
| IA-3 | Solo trabaja sobre presentaciones **propias** o con rol EDIT (Fase 9). No toca resultados ni participantes, salvo leer el resumen con IA-1 |
| IA-4 | Un único interruptor de IA del workspace (`workspace.ai_enabled`) apaga el MCP y cualquier IA futura del editor. En Empresas lo controla el Admin; por defecto está encendido |
| IA-5 | Los datos de Tribu no se usan para entrenar modelos, y la página lo dice con link a la política |
| IA-6 | Fuera del MVP de esta fase: imágenes, Encuestas/Pulsos y editar presentaciones de otros con rol COMMENT o VIEW |

## Flujos de usuario

**IA1 — Conectar.**
1. El usuario agrega "Tribu" como conector en su asistente (URL `https://tribu.app/mcp`, o desde el directorio de conectores cuando esté listado).
2. El asistente abre el login de Tribu (OAuth). El usuario ingresa y ve la pantalla de consentimiento: "{Cliente} quiere: ver y crear presentaciones en tu cuenta · ver resúmenes de resultados", con Permitir / Cancelar. Si la cuenta no tiene `ai.mcp`, en lugar del consentimiento ve el patrón de función paga de la Fase 8: el `UpgradeDialog` ("Integración con IA es parte de Completo", con "Ver planes" y "Ahora no"); "Ahora no" vuelve al cliente con `access_denied`. Si igual llega a llamar una herramienta (por ejemplo, una conexión de cuando tenía Completo), responde con el aviso de IA6.
3. Al permitir, vuelve al chat conectado.
4. En Tribu, **Configuración → Integraciones de IA** lista las conexiones (cliente, fecha y último uso) con "Revocar".

**IA2 — Crear.** "Ármame una presentación para la reunión mensual: un rompehielos, una votación de prioridades y cierra con preguntas."
1. El asistente llama a `create_presentation` con las slides.
2. Tribu la crea como cualquier otra y devuelve el link al editor, el código para presentar y el resumen ("5 slides: Nube de palabras, Opción múltiple…").
3. El asistente se lo muestra al usuario.

**IA3 — Editar conversando.** "Cambia la segunda pregunta por un quiz con 4 opciones y la correcta es la C", "borra la última", "pon el tema oscuro", "renómbrala". Cada pedido se traduce a una herramienta. Borrar exige `confirm: true`, que el asistente solo manda después de preguntarle al usuario.

**IA4 — Comprender resultados** (Completo). "¿Cómo le fue a la clase de ayer?" El asistente llama a `get_results_summary` y recibe el resumen estructurado (participación, % correctas del quiz, top respuestas, nube agrupada, preguntas de Q&A más votadas). El asistente redacta la conclusión. Sin `ai.mcp.results`, la herramienta responde que requiere Completo, con el link a `/planes`.

**IA6 — Plan y límite diario** (P-167).
- Sin `ai.mcp` (Gratis, una prueba vencida o una bajada de plan con una conexión previa), toda herramienta responde `isError: true` con 402 `UPGRADE_REQUIRED` (`feature: ai.mcp`, `requiredPlan: COMPLETE`) y el texto "La integración con IA está incluida en Completo. Puedes ver los planes en {link a /planes}". No se ejecuta nada. La conexión no se revoca: si la cuenta pasa a Completo, la siguiente llamada funciona.
- Con `ai.mcp`, cada llamada a una herramienta que pasa la autenticación y el plan **cuenta una unidad** de `ai.mcp.calls_per_day` de su organización (el límite es por organización, como dice la grilla). Las que fallan por validación o por permisos también cuentan; las rechazadas por el límite, no.
- El contador se reinicia a las 00:00 de la zona horaria de la organización (G-68). Al superar el límite, la herramienta responde 429 `MCP_DAILY_LIMIT_REACHED` con `limit` y `resetsAt` y el texto "Llegaste al límite de {limit} llamadas de hoy. Se renueva a las {hora}", sin ejecutar nada.
- Cambiar el valor de la QUOTA en la consola (o darlo por un beneficio, que se combina con `QuotaMerge`) aplica en la llamada siguiente, sin deploy.
- "Configuración → Integraciones de IA" muestra el uso del día: "Hoy: {usadas} de {limit} llamadas".

**IA5 — Página de marketing `/funciones/mcp`** (plantilla de la Fase 10.1, con secciones propias):
- hero "Conecta Tribu con tu IA";
- logos de los clientes compatibles (Claude, ChatGPT y "Próximamente" para los demás);
- 3 bloques: Crear en el chat, Editar en el chat, Entender tus resultados;
- **un prompt de ejemplo en una caja con borde degradado y botón "Copiar"**, más 4 ejemplos copiables (Inicio de proyecto, Repaso de la clase, Capacitación, Rompehielos);
- "Quién puede usarlo": cuentas con Completo (también en la prueba de 7 días), con el límite diario de la grilla (M15 de la [[Spec - Sitio de marketing|Fase 10.1]]);
- FAQ (entrenamiento, conectar y revocar, IA desactivada, qué no puede hacer, qué pasa si crea algo incorrecto);
- CTA "Conectar" con Completo; sin sesión o sin Completo, "Ver planes".

## Herramientas MCP (contrato)

Servidor con `@modelcontextprotocol/sdk` (TypeScript), transporte **Streamable HTTP** en `/mcp`, dentro de `apps/api` como adapter de interfaz (`modules/ai-connector/interface/mcp`). Cada herramienta valida su input con el **mismo esquema zod** de `packages/contracts` y llama a un use case existente.

| Herramienta | Input (resumen) | Use case | Notas |
|---|---|---|---|
| `list_presentations` | `search?`, `limit` ≤ 20 | `BrowseLibrary` | Solo propias o con EDIT |
| `get_presentation` | `presentationId` | `GetEditorPresentation` | Slides con tipo, título y opciones (sin resultados) |
| `create_presentation` | `name`, `slides[]` (tipo + contenido validado por el handler), `themeKey?` | `CreatePresentation` + `CreateSlide` en una transacción | Devuelve `editorUrl`, `presentUrl` y `summary` |
| `add_slides` | `presentationId`, `afterSlideId?`, `slides[]` | `CreateSlide` | Máximo 20 por llamada |
| `update_slide` | `slideId`, cambios parciales | `UpdateSlide` / `UpsertChoices` / `UpdateQuestionConfig` | Respeta `ResultsLockPolicy` (409 → mensaje explicativo) |
| `delete_slide` | `slideId`, `confirm: true` | `DeleteSlide` | Sin `confirm`, error "Pide confirmación al usuario" |
| `reorder_slides` | `presentationId`, `slideIds[]` | `ReorderSlides` | |
| `rename_presentation` | `presentationId`, `name` | `RenamePresentation` | |
| `set_theme` | `presentationId`, `themeKey` | `ApplyTheme` | Solo temas disponibles por entitlement |
| `list_themes` | — | `ListThemes` | |
| `get_join_info` | `presentationId` | `GetJoinInfo` | Link de presentación y código **solo si hay una sesión abierta** (no inicia sesiones) |
| `get_results_summary` | `presentationId`, `sessionId?` | `GetResultsSummary` + agregados por pregunta | Requiere `ai.mcp.results` (Completo); **sin nombres de participantes** |

- **Errores**: las herramientas devuelven `isError: true` con un mensaje accionable en el idioma del usuario. Ninguna expone stack traces ni IDs internos que no sirvan.
- **Recursos y prompts MCP**: se publican los prompts de ejemplo de IA5 como `prompts` del servidor, para que el cliente los ofrezca.
- **Límites**: dos capas distintas. (1) **Plan**: `ai.mcp.calls_per_day`, QUOTA por día de la grilla (500 de ejemplo en Completo, configurable), contada en `usageCounter` por organización; al superarla, 429 `MCP_DAILY_LIMIT_REACHED` (IA6). (2) **Antiabuso técnico**, igual para todos y no configurable por plan: 60 llamadas por minuto y 500 slides creadas por día por cuenta (`RateLimiter`); al superarlo, 429 `TOO_MANY_ATTEMPTS` con `retryAfterSeconds`.

## Patrones de diseño usados

- **Ports & Adapters (reutiliza la arquitectura)**: el MCP es **otro adapter de entrada**, al mismo nivel que los controllers REST. No agrega lógica de negocio: traduce herramienta → use case → respuesta. Por eso no aumenta el costo de mantenimiento del dominio.
- **Command**: cada herramienta es un comando con input validado por zod; `McpToolRegistry` las registra a partir de una lista tipada (`defineTool({ name, input, useCase, map })`).
- **Anti-Corruption Layer**: `McpResponseMapper` convierte las entidades a un texto y un `structuredContent` estables para el modelo (nombres claros, sin campos internos).
- **Specification (reutiliza)**: `PresentationAccessPolicy` y `EntitlementPolicy` deciden permisos y plan en cada llamada; `McpCallQuotaGuard` consume `ai.mcp.calls_per_day` con el `UsageCounter` de la Fase 8 antes de llamar al use case.
- **Puerto `AuthorizationServer`**: el OAuth para clientes MCP se implementa con el plugin de Better Auth detrás de este puerto, por si hace falta pasar a otro proveedor (Auth0, WorkOS).

## Backend

### Schema (migración `0011_ai_connector`)

```ts
oauthClient:      lo gestiona Better Auth (registro dinámico de clientes MCP)
aiConnection:     id uuid pk, userId → user, organizationId → organization, clientName varchar(80), scopes text[], createdAt, lastUsedAt, revokedAt null
aiToolCall:       id uuid pk, connectionId → aiConnection, tool varchar(40), ok boolean, errorCode varchar(40) null, durationMs int, createdAt
organization +=   aiEnabled boolean default true
```

`aiToolCall` es solo auditoría y métricas: **no guarda el contenido** de los inputs.

### Endpoints

| Método | Ruta | Qué |
|---|---|---|
| POST/GET | `/mcp` | Servidor MCP (Streamable HTTP) |
| GET | `/.well-known/oauth-authorization-server`, `/.well-known/oauth-protected-resource` | Metadata OAuth para clientes MCP |
| GET / DELETE | `/api/settings/ai-connections` · `/:id` | Listar y revocar conexiones |
| PATCH | `/api/workspace/ai` | Interruptor de IA (solo Admin) |

## Criterios de aceptación

Niveles: U · C · I · E (con un cliente MCP de prueba del SDK) · NF.

### Conexión y seguridad

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F11-01 | Un cliente MCP sin token | Llama a `/mcp` | 401 con `WWW-Authenticate` que apunta a la metadata OAuth | I | `mcp-auth.int › sin token` |
| F11-02 | El flujo OAuth con PKCE | Se completa | El cliente obtiene un token con los scopes `presentations:read`, `presentations:write` y, si corresponde, `results:read` | I, E | `mcp-auth.int › oauth` |
| F11-03 | La pantalla de consentimiento | Se muestra | Nombra al cliente y lista los permisos en lenguaje llano; "Cancelar" vuelve al cliente con `access_denied` | E | `consent.e2e` |
| F11-04 | Una conexión activa | Se revoca desde Configuración → Integraciones de IA | La siguiente llamada da 401 inmediatamente | I, E | `ai-connections.int › revocar` |
| F11-05 | El workspace con `aiEnabled=false` | Se llama cualquier herramienta | Error "La IA está desactivada en tu espacio de trabajo. Pídele a un administrador que la active", sin efectos y sin consumir el límite diario | I | `mcp.int › ia apagada` |
| F11-06 | Un no-Admin | Intenta cambiar el interruptor de IA | 403 | I | `workspace-ai.int` |
| F11-07 | 61 llamadas en un minuto | La 61 | 429 `TOO_MANY_ATTEMPTS` con `retryAfterSeconds`; no se ejecuta ni consume el límite diario | I | `mcp.int › rate limit` |
| F11-08 | Cualquier llamada | Se registra | `aiToolCall` con herramienta, resultado y duración, **sin el contenido del input** | I | `mcp-audit.int` |

### Herramientas

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F11-09 | `create_presentation` con 5 slides válidas (nube, opción múltiple, quiz, escala y Q&A) | Se llama | Crea la presentación en una transacción y devuelve `editorUrl`, `presentUrl` y un `summary` con los 5 tipos en orden; en el editor se ve igual | I, E | `mcp-tools.int › crear` |
| F11-10 | Una slide inválida dentro de `create_presentation` (por ejemplo, un quiz sin opciones) | Se llama | No se crea nada (rollback) y el error dice qué slide y qué campo, en lenguaje claro | I | `mcp-tools.int › crear inválida` |
| F11-11 | Un quiz creado por MCP con `correct` | Se presenta | Funciona igual que uno creado a mano (Fase 4) | E | `mcp-tools.e2e › quiz` |
| F11-12 | `update_slide` sobre una slide con resultados que borra una opción | Se llama | Error con `RESULTS_LOCK` explicado ("Esta pregunta ya tiene respuestas; bórralas desde Tribu para hacer ese cambio") | I | `mcp-tools.int › lock` |
| F11-13 | `delete_slide` sin `confirm: true` | Se llama | Error "Pide confirmación al usuario antes de borrar", sin borrar | I | `mcp-tools.int › confirmar` |
| F11-14 | Cualquier herramienta sobre una presentación ajena o con rol COMMENT o VIEW | Se llama | Error "No encontramos esa presentación" (sin revelar que existe) | I | `mcp-tools.int › acceso` |
| F11-15 | `get_join_info` sin sesión abierta | Se llama | Devuelve el link al editor y "Para obtener el código, inicia la presentación desde Tribu"; **no** inicia una sesión | I | `mcp-tools.int › join info` |
| F11-16 | `set_theme` con un `themeKey` que la cuenta no tiene disponible | Se llama | Error "Ese tema no está disponible en tu cuenta" con la sugerencia de usar `list_themes`; el tema no cambia | I | `mcp-tools.int › entitlement tema` |
| F11-17 | Una organización con `ai.mcp` por un beneficio pero sin `ai.mcp.results` | Llama a `get_results_summary` | 402 `UPGRADE_REQUIRED` con `feature: ai.mcp.results` y `requiredPlan: COMPLETE`; el texto dice "Ver resultados con IA está incluido en Completo" con el link a `/planes` | I | `mcp-tools.int › resultados sin feature` |
| F11-18 | `get_results_summary` en Completo, con una sesión de 30 participantes | Se llama | Devuelve participación, % correctas, top 5 por pregunta, grupos de la nube y top 5 de Q&A, **sin ningún nickname** | I | `mcp-tools.int › resultados` |
| F11-19 | `list_presentations` | Se llama | Devuelve como máximo 20, solo propias o con EDIT, ordenadas por última modificación | I | `mcp-tools.int › listar` |
| F11-20 | El catálogo de herramientas (`tools/list`) | Se pide | Cada herramienta tiene descripción y `inputSchema` generados desde zod, sin campos internos | U | `mcp-registry.spec` |
| F11-21 | Los prompts del servidor (`prompts/list`) | Se piden | Lista los 4 ejemplos de IA5 en el idioma efectivo de la cuenta | I | `mcp-prompts.int` |
| F11-22 | Un cliente real (Claude) | Se corre el guion de prueba manual (conectar, crear, editar, borrar con confirmación, resumen) | Cada paso funciona sin errores y el asistente pide confirmación antes de borrar | E (manual) | `checklist › claude` |


### Plan y límite diario (P-167)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F11-26 | La grilla vigente | Se corre la validación del seed de la grilla | `ai.mcp` y `ai.mcp.results` son BOOLEAN ✓ solo en `COMPLETE`; `ai.mcp.calls_per_day` es QUOTA con período `DAY`, 500 en `COMPLETE` y 0 en `FREE` | U | `grid-seed.spec › mcp` |
| F11-27 | Una cuenta con una conexión creada cuando tenía Completo, que bajó a Gratis | Llama a `create_presentation` | `isError: true` con 402 `UPGRADE_REQUIRED` (`feature: ai.mcp`, `requiredPlan: COMPLETE`) y el link a `/planes`; no se crea nada, no se consume el límite y la conexión sigue activa | I | `mcp-plan.int › gratis` |
| F11-28 | Una cuenta en Gratis | Completa el login OAuth desde su asistente | En lugar de la pantalla de consentimiento ve el `UpgradeDialog` "Integración con IA es parte de Completo" con "Ver planes" y "Ahora no"; "Ahora no" vuelve al cliente con `access_denied` y no se crea `aiConnection` | E | `consent.e2e › sin plan` |
| F11-29 | Una cuenta con la prueba de 7 días de Completo que termina el 10-mar a las 12:00 | Llama a una herramienta el 10-mar a las 11:59 y otra a las 12:01 | La primera funciona; la segunda da 402 `UPGRADE_REQUIRED`; la conexión no se revoca y, al comprar Completo, la siguiente llamada funciona | I (FakeClock) | `mcp-plan.int › fin de prueba` |
| F11-30 | Una organización en Completo con límite 500, zona horaria `America/Argentina/Buenos_Aires` y 500 llamadas hoy | Una de sus cuentas hace la llamada 501 a las 18:00 | 429 `MCP_DAILY_LIMIT_REACHED` con `limit: 500` y `resetsAt` a las 00:00 de mañana en Buenos Aires; el texto dice "Llegaste al límite de 500 llamadas de hoy. Se renueva a las 0:00"; no se ejecuta ni cuenta. A las 00:01 la llamada funciona (G-68) | I (FakeClock) | `mcp-quota.int › límite diario` |
| F11-31 | Dos personas de la misma organización en Completo con límite 500 | Una hace 300 llamadas y la otra 200 | La llamada siguiente de cualquiera de las dos da `MCP_DAILY_LIMIT_REACHED`: el límite es por organización; otra organización no se ve afectada | I | `mcp-quota.int › por organización` |
| F11-32 | Una organización con 500 llamadas hoy | El staff sube `ai.mcp.calls_per_day` de Completo a 800 y publica / un beneficio le suma 200 | La llamada siguiente funciona sin deploy ni reiniciar el contador; el nuevo tope es 800 / el que resulta de `QuotaMerge` (G-68) | I | `mcp-quota.int › configurable` |
| F11-33 | Una llamada con un input inválido y una rechazada por `MCP_DAILY_LIMIT_REACHED` | Se procesan | La inválida cuenta una unidad; la rechazada por el límite no. "Configuración → Integraciones de IA" muestra "Hoy: {usadas} de {limit} llamadas" con el número correcto | I, E | `mcp-quota.int › qué cuenta`, `ai-connections.e2e › uso` |

### Marketing

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F11-23 | `/funciones/mcp` | Se toca "Copiar" en el prompt principal o en un ejemplo | El texto exacto queda en el portapapeles y el botón muestra "Copiado" 2 s; si el portapapeles falla, el texto queda seleccionado | E | `mcp-page.e2e › copiar` |
| F11-24 | La caja del prompt | Se renderiza | Tiene el borde degradado (tokens) y fuente monoespaciada | E | `mcp-page.e2e › estilo` |
| F11-25 | `/funciones/mcp` | Se valida | Sigue la plantilla de la Fase 10.1 (F101-11, con las secciones de ejemplos en lugar de "3 pasos"), su FAQ responde las 5 preguntas de IA5 y "Quién puede usarlo" dice Completo con el límite diario de la grilla (F101-47) | E | `mcp-page.e2e › estructura` |

## Códigos de error nuevos

Hay que sumarlo al [[Plan de implementación - Tribu MVP#Registro central de `ErrorCode`]].

| Código | HTTP | Mensaje (es-419) | Mensaje (en) | Detalle | Criterios |
|---|---|---|---|---|---|
| `MCP_DAILY_LIMIT_REACHED` | 429 | Llegaste al límite de llamadas de hoy | You've reached today's call limit | Con `limit` y `resetsAt` (00:00 de la zona horaria de la organización); es el "error de cuota" que cita G-68 | F11-30, F11-33 |

Sin `ai.mcp` se reutiliza `UPGRADE_REQUIRED` (402) y el antiabuso por minuto reutiliza `TOO_MANY_ATTEMPTS` (429).

## Fuera de alcance

- **IA dentro del editor** ("Crear con IA" desde la app, sugerencias de preguntas, agrupar respuestas abiertas con IA): **sí tiene costo de tokens** para Tribu. Va en una fase futura con un puerto `LanguageModel` (adapter de Claude API), cuota `ai.generations` en la grilla y medición de costo por llamada.
- Imágenes generadas, Encuestas/Pulsos y edición de presentaciones compartidas con COMMENT o VIEW.

## Observabilidad

- **Métricas**: `tribu.mcp.calls` (por herramienta y resultado), `tribu.mcp.latency`, `tribu.mcp.connections.active` y `tribu.mcp.presentations_created`. Esta última permite medir cuánto contenido nace desde la IA.
- **Logs**: `mcp.tool` (herramienta, ok/código y duración, **sin contenido**) y `mcp.connection` (alta y revocación).

## Verificación

- [ ] Conectar Claude (web o desktop) a un entorno de staging y correr el guion F11-22.
- [ ] Probar el inspector MCP del SDK contra `/mcp`: listar herramientas y llamar cada una.
- [ ] Revocar la conexión desde Tribu con el chat abierto y confirmar el 401.
