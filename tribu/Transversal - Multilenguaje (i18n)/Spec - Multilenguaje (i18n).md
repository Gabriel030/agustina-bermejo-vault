---
proyecto: tribu
tipo: spec transversal
estado: diseño
rama base: develop
---

# Spec — Multilenguaje (i18n)

Plan: [[Plan de implementación - Tribu MVP]] · Arquitectura: [[Arquitectura - Monolito modular hexagonal]] · Índice: [[Indice]] · Investigación: [[Investigación - Multilenguaje (i18n)]]

Esta spec convierte la investigación en reglas y criterios verificables. Donde la investigación y las decisiones del índice no coinciden, **ganan las decisiones** P-33 y P-41 a P-48. Las diferencias más importantes con la investigación son estas:
- el perfil arranca en "Automático";
- el idioma base es `es-419` con tú, no rioplatense;
- el participante arranca con el idioma del presentador;
- `pt-BR` se activa recién con las Fases 10.1 y 8.

## Qué resuelve

Todo el texto que escribe el equipo de Tribu (UI, emails, errores de la API, nombres de planes, prompts del servidor MCP, encabezados de exportaciones) sale en el idioma de quien lo lee. El idioma y el huso horario se eligen en "Mi cuenta". Además:
- quien no tiene cuenta ve la app en el idioma de su navegador o en el que eligió en el selector;
- la audiencia de una presentación ve los controles en el idioma del presentador, salvo que elija otro.

El mecanismo es uno solo para web y API:
- catálogos ICU en `packages/i18n`, con `es-419` como idioma fuente;
- claves tipadas por el compilador;
- un dominio que nunca arma textos: emite códigos y parámetros, y el borde (web, filtro de excepciones, renderer de emails, servidor MCP, exportadores) los traduce.

**Qué no resuelve**: no traduce contenido del usuario (slides, respuestas, nombres) ni soporta idiomas de derecha a izquierda. Tampoco trae una herramienta de traducción externa: Tolgee entra cuando haya traductores que no usen git (P-45).

## A qué fases aplica y desde cuándo

Es transversal: **nace en la Fase 1** y cada fase posterior la cumple sin repetirla. Los criterios de esta spec se agrupan según la fase que los habilita, y quedan "en implementación" para la trazabilidad recién cuando esa fase arranca.

| Desde | Qué entra |
|---|---|
| Fase 1 | `packages/i18n` con `es-419` y `en` activos; carpeta `pt-BR` creada y desactivada; resolución de idioma; "Mi cuenta" con idioma y huso; errores de la API por `code`; emails de auth (verificación y recuperación); CI de catálogos; lint; pseudo-idioma |
| Fase 3 | `participantLocale` de la presentación y selector de idioma del participante (reemplaza F3-64) |
| Fase 5 | Listas de moderación por idioma según `participantLocale` |
| Fase 7 | Exportaciones PDF/XLSX en el idioma y el huso de quien exporta |
| Fase 8.1 | `LocalizedText` en la base para planes, features y promociones de la grilla |
| Fase 8 | `formatMoney` en checkout y facturación; **activación de `pt-BR`** (P-42) |
| Fase 9 | Emails de invitación y menciones en el idioma del destinatario |
| Fase 10 | Plantillas oficiales por idioma; `hreflang` y sitemap |
| Fase 10.1 | Sitio público con `/en` y, al activarse, `/pt-br`; banner de idioma; **activación de `pt-BR`** (P-42) |
| Fase 11 | Prompts y errores MCP en el idioma de la cuenta |

`pt-BR` se activa cuando **la primera** de las Fases 8 o 10.1 llega a producción.

## Flujos

**I18N.1 — Cambiar idioma y huso en "Mi cuenta".**
1. En "Mi cuenta" hay una sección "Idioma y región" con dos campos:
   - **Idioma**: "Automático (idioma del navegador)", "Español", "English" y, cuando se activa, "Português (beta)". Cada idioma se muestra en su propio idioma, no traducido.
   - **Huso horario**: buscador con los husos IANA mostrados como "(GMT-03:00) Buenos Aires".
2. Al registrarse, el perfil queda en "Automático" (P-33) y el huso se precarga con el del navegador (P-47).
3. Al guardar aparece "Guardamos tus preferencias". La UI cambia de idioma sin recargar a mano y las fechas se recalculan con el huso nuevo.
4. Si el huso del navegador difiere del guardado, la app muestra una sola vez por dispositivo y por huso el aviso "Tu dispositivo está en otro huso horario (Ciudad de México). ¿Quieres actualizar tu perfil?", con las acciones "Actualizar" y "Ahora no".

**I18N.2 — Visitante sin login.**
- `/login`, `/registro`, `/join` y las páginas de error siguen esta cadena: cookie del selector > idioma del navegador > `es-419`.
- El selector está en el pie de esas pantallas y del sitio público. Elegir un idioma guarda la cookie `NEXT_LOCALE`.
- En las páginas indexables (sitio público) manda la URL (ver I18N.5).

**I18N.3 — Participante.**
1. La presentación nueva nace con `participantLocale` igual al idioma efectivo del presentador en ese momento (P-43).
2. En el panel de la presentación, el presentador puede elegir "Automático (idioma de cada participante)", Español, English o Português (beta).
3. En `/join` (antes de saber qué presentación es) rige la cadena del visitante.
4. Ya en `/v/{voteKey}`, la UI sale en este orden:
   - la elección explícita del participante (cookie);
   - si no hay elección, `participantLocale`;
   - si es "Automático", el navegador;
   - si nada coincide, `es-419`.
5. El menú del participante (el mismo de tema y tamaño de letra) tiene "Idioma", con la opción "Idioma de la presentación (English)" y los idiomas activos. Elegir uno cambia la UI al instante y vale para ese dispositivo. Volver a "Idioma de la presentación" borra la elección.
6. El contenido de las slides nunca cambia: una pregunta escrita en castellano se ve en castellano con los controles en inglés.

**I18N.4 — Emails y jobs.**
- El idioma y el huso de un email se resuelven **al enviar**, no al encolar, a partir del destinatario:
  - si tiene cuenta con idioma elegido a mano, ese idioma;
  - si su cuenta está en "Automático", el **último idioma detectado** guardado en la cuenta (`detectedLocale`);
  - si no tiene cuenta, el idioma efectivo de quien dispara la acción (ya acordado en F9), que viaja en el payload.
- Los jobs de pg-boss llevan `recipientAccountId`, y solo llevan `fallbackLocale` y `fallbackTimeZone` cuando el destinatario no tiene cuenta.

**I18N.5 — Sitio público y SEO.**
- Español en `/` sin prefijo, inglés en `/en/...` y, al activarse, portugués en `/pt-br/...`, con rutas localizadas (`/funciones/quiz`, `/en/features/quiz`, `/pt-br/recursos/quiz`).
- `/` **nunca redirige** por idioma (P-44). Con un navegador en inglés muestra el banner "View in English", que lleva a `/en` y se puede cerrar.
- Cada página publica:
  - `canonical` a sí misma;
  - `hreflang` cruzado entre todas sus versiones activas;
  - `x-default` apuntando a la versión en español;
  - `<html lang>` correcto.
- El sitemap lista las alternativas de cada URL.

## Reglas

Las reglas R-I18N.9, R-I18N.10, R-I18N.13, R-I18N.17 y R-I18N.19 las propuse yo para poder escribir criterios verificables; Gabriel tiene que validarlas (ver "Decisiones propias a validar" al final).

- **R-I18N.1 — Idiomas y códigos.** El tipo `Locale` es `'es-419' | 'en' | 'pt-BR'` (BCP 47).
  - `es-419` es el idioma fuente: español latinoamericano neutro con **tú**, sin voseo (P-41). Los textos de las specs escritos con voseo se pasan a tú al cargarlos ("Ingresá el código" → "Ingresa el código").
  - `en` es inglés sin región.
  - El conjunto de idiomas **activos** sale de la variable `TRIBU_ENABLED_LOCALES` (en build y en runtime). En la Fase 1 vale `es-419,en`.
- **R-I18N.2 — Precedencia con sesión de presentador**: perfil con idioma elegido a mano > (si el perfil está en "Automático") idioma del navegador negociado > `es-419`. Con sesión, la cookie `NEXT_LOCALE` **no** participa: en "Automático" manda el navegador (P-33).
- **R-I18N.3 — Precedencia sin sesión** (login, registro, `/join`, errores): cookie `NEXT_LOCALE` > navegador negociado > `es-419`.
- **R-I18N.4 — Precedencia del participante** en `/v/{voteKey}` y en la API del participante: cookie `NEXT_LOCALE` > `participantLocale` si no es `auto` > navegador negociado > `es-419`.
- **R-I18N.5 — Sitio público**: el idioma lo da la URL y nada más. `localeDetection` está apagado para esas rutas.
- **R-I18N.6 — La cookie solo guarda elecciones explícitas.** `NEXT_LOCALE` la escriben:
  - el selector del pie;
  - el selector del participante;
  - guardar en "Mi cuenta" un idioma elegido a mano.
  
  Guardar "Automático" en el perfil y elegir "Idioma de la presentación" en el participante la **borran**. Nunca se escribe por detección automática. Atributos: `Path=/`, `SameSite=Lax`, `Secure`, 1 año.
- **R-I18N.7 — Idioma detectado.** La cuenta guarda `detectedLocale` (un `Locale`) y `detectedLocaleTag` (la etiqueta completa del navegador, por ejemplo `es-AR`).
  - Se actualizan en cada request autenticado cuyo `Accept-Language` negocie distinto de lo guardado, así que solo se escribe cuando cambia.
  - Se usan para emails y jobs cuando el perfil está en "Automático" y para los formatos (R-I18N.10).
- **R-I18N.8 — Negociación.** Se compara por idioma base, en el orden de q del header:
  - `es`, `es-AR`, `es-MX`, `es-ES` y cualquier `es-*` → `es-419`;
  - `en-*` → `en`;
  - `pt`, `pt-PT` y `pt-BR` → `pt-BR` si está activo; si no, siguen al próximo idioma del header;
  - sin coincidencia → `es-419`.
- **R-I18N.9 — Huso horario.** El perfil guarda `timeZone` (IANA, canónico), precargado del navegador al registrarse, o `UTC` si el navegador no lo informa.
  - Con sesión, server y cliente formatean fechas con ese huso, para que el render sea idéntico y no haya diferencias de hidratación.
  - Sin sesión, el cliente formatea con el huso del navegador. Las fechas en el HTML del servidor sin sesión se evitan; los tiempos de cuenta regresiva son duraciones y no dependen del huso.
- **R-I18N.10 — Formatos regionales.** Números, fechas, porcentajes y dinero se formatean con el `FormatLocale`:
  - es la etiqueta regional detectada (`detectedLocaleTag`, o el primer valor del `Accept-Language` sin sesión) **si su idioma base coincide con el `Locale` de la UI**;
  - si no coincide, es el `Locale` de la UI.
  
  Así, un argentino con la UI en español ve `$ 1.234.567,50` y un mexicano ve `ARS 1,234,567.50`. Los mensajes del catálogo son siempre los de `es-419`.
- **R-I18N.11 — La moneda la decide el `Money`, nunca el idioma.** Una cuenta en inglés que paga en ARS ve `ARS 1,234,567.50`. `formatMoney` formatea el decimal exacto (string), nunca un `number`.
- **R-I18N.12 — Fallback.** La cadena es `en → es-419` y `pt-BR → es-419`.
  - En runtime, los catálogos se cargan ya mezclados con su fallback. Una clave faltante muestra el texto de `es-419`, **nunca la clave cruda**, y genera el WARN `i18n.missing_key`.
  - En desarrollo y en tests, una clave faltante lanza un error, para que el test falle.
- **R-I18N.13 — Idioma guardado y desactivado.** Si un perfil o una presentación tienen guardado un idioma que hoy no está activo, se resuelven como "Automático", sin error y sin borrar el valor guardado.
- **R-I18N.14 — El dominio no arma textos.** Los use cases emiten `ErrorCode`, claves de plantilla de email y parámetros.
  - Los eventos de tiempo real llevan códigos y datos, nunca texto del sistema.
  - Los logs y las métricas llevan `code`, nunca `message`.
- **R-I18N.15 — Errores de la API.** La respuesta es `{ code, message, ...detalles }`, con `message` en el idioma resuelto por R-I18N.2 a R-I18N.4 y el header `Content-Language`.
  - **El front ignora `message`** y muestra `errors.{code}` con los detalles como argumentos ICU.
  - `message` existe para MCP, integraciones y debugging.
  - Los issues de `VALIDATION_ERROR` traen `code` de zod y `params`, y el front los traduce con `validation.*`.
- **R-I18N.16 — Sin género inferido.** No se pide ni se deduce el género de las personas. Se redacta neutro ("Te damos la bienvenida", no "Bienvenido/a"). `select` solo se usa para valores que el sistema conoce (estado, rol, tipo de slide).
- **R-I18N.17 — `pt-BR` beta.** Mientras `messages/_review.json` tenga entradas pendientes de `pt-BR`, el idioma se muestra "Português (beta)" y la UI en portugués lleva el aviso "Tradução automática em revisão" en el pie (P-46).
  - `en` nunca sale con entradas pendientes: el build de release falla.
  - Las páginas públicas en `pt-BR` beta se indexan igual.
- **R-I18N.18 — Contenido de la base localizado.** Los nombres y descripciones de planes, features y promociones son `LocalizedText` (`{ 'es-419', en, 'pt-BR'? }`) (P-48).
  - Publicar una versión de grilla exige `es-419` y `en`.
  - Si falta `pt-BR`, se muestra `es-419` y el panel de administración avisa "Falta la traducción al portugués".
- **R-I18N.19 — Nombres aleatorios del participante.** `AvatarCatalog` propone el nombre ("Carpincho Veloz" / "Swift Capybara") en el idioma resuelto del participante. Una vez confirmado es contenido del usuario y no se vuelve a traducir.

## Qué se traduce y qué no

| Se traduce (contenido del sistema) | Dónde vive | No se traduce (contenido del usuario) |
|---|---|---|
| UI de la web, PWA del participante y vista de presentación | Catálogos | Títulos, preguntas, opciones y textos de slides |
| Errores de la API (`errors.{CODE}`) y de validación (`validation.*`) | Catálogos | Respuestas, nube de palabras, Q&A, comentarios |
| Emails transaccionales: asunto, preheader, cuerpo y pie legal | Catálogos (`email.*`) | Nombres de personas, organizaciones, carpetas y presentaciones |
| Placeholders del editor ("Escribe tu pregunta") | Catálogos: se muestran, no se guardan | Un placeholder aceptado y guardado (ya es del usuario) |
| Encabezados, hojas y nombre de archivo de exportaciones PDF/XLSX | Catálogos, en el idioma de quien exporta | Los datos exportados |
| Nombres y descripciones de planes, features y promociones | `LocalizedText` en la base (R-I18N.18) | Código de promoción y nombre interno |
| Categorías de plantillas | Catálogos (enum) | Plantillas del equipo |
| Plantillas oficiales | Una variante por idioma (`locale` + `translationGroupId`), escrita, no traducida al vuelo | — |
| Páginas de marketing y FAQ | Contenido por idioma (MDX/JSON por locale) | — |
| Prompts y errores del servidor MCP | Catálogos | — |
| Nombres aleatorios propuestos al participante | Catálogos (`participant.randomNames`) | El nombre una vez confirmado |
| Listas de malas palabras del `ContentModerator` | Una lista por idioma | — |
| Logs, métricas, nombres de eventos y claves | **Nunca**: códigos en inglés | — |

## Criterios de aceptación

**Niveles de test**:

| Sigla | Nivel | Herramienta |
|---|---|---|
| U | Unitario | Vitest, sin framework (incluye scripts de CI y tests de tipos) |
| C | Contrato de puerto | Suite reutilizable que corre contra cada adapter |
| I | Integración | NestJS + Testcontainers |
| E | E2E | Playwright, presentador y participante en contextos separados |
| NF | No funcional | Pseudo-idioma, desbordes, SEO |

**Nombres de test**: `archivo › caso`.

**Formatos de los ejemplos**: los textos de formato de esta sección son la salida real de `Intl` en Node 25.1.0, verificada el 27-nov-2026. Los tests no los copian a mano: comparan contra la misma llamada a `Intl` en la imagen de CI fijada. Así, un cambio de CLDR rompe un snapshot visible en vez de un string escondido.

#### I18N.A — Catálogos, tipos y CI (desde la Fase 1)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| I18N-01 | Los catálogos de los idiomas activos | Se corre `pnpm i18n:check` | Falla si a algún idioma le falta una clave presente en `es-419` o le sobra una que no existe allí, y lista cada clave con su archivo e idioma. La carpeta `pt-BR` se valida solo cuando `pt-BR` está activo | U | `i18n-catalogs.spec › completitud` |
| I18N-02 | Un mensaje con `{count, plural, …}` en `es-419` y `{total, plural, …}` en `en`, o uno con ICU mal formado (llave sin cerrar) | Se corre `i18n:check` | Falla con la clave, el idioma y la diferencia de argumentos (nombre y tipo: `plural`, `select`, `date`, `number`), o la posición del error de sintaxis. También falla si difieren las etiquetas de texto enriquecido (`<link>`, `<b>`) o si `es-419` tiene una rama exacta (`=0`) que la traducción no tiene | U | `i18n-catalogs.spec › sintaxis y paridad` |
| I18N-03 | Las categorías de plural | Se corre `i18n:check` | Todo `plural` y `select` tiene `other`. Los cardinales exigen `one` y `other` en `es-419`, `en` y `pt-BR`; `many` es opcional y cae en `other`. `selectordinal` en `en` exige `one`, `two`, `few` y `other` ("1st", "2nd", "3rd", "4th"); en `es-419` y `pt-BR` alcanza con `other` ("1.º") | U | `i18n-catalogs.spec › plurales` |
| I18N-04 | Una clave que ningún código usa (fuera de los namespaces dinámicos `errors`, `validation`, `email`, `participant.randomNames`), o código que usa una clave que no existe | Se corre `i18n:check` | Falla listando la clave sin uso o la clave no definida | U | `i18n-catalogs.spec › sin uso` |
| I18N-05 | Un componente con `t('editor.slidePanel.addSlid')`, o `t('results.votes')` sin `count` | Se corre `tsc --noEmit` | No compila en ninguno de los dos casos | U | `i18n-types.test-d › clave y argumentos` |
| I18N-06 | El enum `ErrorCode` | Se corre el test de errores | Cada código tiene `errors.{CODE}` en todos los idiomas activos, con los mismos argumentos que los detalles declarados en el registro | U | `error-messages.spec › completitud` |
| I18N-07 | Un `<button>Guardar</button>` o un `aria-label="Cerrar"` en `apps/web`, `packages/ui` o en una plantilla de email de `apps/api` | Se corre el lint | Falla con `i18next/no-literal-string`. Las clases CSS, las rutas y los atributos `data-*` no se marcan | U | `lint › i18n` |
| I18N-08 | Un mensaje de `es-419` con voseo ("Ingresá el código", "¿Qué querés crear?", "No tenés permiso") | Se corre `i18n:check` | Falla con la clave y la palabra detectada, contra la lista de formas voseantes de `packages/i18n/voseo-denylist.json`. "Ingresa el código", "¿Qué quieres crear?" y "No tienes permiso" pasan (P-41) | U | `i18n-catalogs.spec › sin voseo` |

#### I18N.B — Resolución del idioma (desde la Fase 1)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| I18N-09 | `resolveLocale` con `TRIBU_ENABLED_LOCALES=es-419,en` | Negocia `es-AR`, `es-ES`, `en-GB`, `pt-BR,en;q=0.8`, `pt-PT` y `fr` | Devuelve `es-419`, `es-419`, `en`, `en`, `es-419` y `es-419`. Con `pt-BR` activo, `pt-BR,en;q=0.8` y `pt-PT` devuelven `pt-BR` (R-I18N.8) | U | `resolve-locale.spec › negociación` |
| I18N-10 | Una cuenta con idioma `en` elegido a mano, cookie `NEXT_LOCALE=es-419` y `Accept-Language: es-AR` | Abre `/app` | La UI está en inglés, `<html lang="en">` y la API responde `Content-Language: en` (R-I18N.2) | E | `i18n.e2e › perfil manual gana` |
| I18N-11 | Una cuenta en "Automático", cookie `NEXT_LOCALE=es-419` y `Accept-Language: en-US` | Abre `/app` | La UI está en inglés: con sesión, la cookie no participa (R-I18N.2) | E | `i18n.e2e › automático sigue al navegador` |
| I18N-12 | Un visitante sin sesión | Abre `/login` y `/join` con (a) cookie `en` y navegador `es-AR`, (b) sin cookie y navegador `en`, (c) sin cookie y navegador `fr` | (a) inglés, (b) inglés, (c) español; `<html lang>` acompaña en cada caso (R-I18N.3, cubre F1-56) | E | `i18n.e2e › visitante` |
| I18N-13 | Un presentador con el perfil en "Automático" y el navegador en español | En "Mi cuenta" elige English y guarda; después vuelve a "Automático (idioma del navegador)" | Al guardar English, la UI pasa a inglés sin recargar a mano, `<html lang="en">`, se escribe la cookie `NEXT_LOCALE=en` y desde otro navegador sin cookie sigue en inglés. Al volver a "Automático", la cookie se borra y la UI vuelve a español (R-I18N.6) | E | `account-language.e2e › cambio y vuelta a automático` |
| I18N-14 | Un presentador autenticado | `PATCH /api/me` con `{ locale: 'en', timeZone: 'America/Mexico_City' }` | 200; persiste los dos campos; la respuesta trae `locale: 'en'`, `effectiveLocale: 'en'` y `timeZone`, y setea `NEXT_LOCALE=en` | I | `account.int › idioma y huso` |
| I18N-15 | Un presentador autenticado con Fase 1 (`pt-BR` inactivo) | `PATCH /api/me` con `{ locale: 'fr' }`, `{ locale: 'pt-BR' }` o `{ timeZone: 'Mars/Base' }` | 400 `VALIDATION_ERROR` con `issues[0].path` igual a `['locale']` o `['timeZone']`; lo guardado no cambia | I | `account.int › valores inválidos` |
| I18N-16 | Un visitante con `Accept-Language: es-MX` y huso del navegador `America/Mexico_City` | Se registra (email, Google o Microsoft) | La cuenta nace con `locale = 'auto'`, `detectedLocale = 'es-419'`, `detectedLocaleTag = 'es-MX'` y `timeZone = 'America/Mexico_City'`. Si el formulario no informa el huso, se guarda `UTC` (P-33, P-47) | I | `signup.int › idioma y huso iniciales` |
| I18N-17 | Una cuenta en "Automático" con `detectedLocale = 'es-419'` | Hace un request autenticado con `Accept-Language: en-GB`, y después otro igual | El primero actualiza `detectedLocale = 'en'` y `detectedLocaleTag = 'en-GB'`; el segundo no escribe en la base (R-I18N.7) | I | `account.int › idioma detectado` |
| I18N-18 | Una cuenta con `locale = 'pt-BR'` guardado y `pt-BR` desactivado | Abre la app y recibe un email | Se resuelve como "Automático" (navegador en la app, `detectedLocale` en el email) sin error, y `locale` sigue guardado como `pt-BR` (R-I18N.13) | I | `account.int › idioma desactivado` |

#### I18N.C — Errores de la API (desde la Fase 1)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| I18N-19 | Un pedido anónimo con `Accept-Language: en`, y una cuenta con idioma `en` a mano que manda `Accept-Language: es-AR` | El anónimo busca un código inexistente; la cuenta renombra una presentación con nombre vacío | (a) 404 `{ code: 'JOIN_CODE_NOT_FOUND', message: "We couldn't find that presentation" }` con `Content-Language: en`. (b) 400 `VALIDATION_ERROR` con `message` en inglés. El log del error lleva `code` y **no** `message` | I | `errors.int › idioma del mensaje` |
| I18N-20 | La UI en español y una respuesta `{ code: 'TOO_MANY_ATTEMPTS', message: 'Wait a moment…', retryAfterSeconds: 30 }` | Se muestra el error | El texto visible es "Espera 30 segundos antes de volver a intentarlo", tomado de `errors.TOO_MANY_ATTEMPTS` con el detalle como argumento ICU; `message` no aparece en el DOM. Con `retryAfterSeconds: 1`: "Espera 1 segundo antes de volver a intentarlo" | E | `errors.e2e › front traduce por código` |
| I18N-21 | El formulario de renombrar con la UI en inglés | El servidor devuelve un issue `too_big` con `params: { minimum: 1, maximum: 150 }` en `['name']` | Bajo el campo se lee "Name must be between 1 and 150 characters" (en español: "El nombre debe tener entre 1 y 150 caracteres"), tomado de `validation.*` y no del `message` del issue (R-I18N.15) | U, E | `validation-messages.spec`, `rename.e2e › error traducido` |

#### I18N.D — Formatos, plurales y huso horario (desde la Fase 1)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| I18N-22 | `results.votes` = `{count, plural, =0 {Todavía no hay votos} one {# voto} other {# votos}}` y sus traducciones | Se renderiza con `count` 0, 1, 2 y 1000000 | `es-419` con formato `es-419`: "Todavía no hay votos", "1 voto", "2 votos", "1,000,000 votos" (1000000 cae en `many`, que no está, y usa `other`). Con formato `es-AR`: "1.000.000 votos". `en`: "No votes yet", "1 vote", "2 votes", "1,000,000 votes". `pt-BR`: "Ainda não há votos", "1 voto", "2 votos", "1.000.000 votos". Sin la rama `=0`, `pt-BR` diría "0 voto", porque en portugués 0 cae en `one`: por eso I18N-02 exige copiar `=0` | U | `messages.spec › plurales` |
| I18N-23 | Un `Money` de `123456750` centavos en `ARS` | `formatMoney` con `FormatLocale` `es-AR`, `es-419`, `en` y `pt-BR` | "$ 1.234.567,50", "ARS 1,234,567.50", "ARS 1,234,567.50" y "ARS 1.234.567,50". El mismo valor en `USD` con `es-AR` da "US$ 1.234.567,50": la moneda la pone el `Money`, no el idioma (R-I18N.11) | U | `format-money.spec › por locale` |
| I18N-24 | Un `Money` de `12345678901234567890` centavos en `ARS` y otro de `-123456789012345678` centavos | `formatMoney` en `es-AR` y en `en` | "$ 123.456.789.012.345.678,90" y "-ARS 1,234,567,890,123,456.78": dígitos exactos, sin pasar por `number`. Una moneda sin decimales (`JPY`, 1234) da "JPY 1,234" en `es-419` | U | `format-money.spec › precisión` |
| I18N-25 | Un `Percentage` de 12,5 % y el número 1234567,891 | Se formatean con `FormatLocale` `es-419`, `es-AR`, `en` y `pt-BR` | "12.5%", "12,5%", "12.5%" y "12,5%"; "1,234,567.891", "1.234.567,891", "1,234,567.891" y "1.234.567,891" | U | `formats.spec › números` |
| I18N-26 | El instante `2026-11-27T02:00:00Z` y una cuenta con `timeZone = America/Argentina/Buenos_Aires` | Se formatea con el formato con nombre `dateTimeMedium` | `es-419`: "26 nov 2026, 11:00 p.m."; `en`: "Nov 26, 2026, 11:00 PM"; `pt-BR`: "26 de nov. de 2026, 23:00". Nunca el 27 (que sería la hora UTC del servidor) | U | `formats.spec › huso horario` |
| I18N-27 | Una cuenta con `timeZone = America/Argentina/Buenos_Aires` en un navegador con huso `Europe/Madrid` | Abre la lista de presentaciones con fechas | Server y cliente muestran la misma hora (la del perfil), sin advertencias de hidratación en la consola. Aparece una sola vez el aviso "Tu dispositivo está en otro huso horario (Madrid). ¿Quieres actualizar tu perfil?", que no vuelve después de "Ahora no" | E | `timezone.e2e › huso del perfil` |
| I18N-28 | Una cuenta en "Automático" con `detectedLocaleTag = 'es-AR'` y la UI en español | Abre una pantalla con un precio en ARS y una fecha | Los textos salen del catálogo `es-419` y el precio y los números usan el formato `es-AR` ("$ 1.234.567,50"). Con `detectedLocaleTag = 'en-US'` y la UI en español (elegida a mano), el formato es `es-419` (R-I18N.10) | U, E | `format-locale.spec`, `formats.e2e › región` |

#### I18N.E — Participante (desde la Fase 3)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| I18N-29 | Un presentador con idioma efectivo `en` | Crea una presentación | `participantLocale = 'en'`. Si después cambia su perfil a español, la presentación sigue en `en` (P-43) | I | `presentation.int › idioma del participante inicial` |
| I18N-30 | Una presentación con `participantLocale = 'en'` y un participante con navegador `es-AR` y sin cookie | Entra por código | Toda la UI del participante está en inglés, incluido el error de sesión terminada ("This presentation has ended") (reemplaza F3-64) | E | `participant-language.e2e › fijado` |
| I18N-31 | Una presentación con `participantLocale = 'auto'` | Entran participantes con navegador `es-MX` y `en-US` | Cada uno ve la UI en su idioma | E | `participant-language.e2e › automático` |
| I18N-32 | Una presentación con `participantLocale = 'en'` | El participante elige "Español" en su menú, recarga y después entra a otra presentación en `en` desde el mismo dispositivo | La UI pasa a español al instante y se mantiene en las dos presentaciones; otro participante no cambia. Al elegir "Idioma de la presentación (English)" vuelve a inglés y la cookie se borra (R-I18N.4, R-I18N.6) | E | `participant-language.e2e › elección del participante` |
| I18N-33 | Una slide con la pregunta "¿Cuál es tu color favorito?" y un participante con la UI en inglés | Ve la slide | La pregunta y las opciones siguen en castellano; solo los controles ("Submit", "Your answer was sent") están en inglés | E | `participant-language.e2e › contenido del usuario` |
| I18N-34 | Un participante con idioma resuelto `en` | Abre `/v/{voteKey}` sin token | El nombre propuesto sale de `participant.randomNames` en inglés (por ejemplo "Swift Capybara"); después de confirmarlo, cambiar de idioma no lo modifica (R-I18N.19) | U, E | `avatar-catalog.spec › idioma`, `join.e2e › nombre en inglés` |
| I18N-35 | Una presentación con `participantLocale = 'auto'` y el filtro de lenguaje activo (Fase 5) | Un participante envía una palabra de la lista de `en` | Se marca: con `auto` se usan las listas de todos los idiomas activos; con un idioma fijo, solo la de ese idioma | U | `word-list-moderator.spec › idioma` |

#### I18N.F — Emails, jobs, exportaciones y MCP

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| I18N-36 | Un destinatario con (a) idioma `en` a mano, (b) "Automático" con `detectedLocale = 'en'`, (c) "Automático" sin `detectedLocale`; los tres con `timeZone = America/Argentina/Buenos_Aires` | Se le envía el email de recuperación de contraseña con vencimiento `2026-11-27T02:00:00Z` (Fase 1) | (a) y (b) asunto y cuerpo en inglés; (c) en español. La hora se muestra en su huso ("11:00 PM GMT-3" o "11:00 p.m. GMT-3"), con la zona visible | I | `email-renderer.int › idioma y huso del destinatario` |
| I18N-37 | Un email encolado para una cuenta en español | La cuenta cambia a inglés antes de que corra el job | El email sale en inglés: el idioma se resuelve al ejecutar, con `recipientAccountId` (I18N.4) | I | `mail-jobs.int › idioma al enviar` |
| I18N-38 | Un presentador con idioma efectivo `en` y huso `Europe/Madrid` que invita a un email sin cuenta (Fase 9) | Se envía la invitación | Sale en inglés con las fechas en huso de Madrid (`fallbackLocale` y `fallbackTimeZone` del payload). Si el invitado tiene cuenta en español, sale en español (cubre F9-11) | I | `invitation-email.int › idioma del destinatario` |
| I18N-39 | Una cuenta en inglés con huso `America/Mexico_City` (Fase 7) | Exporta resultados a XLSX y PDF | Encabezados, nombres de hoja y nombre de archivo en inglés ("Results - {título}.xlsx"); fechas en su huso; el título de la presentación y las respuestas sin traducir | I | `export.int › idioma de quien exporta` |
| I18N-40 | Una cuenta en "Automático" con `detectedLocale = 'en'` conectada por MCP (Fase 11) | Pide `prompts/list` o provoca un `UPGRADE_REQUIRED` | Prompts y mensaje de error en inglés, con `isError: true` (cubre F11-21) | I | `mcp-i18n.int › idioma de la cuenta` |

#### I18N.G — Contenido localizado en la base (desde las Fases 8.1 y 10)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| I18N-41 | Una versión de grilla con features y planes cuyo `name` es `{ 'es-419': 'Respuestas ilimitadas', en: 'Unlimited responses' }`, y una promoción con `displayName` y `marketingBadge` localizados | Se pide `/planes` en español, `/en/pricing` y, con `pt-BR` activo, `/pt-br/precos` | Salen "Respuestas ilimitadas", "Unlimited responses" y, sin `pt-BR` cargado, "Respuestas ilimitadas". Publicar una versión o una promoción sin `en` da 400 `VALIDATION_ERROR` con `path` al campo; si solo falta `pt-BR`, publica y el panel avisa "Falta la traducción al portugués" (R-I18N.18) | I | `pricing.int › textos localizados` |
| I18N-42 | Plantillas oficiales con variantes `es-419` y `en` del mismo `translationGroupId`, y una plantilla que solo existe en `es-419` | Una cuenta en inglés abre la galería (Fase 10) | Ve la variante `en` de cada grupo y, al final, la plantilla que solo existe en español con la etiqueta "Spanish"; nunca dos variantes del mismo grupo | I, E | `templates.int › idioma` |

#### I18N.H — Sitio público y SEO (desde las Fases 10 y 10.1)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| I18N-43 | `/funciones/quiz` y `/en/features/quiz` (y `/pt-br/recursos/quiz` con `pt-BR` activo) | Se piden sin JavaScript | Cada una trae `<html lang>` (`es-419`, `en`, `pt-BR`), `canonical` a sí misma y `<link rel="alternate" hreflang>` con `es`, `en`, `pt-BR` (solo idiomas activos) y `x-default` a la versión en español | E | `seo.e2e › hreflang` |
| I18N-44 | Un navegador con `Accept-Language: en` | Abre `/` | 200 en español, sin redirección, con el banner "View in English" que lleva a `/en`. Al cerrarlo no vuelve en ese dispositivo; con la cookie `NEXT_LOCALE=es-419` no aparece (P-44) | E | `seo.e2e › sin redirección` |
| I18N-45 | `sitemap.xml` | Se pide | Cada URL pública aparece con sus `xhtml:link` alternativas por idioma activo y sus rutas localizadas; `/pt-br` no aparece mientras `pt-BR` está inactivo y `/pt-br/*` responde 404 (cubre F10-03 y F101-26) | E | `seo.e2e › sitemap` |

#### I18N.I — `pt-BR` beta, runtime y pseudo-idioma

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| I18N-46 | `pt-BR` activo con entradas pendientes en `_review.json`, y otra corrida con entradas pendientes de `en` | Se arma el build de release | Con pendientes de `pt-BR`: el build pasa, el selector muestra "Português (beta)" y el pie de la UI en portugués dice "Tradução automática em revisão". Con pendientes de `en`: el build falla listando las claves (P-46, R-I18N.17) | U, E | `release-check.spec › revisión`, `i18n.e2e › beta` |
| I18N-47 | Un catálogo desplegado al que le falta `editor.slidePanel.title` en `en` | Se renderiza el panel en inglés en producción, y en un test | En producción se muestra "Slides" de `es-419` (no la clave cruda), se loguea WARN `i18n.missing_key` con clave e idioma y sube `tribu.i18n.missing_keys`. En el test, el render lanza error (R-I18N.12) | I, U | `catalog.int › fallback`, `catalog.spec › falla en test` |
| I18N-48 | El pseudo-idioma `en-XA` (texto +35 % entre corchetes) en staging | Playwright recorre login, "Mi cuenta", lista, editor, lobby, presentación y participante a 375 px y a 1280 px | No hay texto visible del sistema sin marcadores de pseudo-idioma (fuera del contenido del usuario), no hay scroll horizontal ni botones con texto cortado, y los eventos de tiempo real recibidos no traen campos de texto del sistema (R-I18N.14) | NF | `pseudo-locale.e2e › textos y desbordes` |

**Total: 48 criterios (I18N-01 a I18N-48).** Los IDs del borrador de la investigación quedan reemplazados: no hay correspondencia uno a uno.

## Patrón de diseño usado

- **Catálogo de mensajes + traducción en el borde.** Hay un solo catálogo ICU en `packages/i18n`. La web lo consume con **next-intl 4** y la API con **`use-intl/core`** (`createTranslator`, `createFormatter`), que es el mismo motor sin React. Así:
  - las reglas de plural y el fallback son idénticas en la pantalla y en el email;
  - los adapters de borde (filtro de excepciones, `EmailRenderer`, exportadores, servidor MCP) son los únicos que traducen.
- **Función pura de resolución** (`resolveLocale(candidates, enabled)`). Recibe la lista ordenada de candidatos que arma cada borde (perfil, cookie, presentación, `Accept-Language`) y devuelve `{ locale, formatLocale, source }`. Es una cadena de candidatos en una función, no una Chain of Responsibility con clases: no hay estado ni handlers intercambiables, y una tabla de casos la prueba entera. La usan el `getRequestConfig` de next-intl y el `LocaleResolutionMiddleware` de NestJS.
- **Value Objects**:
  - `Locale` (validado por `LocaleSchema`), que entra al dominio porque "el idioma de una cuenta" y "el idioma de la audiencia" son datos de negocio;
  - `LocalePreference` (`'auto' | Locale`);
  - `TimeZone` (IANA canónico);
  - `LocalizedText` (texto de la base por idioma, con `pick(locale)` que aplica el fallback).
- **Servicio de infraestructura `MessageCatalog`** (`apps/api/src/platform/i18n`), con `translator(locale, namespace)` y `formatter(formatLocale, timeZone)`, inyectado solo en adapters.

**Por qué no hay puerto `Translator`.** En esta arquitectura, un puerto aísla algo **externo y reemplazable** (tiempo real, email, pagos) o **no determinista** (reloj, IDs). Traducir no es ninguna de las dos cosas: es una función pura de `(catálogo versionado en el repo, locale, clave, argumentos)`, sin proveedor alternativo realista. Un puerto en la capa de aplicación además invitaría a que los use cases armen textos, que es justo lo que la regla R-I18N.14 prohíbe. Si mañana los catálogos se sirven en caliente desde Tolgee, cambia la implementación de `MessageCatalog` y de la carga en la web, y nada más.

## Estructura de `packages/i18n` y convención de claves

```
packages/contracts/src/locale.ts      locales, Locale, LocaleSchema, LocalePreferenceSchema, TimeZoneSchema, LocalizedTextSchema
packages/i18n/
  src/config.ts                       enabledLocales (de TRIBU_ENABLED_LOCALES), fallbackChain, defaultLocale = 'es-419'
  src/resolve-locale.ts               resolveLocale(candidates, enabled) → { locale, formatLocale, source }
  src/negotiate.ts                    parseo de Accept-Language y match por idioma base
  src/formats.ts                      formatos con nombre: dateShort, dateTimeMedium, dateLong, time, number, percent
  src/format-money.ts                 formatMoney(money, formatLocale)
  src/catalog.ts                      loadMessages(locale) ya mezclado con su fallback
  src/localized-text.ts               pickLocalized(text, locale)
  src/locale-status.generated.ts      estado por idioma (stable | beta), generado desde _review.json
  messages/es-419/{common,errors,validation,email,account,auth,join,participant,presenter,editor,results,plans,marketing,mcp,export}.json
  messages/en/...                     messages/pt-BR/...   (pt-BR desactivado hasta la Fase 8 o la 10.1)
  messages/_context.json              descripción de cada clave para traductores e IA (no se carga en runtime)
  messages/_review.json               traducciones generadas por IA pendientes de revisión, por idioma
  glossary.json                       términos fijos: "Tribu" no se traduce; presentación/presentation/apresentação; slide; código de unión/join code/código de acesso
  voseo-denylist.json                 formas voseantes prohibidas en es-419 (ingresá, querés, tenés, podés, sos, revisá, elegí, mirá, entrá, esperá, …)
scripts/
  i18n-check.ts                       completitud, sintaxis, paridad, plurales, voseo, sin uso (I18N-01 a 04 y 08)
  i18n-translate.ts                   propone en/pt-BR con IA a partir de es-419 + glosario + contexto, y escribe _review.json
  i18n-pseudo.ts                      genera en-XA desde es-419 recorriendo el AST ICU (solo dev y staging)
```

**Dependencias**: `contracts` ← `i18n` ← `web` / `api`. `Locale` vive en `contracts` porque los esquemas zod del perfil y de la presentación lo necesitan, y `i18n` importa de `contracts` `Money`, `ErrorCode` y `Locale`, así no hay ciclos.

**Agregar un idioma** es:
1. crear `messages/{locale}`;
2. sumarlo a `locales`;
3. agregarlo a `TRIBU_ENABLED_LOCALES`;
4. correr CI.

**Convención de claves**:
- La forma es `{área}.{pantalla o componente}.{elemento}`, en camelCase y en inglés: `editor.slidePanel.addSlide`, `join.codeForm.submit`, `account.language.automatic`.
- Los namespaces de primer nivel son fijos:
  - `common` es lo único que se reutiliza entre pantallas;
  - `errors` lleva una clave por `ErrorCode`, en MAYÚSCULAS igual que el enum: `errors.JOIN_CODE_NOT_FOUND`;
  - `validation` lleva una clave por código de issue de zod, más mensajes por campo: `validation.presentation.name.length`;
  - `email.{plantilla}.{subject|preheader|body|cta}`;
  - `participant`, `presenter`, `editor`, `results`, `account`, `auth`, `join`, `marketing.{página}`, `mcp` y `export`.
- La clave nombra el **significado**, no el texto (`deleteConfirm`, no `areYouSure`).
- Una oración completa es un solo mensaje ICU con argumentos: nunca se concatenan fragmentos.
- Las claves dinámicas existen solo en `errors.*`, `validation.*`, `email.*` y `participant.randomNames.*`, con su tipo derivado del enum o de la unión, para que el compilador igual las controle.
- Ejemplo de mensajes en `es-419`:

```json
{
  "results": {
    "votes": "{count, plural, =0 {Todavía no hay votos} one {# voto} other {# votos}}",
    "status": "{status, select, live {En vivo} ended {Terminada} other {Borrador}}",
    "place": "Quedaste en {position, selectordinal, other {#.º}} lugar"
  },
  "join": { "codeForm": { "label": "Ingresa el código que ves en la pantalla", "submit": "Entrar" } },
  "account": { "language": { "automatic": "Automático (idioma del navegador)", "saved": "Guardamos tus preferencias" } }
}
```

## Contratos (`packages/contracts`)

```ts
export const locales = ['es-419', 'en', 'pt-BR'] as const
export type Locale = (typeof locales)[number]
export const LocaleSchema = z.enum(locales)
export const LocalePreferenceSchema = z.union([z.literal('auto'), LocaleSchema])
export const TimeZoneSchema = z.string().max(64).refine(isCanonicalIanaTimeZone)
export const LocalizedTextSchema = z.object({ 'es-419': z.string().trim().min(1), en: z.string().trim().min(1), 'pt-BR': z.string().trim().min(1).optional() })

export const UpdateMeRequest = z.object({ name: z.string().trim().min(1).max(80).optional(), locale: LocalePreferenceSchema.optional(), timeZone: TimeZoneSchema.optional() })
export const MeResponse = z.object({ id: z.string().uuid(), name: z.string(), email: z.string().email(), locale: LocalePreferenceSchema, effectiveLocale: LocaleSchema, timeZone: TimeZoneSchema })
export const SignUpRequest = SignUpBase.extend({ timeZone: TimeZoneSchema.optional() })

export const ParticipantLocaleSchema = z.union([z.literal('auto'), LocaleSchema])
export const PresentationSettingsDto = PresentationSettingsBase.extend({ participantLocale: ParticipantLocaleSchema })

export const ApiErrorBody = z.object({ code: z.nativeEnum(ErrorCode), message: z.string() }).catchall(z.unknown())
export const ValidationIssueDto = z.object({ path: z.array(z.union([z.string(), z.number()])), code: z.string(), params: z.record(z.union([z.string(), z.number()])).optional(), message: z.string() })
```

- Que un `Locale` esté **activo** no lo valida el esquema estático: lo valida el borde con `enabledLocales`, y si no lo está devuelve `VALIDATION_ERROR` con `path` al campo (I18N-15).
- `isCanonicalIanaTimeZone` acepta lo que `Intl.supportedValuesOf('timeZone')` lista, más `UTC`, y rechaza alias no canónicos.
- No se agregan `ErrorCode` nuevos.

## Backend (`apps/api`)

**Schema (migración de la Fase 1, `0001_live_foundation`, más el fragmento de cada fase):**

```ts
user +=          locale varchar(8) not null default 'auto', detectedLocale varchar(8) null, detectedLocaleTag varchar(35) null, timeZone varchar(64) not null default 'UTC'
presentation +=  participantLocale varchar(8) not null          (Fase 3; las presentaciones previas se completan con el idioma efectivo del dueño)
plan +=          name jsonb not null, description jsonb null    (Fase 8.1, LocalizedText)
feature          name jsonb, description jsonb                  (Fase 8.1: pasan de { es, en } a LocalizedText)
promotion        displayName jsonb, marketingBadge jsonb null   (Fase 8.1: LocalizedText)
template +=      translationGroupId uuid not null; unique(translationGroupId, locale)   (Fase 10)
```

Los campos del usuario se declaran como `additionalFields` de Better Auth para que viajen en la sesión sin otra consulta.

**Componentes**:
- **`LocaleResolutionMiddleware`**:
  - arma los candidatos según la ruta: presentador (R-I18N.2), participante con `voteKey` o token (R-I18N.4) y anónimo (R-I18N.3);
  - llama a `resolveLocale` y deja `req.locale`, `req.formatLocale`, `req.timeZone` y `req.localeSource`;
  - con sesión en "Automático", actualiza `detectedLocale` y `detectedLocaleTag` solo si cambiaron (I18N-17);
  - todas las respuestas llevan `Content-Language`.
- **`DomainErrorFilter`** y **`ZodValidationPipe`**:
  - traducen con `MessageCatalog.translator(req.locale, 'errors' | 'validation')`;
  - devuelven `{ code, message, ...details }`;
  - el log lleva `code` y los detalles, nunca `message`.
- **`UpdateAccountPreferences`** (use case, módulo `identity`):
  - valida que el `Locale` esté activo y que el huso sea canónico, y persiste;
  - el controller setea o borra `NEXT_LOCALE` según R-I18N.6.
- **`EmailRenderer`** (compartido por `SmtpMailer` y `ResendMailer`):
  - recibe `{ template, params, recipient }`;
  - resuelve el idioma y el huso **al enviar** (I18N.4);
  - arma asunto y cuerpo con `createTranslator` y fechas con `createFormatter({ locale: formatLocale, timeZone })`, mostrando siempre la zona;
  - `template` es una unión derivada de las claves de `email.*`.
- **Jobs**: el payload lleva `recipientAccountId` o, si no hay cuenta, `fallbackLocale` y `fallbackTimeZone`.
- **Exportadores** (Fase 7) y **servidor MCP** (Fase 11) reciben el idioma efectivo de la cuenta del `IdentityProvider`.
- **`ContentModerator`** (Fase 5): con `participantLocale` fijo recibe ese idioma; con `auto`, la unión de las listas activas.

**Endpoints**:

| Método | Ruta | Actor | Use case |
|---|---|---|---|
| GET | `/api/me` | presentador | `GetAccount` (con `effectiveLocale`) |
| PATCH | `/api/me` | presentador | `UpdateAccountPreferences` (nombre, idioma, huso) |
| PATCH | `/api/presentations/:id/settings` | dueño o editor | `UpdatePresentationSettings` (incluye `participantLocale`, Fase 3) |

## Frontend (`apps/web`)

- **Configuración de next-intl**:
  - `i18n/request.ts` llama a `resolveLocale` con los candidatos de la ruta y devuelve `{ locale, messages, timeZone, now, formats }`;
  - para que los formatos regionales usen `formatLocale` (R-I18N.10), el formateador se crea con `formatLocale` y los mensajes con `locale`.
  - **Spike de medio día en la Fase 1**: confirmar que next-intl acepta un `locale` regional (`es-AR`) con los mensajes de `es-419`. Si no lo acepta, los formatos se aplican con un `useFormatLocale()` propio y los números dentro de mensajes ICU usan `es-419`.
- **Routing**:
  - el sitio público (`(marketing)`) usa `localePrefix: 'as-needed'`, `pathnames` localizados y `localeDetection: false`; el `proxy.ts` cubre solo esas rutas;
  - la app (`(app)`), auth y participante (`(join)`) van sin prefijo.
- **`AppConfig`** de next-intl tipa `Locale`, `Messages` (de `es-419`) y `Formats`, y `createMessagesDeclaration` tipa los argumentos ICU.
- **Componentes en `packages/ui`**:
  - `LanguageSelect`: nombres de idioma en su propio idioma, con la etiqueta "beta" desde `locale-status.generated.ts`;
  - `TimeZoneCombobox`: "(GMT-03:00) Buenos Aires", con búsqueda;
  - `LanguageBanner`: "View in English" o "Ver em português", cerrable;
  - `TimeZoneMismatchNotice`.
  
  Ninguno tiene textos propios: los reciben por props desde el catálogo.
- **"Mi cuenta"**: la sección "Idioma y región" guarda con `PATCH /api/me` y hace `router.refresh()`.
- **Cliente HTTP**:
  - convierte las respuestas de error en `ApiError { code, details, issues }`;
  - `useErrorMessage(error)` devuelve `t(\`errors.${code}\`, details)`, y para los issues `validation.*`.
- **Participante**: `ParticipantShell` agrega "Idioma" al menú de personalización y el cambio hace `router.refresh()`.
- **Registro**: el formulario manda `timeZone` desde `Intl.DateTimeFormat().resolvedOptions().timeZone`.
- **`<html lang>`** es siempre igual al `locale` resuelto.

## Observabilidad

- **Logs**:
  - WARN `i18n.missing_key` (`key`, `locale`, `app`), deduplicado por clave e idioma cada 10 minutos;
  - INFO `account.preferences_updated` (`accountId`, `locale`, `timeZone`; sin email);
  - `mail.sent` suma `locale` y `localeSource`;
  - ningún log lleva `message` traducido.
- **Métricas OTel**:
  - `tribu.i18n.missing_keys` (counter por `locale`);
  - `tribu.i18n.resolved_locale` (counter por `locale` y `source`: `profile`, `cookie`, `presentation`, `header`, `url`, `default`), que sirve para medir cuánta gente llega con portugués antes de activar `pt-BR`;
  - `tribu.i18n.accept_language_unmatched` (counter por idioma base sin soporte, por ejemplo `fr`).
- **Alerta**: `tribu.i18n.missing_keys` mayor que 0 durante 15 minutos en producción, porque indica que CI dejó pasar un catálogo incompleto.

## Tests

- **Unitarios (Vitest)**:
  - `resolve-locale.spec`: tabla completa de candidatos por tipo de ruta y negociación;
  - `format-money.spec`, `formats.spec` y `format-locale.spec`: salidas comparadas contra `Intl` en la imagen fijada;
  - `messages.spec`: plurales de I18N-22;
  - `localized-text.spec`: fallback de `pt-BR` a `es-419`;
  - `validation-messages.spec`;
  - `avatar-catalog.spec`;
  - `release-check.spec`.
- **Scripts de CI**:
  - `i18n-catalogs.spec` cubre `i18n-check.ts` con catálogos de prueba: uno sano y uno roto a propósito por cada regla de I18N-01 a I18N-04 y I18N-08;
  - el glosario se chequea en el mismo script: si `es-419` contiene "Tribu", la traducción también.
- **Tipos**: `i18n-types.test-d.ts` con `expectTypeOf` y `// @ts-expect-error` (I18N-05).
- **Integración (Testcontainers)**:
  - `account.int`, `signup.int`, `errors.int`;
  - `email-renderer.int` y `mail-jobs.int`, con Mailpit leyendo asunto y cuerpo;
  - `invitation-email.int`, `export.int`, `mcp-i18n.int`, `pricing.int`, `templates.int`, `catalog.int`.
- **E2E (Playwright)**: los contextos se crean con `locale` y `timezoneId` del navegador explícitos.
  - `i18n.e2e`, `account-language.e2e`, `timezone.e2e`, `participant-language.e2e`, `errors.e2e`, `seo.e2e`;
  - `pseudo-locale.e2e` corre solo en el job de staging.
- **Job `i18n` de CI** (y pre-push): corre `i18n:check`, lint, `tsc`, los tests de tipos y `release-check` en modo informativo, salvo en ramas `release/*`, donde bloquea.
- Los tests citan su ID en el título (`it('[I18N-22] …')`) para el script de trazabilidad.

## Verificación

- [ ] `pnpm turbo lint typecheck test` en verde, con el job `i18n` incluido.
- [ ] Con `docker compose up`, crear una cuenta con el navegador en inglés: la app sale en inglés y "Mi cuenta" muestra "Automático" y el huso del navegador.
- [ ] Cambiar a Español, confirmar el cambio sin recargar, abrir otro navegador y confirmar que sigue en español. Volver a "Automático".
- [ ] Pedir la recuperación de contraseña y ver en Mailpit asunto, cuerpo y hora en el idioma y el huso del perfil.
- [ ] Provocar `JOIN_CODE_NOT_FOUND` con la UI en inglés y en español, y confirmar en la pestaña de red que el texto visible no es `message`.
- [ ] Levantar staging con `en-XA` y recorrer las pantallas a 375 px buscando texto sin corchetes.
- [ ] Desde la Fase 3: presentación en `en`, participante con el navegador en español, elegir Español en su menú y confirmar que otro participante no cambia.
- [ ] Desde la Fase 10.1: validar `hreflang` con una herramienta externa de SEO y confirmar que `/` no redirige.

## Decisiones propias a validar

1. **R-I18N.10, formatos regionales** (la más importante). Con `es-419` puro, un argentino vería `ARS 1,234,567.50` y "11:00 p.m.". Propongo formatear con la región del navegador cuando el idioma coincide, para que vea `$ 1.234.567,50`. Requiere el spike de next-intl descrito en Frontend.
2. **`hreflang="es"`** (no `es-419`) en el sitio público, para que también apunte a España, porque hay una sola versión en español. `<html lang>` sí es `es-419`.
3. **Una sola cookie `NEXT_LOCALE`** para visitante y participante, válida para todo el dispositivo. Con sesión, la cookie no participa en "Automático".
4. **`participantLocale` se fija al crear** la presentación con el idioma del presentador y no sigue sus cambios posteriores.
5. **Aviso de huso distinto** (I18N.1, paso 4), huso `UTC` si el navegador no lo informa, y emails con la zona siempre visible.
6. **Galería de plantillas**: las que no tienen variante en el idioma del usuario se muestran al final con la etiqueta del idioma, en vez de ocultarse.
7. **`pt-BR` faltante en la grilla**: publica con fallback a español y un aviso, en vez de bloquear.

## Cambios a otros documentos

No se aplicaron. Quedan listados para cuando Gabriel apruebe esta spec.

- **[[Plan de implementación - Tribu MVP]]**:
  - *Convenciones compartidas*: reemplazar "Todo lo que ve el usuario va en castellano, mediante next-intl (…)" por: "Todo texto del sistema sale de los catálogos de `packages/i18n` (idioma fuente `es-419` con tú; `en` desde la Fase 1; `pt-BR` desde la 8 o la 10.1), con next-intl en la web y `use-intl/core` en la API. El dominio emite códigos, no textos. Ver [[Spec - Multilenguaje (i18n)]]".
  - *Estructura del monorepo*: sumar `packages/i18n/` ("catálogos ICU, resolución de idioma y formatos; depende de `contracts`") y `scripts/i18n-*.ts`.
  - *Registro central de `ErrorCode`*:
    - renombrar la columna a "Mensaje (es-419)" y pasar a tú los mensajes con voseo: "Revisa los campos marcados", "Inicia sesión para continuar", "Vuelve a entrar con el código", "No tienes permiso para hacer esto", "No encontramos esa presentación. Revisa el código", "No puedes votar tu propia pregunta", "Termina la sesión primero", "No puedes mover una carpeta dentro de sí misma", "Vacía la carpeta antes de borrarla", "Revisa las diferencias", "El link venció. Pide uno nuevo", "Usa PNG, JPG, WebP o SVG", "Prueba de nuevo";
    - `TOO_MANY_ATTEMPTS` pasa a "Espera {retryAfterSeconds, plural, one {# segundo} other {# segundos}} antes de volver a intentarlo";
    - agregar: "El front traduce por `code`; `message` sale en el idioma resuelto y es para MCP, integraciones y debugging".
  - *Stack*: en "Web" dejar next-intl y sumar "API: `use-intl/core`".
  - *Trazabilidad*: sumar la fila "Transversal · Multilenguaje (i18n) | 48 | I18N-01 a I18N-48", el prefijo `I18N-{nn}` en la lista de prefijos y llevar el total de 737 a **785**.
- **[[Spec - Sesión en vivo y unión por código|Fase 1]]**:
  - *Depende de*: la fase crea `packages/i18n` con `es-419` y `en`. ✅ aplicado 27-nov
  - F1-56: "en español" pasa a `es-419` y se agrega "con cookie `NEXT_LOCALE`, gana la cookie" (detalle en I18N-12). ✅ aplicado 27-nov
  - F1-57: extender a `packages/ui` y a las plantillas de email (I18N-07). ✅ aplicado 27-nov
  - F1-81: "Puede cambiar nombre, idioma (con 'Automático (idioma del navegador)', por defecto) y huso horario". ✅ aplicado 27-nov
  - Schema: campos `locale`, `detectedLocale`, `detectedLocaleTag` y `timeZone` en `user`. ✅ aplicado 27-nov
  - Endpoints: `GET/PATCH /api/me`. ✅ aplicado 27-nov
  - `AvatarCatalog` con nombres por idioma (R-I18N.19). ✅ aplicado 27-nov
  - Los textos de los flujos en voseo se cargan en el catálogo en tú: "Entra en tribu.app/join con el código", "Ingresa el código que ves en la pantalla", "Ya estás adentro, {nombre}. Mira la pantalla", "¿Qué quieres crear?", "Espera un momento antes de volver a intentarlo". ✅ aplicado 27-nov
- **[[Spec - Modo presentación|Fase 3]]**: F3-64 pasa a "`participantLocale: 'auto' | Locale`, por defecto el idioma efectivo del presentador al crear; el participante puede cambiarlo desde su menú" (I18N-29 a I18N-33). El schema suma `presentation.participantLocale` y el panel de la presentación suma la opción "Automático (idioma de cada participante)". ✅ aplicado 27-nov
- **[[Spec - Grilla de planes, promociones y beneficios|Fase 8.1]]**:
  - `feature.name`/`description`, `promotion.displayName`/`marketingBadge` y el nuevo `plan.name`/`description` pasan a `LocalizedTextSchema` (claves `es-419`, `en`, `pt-BR` opcional); ✅ aplicado 27-nov
  - G2 dice "nombre visible es/en (pt opcional)"; ✅ aplicado 27-nov
  - publicar exige `es-419` y `en`, y avisa si falta `pt-BR` (I18N-41). ✅ aplicado 27-nov
- **Fase 8 (cobro)**: precios con `formatMoney` y `FormatLocale`; activación de `pt-BR` al salir a producción si la 10.1 no salió antes; checkout de Mercado Pago o Paddle con el idioma efectivo.
- **[[Spec - Biblioteca, plantillas, temas y onboarding|Fase 10]]**:
  - `template` suma `translationGroupId` con `unique(translationGroupId, locale)`, y `locale` usa los valores de `Locale`; ✅ aplicado 27-nov
  - la galería sigue I18N-42; ✅ aplicado 27-nov
  - F10-03 incluye `pt-BR` cuando está activo y `x-default`. ✅ aplicado 27-nov
- **[[Spec - Sitio de marketing|Fase 10.1]]**:
  - F101-26 suma `/pt-br` y `x-default` (I18N-43); ✅ aplicado 27-nov
  - el selector del `SiteFooter` pasa a es/en/pt (beta); ✅ aplicado 27-nov
  - el banner de idioma va en `/` (I18N-44); ✅ aplicado 27-nov
  - F101-23 corre el detector para cada idioma activo; ✅ aplicado 27-nov
  - activa `pt-BR`. ✅ aplicado 27-nov
- **Otros menores**:
  - Fase 5: `ContentModerator` con listas por `participantLocale` (I18N-35). ✅ aplicado 27-nov
  - Fase 6: F6-10 ordena con `participantLocale` o, si es `auto`, con el idioma efectivo del dueño. ✅ aplicado 27-nov
  - Fase 7: exportaciones según I18N-39. ✅ aplicado 27-nov
  - Fase 9: F9-11 ya coincide; aclarar "en 'Automático', el último idioma detectado". ✅ aplicado 27-nov
  - Fase 11: F11-21 dice "idioma efectivo de la cuenta". ✅ aplicado 27-nov
  - [[Indice]]: sumar este documento a la lista de documentos.
- **Matriz de trazabilidad** (`docs/specs/` del repo): agregar I18N-01 a I18N-48, cada uno con la fase que lo habilita, según la tabla "A qué fases aplica y desde cuándo".
