---
proyecto: tribu
tipo: investigación
estado: vigente (27-nov-2026)
---

# Investigación — Multilenguaje (i18n)

Índice: [[Indice]] · Plan: [[Plan de implementación - Tribu MVP]] · Arquitectura: [[Arquitectura - Monolito modular hexagonal]] · Origen del pedido: [[Revisión 27-nov - Hallazgos pendientes de aplicar]] (pedido nuevo 2)

**Pedido de Gabriel**: "que la plataforma sea multi lenguaje, con un patrón para que el wording de todo el código tenga traducción según el lenguaje de preferencia y que se pueda cambiar en el perfil de la persona".

**Decisión en una línea**: un solo set de catálogos ICU en `packages/i18n` (JSON por idioma, `es` como fuente), consumidos por **next-intl 4** en la web y por **`use-intl/core`** (el núcleo de next-intl, sin React) en la API; claves tipadas por el compilador; el idioma se resuelve perfil > cookie > `Accept-Language` > `es`; el dominio nunca traduce, solo emite códigos y parámetros.

Versiones verificadas en npm el 27-nov-2026: `next-intl` 4.16.2, `use-intl` 4.15.1, `intl-messageformat` 12.2.1, `nestjs-i18n` 10.8.5, `i18next` 27.2.10 / `react-i18next` 18.0.3, `@lingui/core` 6.12.0, `@inlang/paraglide-js` 3.2.2, `eslint-plugin-i18next` 6.1.5, `@lingual/i18n-check` 0.9.5, `@formatjs/cli` 6.23.1.

---

## Criterios de investigación

| # | Pregunta | Respuesta corta |
|---|---|---|
| 1 | ¿Qué librería en Next.js App Router con server components? | **next-intl 4**: ya está en el stack, es ICU nativo, funciona igual en server y client components (`getTranslations` / `useTranslations`), tipa claves, argumentos ICU, locales y formatos, y trae routing con `hreflang`. |
| 2 | ¿Y del lado de NestJS? | **No usar nestjs-i18n**. Se usa `createTranslator` / `createFormatter` de `use-intl/core` sobre **los mismos catálogos**. nestjs-i18n tiene su propio formato, sus propios tipos generados (`typesOutputPath`) y su propio pipeline: dos motores sobre un catálogo garantizan divergencias sutiles (plurales, escapes, fallback). |
| 3 | ¿Formato de mensajes? | **ICU MessageFormat** (plural, select, selectordinal, número y fecha embebidos). Es el estándar que entienden next-intl, FormatJS, Lingui, Tolgee, Crowdin y Weblate, así que no ata a ninguna herramienta. |
| 4 | ¿Fechas, números y dinero? | Siempre `Intl` vía el formateador de next-intl/use-intl con **formatos con nombre** compartidos. `Money` se formatea con una función propia de `packages/i18n` que usa `Intl.NumberFormat` con la moneda del VO y el valor decimal exacto (sin pasar por `number`). |
| 5 | ¿Fuente de verdad de las claves? | `packages/i18n/messages/{locale}/*.json`, un archivo por namespace. `es` es el idioma fuente: de su tipo sale el tipo de las claves (`AppConfig.Messages`). Una clave que no existe en `es` no compila. |
| 6 | ¿Cómo evitar strings sueltos? | `eslint-plugin-i18next` (regla `no-literal-string`) en `apps/web` y `packages/ui`; en la API, el tipo: los errores de dominio solo aceptan un `ErrorCode` y los emails solo una clave de plantilla. Más una corrida E2E en pseudo-idioma que detecta lo que el lint no ve. |
| 7 | ¿Cómo se resuelve el idioma? | Presentador: perfil > cookie `NEXT_LOCALE` > `Accept-Language` > `es`. Participante anónimo: su elección explícita > idioma fijado en la presentación > `Accept-Language` > `es`. Sitio público: la URL manda. |
| 8 | ¿Emails y jobs? | En el idioma **del destinatario**, resuelto **al momento de enviar** (no al encolar). Si el destinatario no tiene cuenta, el del que dispara la acción (ya acordado en F9). |
| 9 | ¿Errores de la API? | La API devuelve `{ code, message, ...detalles }`. El **front traduce por `code`** (fuente de verdad, mismo catálogo); el server igual llena `message` en el idioma resuelto para clientes que no son nuestra web (MCP de la Fase 11, integraciones, curl). |
| 10 | ¿SEO? | Rutas `/` (es, sin prefijo), `/en/...`, `/pt-br/...` con URLs localizadas, `hreflang` cruzado + `x-default`, sitemap con alternates, `<html lang>` correcto y **sin redirección automática** por `Accept-Language` en páginas indexables. |
| 11 | ¿Qué se traduce? | Todo lo que escribe el equipo de Tribu (UI, emails, errores, nombres de planes, categorías, placeholders). Lo que escribe el usuario no se traduce nunca. |
| 12 | ¿Gestión de traducciones? | MVP: catálogos en git, `es` lo escriben los devs, `en`/`pt-BR` los propone la IA con glosario y contexto y se revisan en el PR. Cuando entren traductores externos, **Tolgee autoalojado**. |
| 13 | ¿Qué verifica CI? | Claves faltantes, sobrantes y sin uso; sintaxis ICU; mismos argumentos ICU en todos los idiomas; categorías de plural completas por idioma; cada `ErrorCode` con su mensaje; tipado de claves; pseudo-idioma sin textos crudos ni desbordes. |
| 14 | ¿Idiomas iniciales? | `es` (rioplatense, voseo, como ya está escrito todo), `en` y `pt-BR`. Etiquetas BCP 47. RTL no. |
| 15 | ¿Hace falta un puerto `Translator`? | **No en el dominio ni en los use cases**. La traducción es una función pura sobre catálogos versionados en el repo, sin proveedor alternativo. Vive en los adapters de borde (filtro de excepciones, renderer de emails, servidor MCP) como un servicio de infraestructura `MessageCatalog`. Detalle en "Patrón recomendado". |

---

## Opciones evaluadas

### Librería del front

| Opción | Pros | Contras | Veredicto |
|---|---|---|---|
| **next-intl 4.16** | Pensada para App Router: `getTranslations` en server components, `useTranslations` en client, mismas claves. ICU nativo. Tipado de claves (`AppConfig.Messages`), de argumentos ICU (`createMessagesDeclaration`, experimental), de locales (`AppConfig.Locale`) y de formatos con nombre (`AppConfig.Formats`). Routing con `localePrefix` (`always`/`as-needed`/`never`), `pathnames` localizados, cookie `NEXT_LOCALE` y alternate links. El núcleo `use-intl/core` corre en Node sin React. Ya está en el stack. | El tipado de argumentos depende de una opción experimental que genera `*.d.json.ts`. Catálogos por clave (no por texto fuente): hay que nombrar claves con disciplina. | **Elegida** |
| i18next + react-i18next | Ecosistema enorme, plugins, backend remoto, `eslint-plugin-i18next` nativo. | Formato propio (`{{var}}`, plurales con sufijos `_one`/`_other`); ICU solo vía plugin. En App Router hay que armar a mano la instancia por request en server components. Dos formas de hacer lo mismo. | Descartada |
| Lingui 6 | ICU, macros (`t`, `Trans`, `Plural`) donde el texto fuente vive en el código, extracción automática a catálogos PO, compilación en build con runtime ~2 kB, soporte de RSC. | Requiere plugin de SWC/Babel en Next y en Nest (dos toolchains de compilación). Las IDs derivadas del texto cambian al editar el castellano. El texto en el código choca con "todo en catálogos" y con la regla de identificadores en inglés. | Descartada |
| Paraglide JS 3 (inlang) | Mensajes compilados a funciones tipadas (`m.greeting({ name })`), tree-shaking por mensaje, bundles por idioma experimentales, middleware para SSR. | Plurales e ICU por plugins/variantes, no nativos. El integrador principal es Vite; en Next.js el soporte es menos maduro. Formato propio de inlang. Ventaja de bundle poco relevante: nuestro peso está en el editor, no en los textos. | Descartada |

### Del lado de la API

| Opción | Pros | Contras | Veredicto |
|---|---|---|---|
| nestjs-i18n 10.8 | Integración Nest (resolvers por header/cookie/query, `I18nContext`, validación de DTO traducida, tipos generados). | Segundo motor y segundo formato sobre el mismo texto. La validación ya es zod en el borde, no class-validator. Agrega un pipeline de tipos paralelo. | Descartada |
| **`use-intl/core` sobre `packages/i18n`** | Mismo parser y mismas reglas de plural que la web: si se ve bien en el front, sale igual en el email. Sin dependencias de Nest. Un solo catálogo. | Hay que escribir la resolución de idioma (unas 40 líneas) y el filtro de excepciones. | **Elegida** |
| `intl-messageformat` (FormatJS) directo | Muy estable, base de react-intl. | Sería un tercer motor distinto del de la web. | Descartada |

### Herramienta de traducción

| Opción | Tipo | Pros | Contras | Veredicto |
|---|---|---|---|---|
| **Git + IA + revisión en PR** | — | Cero infraestructura. El catálogo es código: CI lo valida, el PR lo revisa. | No escala a traductores no técnicos. | **MVP** |
| **Tolgee** | Núcleo open source autoalojable + módulos Enterprise; cloud con plan gratis (30.000 palabras, 3 asientos) | ICU, edición en contexto, IA y traducción automática (propias API keys en self-hosted), CLI para push/pull a JSON. Encaja con "autoalojado sin proveedores". | Un servicio más para operar. Algunas funciones son EE. | **Cuando haya traductores externos** |
| Weblate | Open source (GPL-3.0), autoalojable o SaaS | Basado en git (commitea al repo), maduro, chequeos de calidad. | UI más pesada; sin edición en contexto en la app. | Alternativa a Tolgee |
| Crowdin / Lokalise | SaaS | Marketplace de traductores, integraciones, memoria de traducción. | Pago por palabras/asientos, dependencia de proveedor. | Solo si se contrata traducción profesional masiva |

---

## Patrón recomendado

### Estructura

```
packages/i18n/
  src/locales.ts           locales, defaultLocale, fallbacks, Locale (tipo), localeSchema (zod)
  src/resolve-locale.ts    resolveLocale(candidates): función pura de negociación
  src/format-money.ts      formatMoney(money, locale)
  src/formats.ts           formatos con nombre compartidos (fechas, números)
  src/catalog.ts           loadMessages(locale) con fallback ya mergeado
  messages/es/common.json  messages/es/errors.json  messages/es/email.json  ...
  messages/en/...          messages/pt-BR/...
scripts/
  i18n-placeholders.ts     paridad de argumentos ICU y categorías de plural
  i18n-pseudo.ts           genera el pseudo-idioma en-XA (solo dev/staging)
```

`apps/web` y `apps/api` importan de `@tribu/i18n`. Agregar un idioma = agregar la carpeta `messages/{locale}`, sumarlo a `locales` y correr CI: ese es el "plug and play".

### Locales y tipos

```ts
import { z } from 'zod';

export const locales = ['es', 'en', 'pt-BR'] as const;
export type Locale = (typeof locales)[number];
export const defaultLocale: Locale = 'es';
export const localeSchema = z.enum(locales);

export const fallbackChain: Record<Locale, readonly Locale[]> = {
  es: [],
  en: ['es'],
  'pt-BR': ['es'],
};
```

El fallback de `pt-BR` es `es` y no `en`: un lector de portugués entiende mejor castellano que inglés. En producción el fallback es una red de seguridad (CI impide que falten claves), no un mecanismo de trabajo.

```ts
import type { formats } from '@tribu/i18n/formats';
import type { Locale } from '@tribu/i18n';
import type messages from '@tribu/i18n/messages/es';

declare module 'next-intl' {
  interface AppConfig {
    Locale: Locale;
    Messages: typeof messages;
    Formats: typeof formats;
  }
}
```

### Una clave tipada

```tsx
import { getTranslations } from 'next-intl/server';

export async function SlidePanelHeader() {
  const t = await getTranslations('editor.slidePanel');
  return <h2>{t('title')}</h2>;
}
```

`t('titel')` o `getTranslations('editor.slidePanl')` no compilan. Con `createMessagesDeclaration` activado en el plugin de next-intl (genera `messages/es.d.json.ts` en `next dev` / `next build` / `next typegen`), tampoco compila `t('votes')` sin el argumento `count`.

**Convención de claves**:
- `{área}.{pantalla o componente}.{elemento}` en camelCase y en inglés: `editor.slidePanel.addSlide`, `join.codeForm.submit`, `account.language.label`.
- Namespaces fijos de primer nivel: `common` (acciones y palabras reutilizables), `errors` (una clave por `ErrorCode`, en MAYÚSCULAS igual que el enum: `errors.JOIN_CODE_NOT_FOUND`), `email.{plantilla}.{subject|preheader|body...}`, `plans`, `features`, `marketing.{página}`, `participant`, `presenter`, `editor`, `account`.
- La clave nombra el **significado**, no el texto (`deleteConfirm`, no `areYouSure`). Nada de concatenar fragmentos: toda oración completa es un solo mensaje ICU con argumentos. Solo `common` se reutiliza entre pantallas.
- Claves dinámicas solo en tres lugares acotados y declarados (`errors.*`, `plans.*`, `features.*`), con su tipo derivado del enum para que el compilador igual los controle.

### Un mensaje ICU

```json
{
  "results": {
    "votes": "{count, plural, =0 {Todavía no hay votos} one {# voto} other {# votos}}",
    "status": "{status, select, live {En vivo} ended {Terminada} other {Borrador}}",
    "lastVote": "Último voto {when, time, short}",
    "place": "Quedaste en {position, selectordinal, other {#.º}} lugar"
  }
}
```

Género gramatical: no se pide ni se infiere el género de las personas. Se redacta neutro ("Te damos la bienvenida", no "Bienvenido/a"). `select` se usa para valores que el sistema conoce (estado, rol, tipo de slide).

### Dinero y fechas

```ts
import type { Money } from '@tribu/contracts';
import type { Locale } from './locales';

export function formatMoney(money: Money, locale: Locale): string {
  const digits = new Intl.NumberFormat('en', { style: 'currency', currency: money.currency })
    .resolvedOptions().maximumFractionDigits ?? 2;
  const negative = money.minorUnits < 0n;
  const absolute = (negative ? -money.minorUnits : money.minorUnits).toString().padStart(digits + 1, '0');
  const decimal = digits === 0 ? absolute : `${absolute.slice(0, -digits)}.${absolute.slice(-digits)}`;
  return new Intl.NumberFormat(locale, { style: 'currency', currency: money.currency })
    .format(`${negative ? '-' : ''}${decimal}` as Intl.StringNumericLiteral);
}
```

La moneda la decide el `Money`, nunca el idioma: un usuario en inglés que paga en ARS ve `ARS 1,234.56`. `Intl.NumberFormat.format` acepta strings decimales exactos (Intl.NumberFormat v3), así que no hay pérdida en montos grandes. Las fechas se formatean con el **huso horario del usuario** (campo `timeZone` del perfil, IANA, tomado del navegador al registrarse); sin él, next-intl avisa del riesgo de diferencias entre server y client, y los emails mostrarían la hora del servidor.

### El error de la API

El dominio lanza solo códigos; el filtro de excepciones (adapter de borde) traduce:

```ts
export class DomainError extends Error {
  constructor(readonly code: ErrorCode, readonly details: Record<string, string | number> = {}) {
    super(code);
  }
}

@Catch(DomainError)
export class DomainErrorFilter implements ExceptionFilter {
  constructor(private readonly catalog: MessageCatalog) {}

  catch(error: DomainError, host: ArgumentsHost) {
    const http = host.switchToHttp();
    const locale = http.getRequest<LocalizedRequest>().locale;
    const t = this.catalog.translator(locale, 'errors');
    http.getResponse<Response>()
      .status(errorHttpStatus[error.code])
      .setHeader('Content-Language', locale)
      .json({ code: error.code, message: t(error.code, error.details), ...error.details });
  }
}
```

En el front, el cliente HTTP convierte la respuesta en un `ApiError` y la UI hace `tErrors(error.code, error.details)`. **El front ignora `message`**: así el texto que ve la persona siempre está en el idioma de la UI aunque la API haya resuelto otro (por ejemplo, un participante anónimo con idioma fijado por la presentación). `message` existe para MCP (F11 exige mensajes en el idioma del usuario), integraciones y debugging. Los dos salen del mismo catálogo, así que nunca se contradicen. Los logs no se traducen: llevan `code`, nunca `message`.

### Un email

El use case no conoce textos: pasa el idioma del destinatario y los datos.

```ts
export class SendCollaboratorInvitation {
  constructor(private readonly mailer: Mailer, private readonly accounts: AccountRepository) {}

  async execute(invitation: Invitation, inviter: Account): Promise<void> {
    const invitee = await this.accounts.findByEmail(invitation.email);
    await this.mailer.send({
      to: invitation.email,
      locale: invitee?.locale ?? inviter.locale,
      template: 'invitation',
      params: { inviterName: inviter.name, presentationTitle: invitation.presentationTitle, url: invitation.url },
    });
  }
}
```

El adapter (`SmtpMailer` o `ResendMailer`) usa un `EmailRenderer` compartido entre adapters, que arma asunto y cuerpo con `createTranslator({ locale, messages, namespace: 'email.invitation' })` de `use-intl/core` y formatea fechas con `createFormatter({ locale, timeZone })`. `template` es un tipo unión derivado de las claves de `email.*`, así que una plantilla inexistente no compila. `presentationTitle` es contenido del usuario: va como argumento, nunca se traduce.

**Jobs en segundo plano** (pg-boss): el payload lleva `recipientAccountId`, y el idioma se lee **al ejecutar** el job (si cambió su preferencia entre medio, gana la nueva). Solo cuando el destinatario no tiene cuenta, el payload lleva `fallbackLocale`.

### ¿Puerto `Translator`? No, y por qué

En esta arquitectura un puerto existe para aislar algo **externo y reemplazable** (tiempo real, email, pagos) o **no determinista** (reloj, IDs). La traducción no es ninguna de las dos: es una función pura de `(catálogo versionado en el repo, locale, clave, argumentos)`, sin proveedor alternativo realista. Un puerto en la capa de aplicación invitaría además a que los use cases armen textos, que es justo lo que no queremos: el dominio emite `ErrorCode`, claves de plantilla y parámetros, y **traducir es responsabilidad del borde** (web, filtro de excepciones, renderer de emails, servidor MCP, exportadores PDF/XLSX).

Lo que sí hay es un servicio de infraestructura `MessageCatalog` en `apps/api/src/platform/i18n` (con `translator(locale, namespace)` y `formatter(locale, timeZone)`), inyectado solo en adapters. Si el día de mañana los catálogos se sirven desde Tolgee en caliente, cambia la implementación de ese servicio y nada más. Lo que sí entra al dominio es el VO `Locale` (validado con `localeSchema`), porque "el idioma preferido de una cuenta" y "el idioma de la audiencia de una presentación" son datos de negocio.

---

## Resolución del idioma

```mermaid
flowchart TD
    A[Request] --> B{¿Ruta pública indexable?<br/>marketing, plantillas públicas}
    B -- sí --> C[Locale de la URL<br/>/ = es, /en, /pt-br]
    B -- no --> D{¿Participante en /join o /v/voteKey?}
    D -- sí --> E{¿Eligió idioma en su selector?<br/>cookie del dispositivo}
    E -- sí --> F[Ese idioma]
    E -- no --> G{¿La presentación fija idioma?}
    G -- sí --> H[presentation.participantLocale]
    G -- auto --> I[Accept-Language negociado]
    D -- no --> J{¿Sesión de presentador?}
    J -- sí --> K[account.locale del perfil]
    J -- no --> L{¿Cookie NEXT_LOCALE?}
    L -- sí --> M[Cookie]
    L -- no --> I
    I --> N{¿Hay match?<br/>pt → pt-BR, en-GB → en, es-MX → es}
    N -- sí --> O[Locale negociado]
    N -- no --> P[es por defecto]
```

Reglas que acompañan al diagrama:

- **Una sola función pura** `resolveLocale` en `packages/i18n`, usada por el `getRequestConfig` de next-intl (en `i18n/request.ts`) y por el middleware de la API. Negocia por idioma base: `pt`, `pt-PT` → `pt-BR`; `en-GB` → `en`; `es-MX` → `es`.
- **Sitio público**: next-intl con `localePrefix: 'as-needed'` (castellano sin prefijo, como pide F101-26), `pathnames` localizados y `localeDetection: false` para esas rutas. Motivo: Google recomienda no redirigir por idioma del navegador, porque su crawler casi no manda `Accept-Language` y terminaría viendo una sola versión. En lugar de redirigir, un banner discreto ofrece "View in English". El matcher del `proxy.ts` (así se llama el middleware desde Next.js 16) cubre solo esas rutas.
- **App del presentador**: rutas sin prefijo de idioma (no se indexan). El idioma sale del perfil; la cookie solo cubre la pantalla de login y el registro.
- **Registro**: la cuenta nace con el idioma resuelto en ese momento, persistido en `account.locale` (campo adicional del usuario de Better Auth).
- **Cambio en el perfil** ("Mi cuenta", F1-81): `PATCH /me` con `{ locale, timeZone }` validado por zod; persiste, setea la cookie `NEXT_LOCALE` (para que login y marketing coincidan) y el front hace `router.refresh()`. Desde ese momento, UI, errores, emails y jobs salen en el idioma nuevo.
- **Participante**: la presentación tiene `participantLocale: 'auto' | Locale`. El participante puede sobrescribirlo desde su selector (la personalización del participante del relevamiento incluye idioma); su elección se guarda en una cookie del dispositivo, no en la sesión.
- **`<html lang>`** siempre igual al locale resuelto; la API responde `Content-Language`.

---

## Qué se traduce y qué no

| Se traduce (contenido del sistema) | Cómo | No se traduce (contenido del usuario) |
|---|---|---|
| UI de web, PWA del participante y vista de presentación | Catálogos | Títulos, preguntas, opciones y textos de slides |
| Mensajes de error (`errors.{CODE}`) | Catálogos | Respuestas de participantes, nube de palabras, Q&A, comentarios |
| Emails transaccionales (asunto, cuerpo, pie legal) | Catálogos (`email.*`) | Nombres de personas, organizaciones y carpetas |
| Placeholders del editor ("Escribí tu pregunta") | Catálogos: se muestran, no se guardan | Contenido que el usuario aceptó de un placeholder (una vez guardado es suyo) |
| Encabezados de exportaciones PDF/XLSX | Catálogos, en el idioma de quien exporta | Los datos exportados |
| Nombres y descripciones de planes y features de la grilla | **Campo localizado en la base** (`{ es, en, 'pt-BR' }`) porque la grilla se versiona y edita sin deploy (Fase 8.1); zod exige `es` y `en` | Código de promoción, nombre de cupón que escribe el admin |
| Categorías de plantillas | Catálogos (son un enum) | — |
| Plantillas oficiales | **Variantes por idioma**: cada plantilla tiene `locale` y un `translationGroupId`; la galería muestra las del idioma del usuario. No se traducen al vuelo, se escriben una por idioma | Plantillas del equipo (contenido del usuario) |
| Páginas de marketing y FAQ | Contenido por idioma (MDX o JSON por locale), con el detector de idioma de F101-23 | — |
| Prompts y errores del servidor MCP (F11) | Catálogos, en el idioma de la cuenta | — |
| Lista de malas palabras del `ContentModerator` | Lista por idioma; se usa el `participantLocale` de la presentación (o todas, si es `auto`) | — |
| Logs, métricas, nombres de eventos | **Nunca**: siempre códigos y claves en inglés | — |

---

## Gestión de traducciones

**Flujo del MVP (sin herramienta externa)**:

1. El dev escribe la clave en `messages/es/*.json` (el castellano es el texto fuente y lo revisa Gabriel).
2. `pnpm i18n:translate` (script propio) toma las claves nuevas o cambiadas en `es` y le pide a la IA las versiones `en` y `pt-BR`, pasándole: el glosario (`packages/i18n/glossary.json`: "presentación", "slide", "código de unión", "Tribu" no se traduce), la descripción de contexto de la clave (archivo `messages/es/_context.json`, que no se carga en runtime) y la regla de conservar los argumentos ICU tal cual.
3. Las traducciones generadas quedan marcadas en `messages/_review.json` como "pendientes de revisión humana". El PR las muestra en el diff; quien revisa las aprueba y se borran de la lista.
4. CI valida todo (ver "Tests y CI"). Un release a producción falla si `_review.json` no está vacío para `en` (el idioma con mercado); `pt-BR` puede salir con IA sin revisar solo si Gabriel lo acepta (pregunta 2).

**Pseudo-localización**: `i18n-pseudo.ts` genera el locale `en-XA` a partir de `es` recorriendo el AST ICU (con `@formatjs/icu-messageformat-parser`, para no tocar argumentos ni plurales): reemplaza letras por equivalentes acentuados, alarga el texto un 35 % y lo encierra entre corchetes (`[Ƥřèšèńţáŕ~~~~]`). Es el mismo estilo del `en-XA` de FormatJS, pero propio, porque `formatjs compile --pseudo-locale` exige salida AST y next-intl consume strings. Sirve para dos cosas: todo texto visible **sin corchetes** es un string que no pasó por el catálogo, y el alargamiento muestra los desbordes (el alemán y el portugués son ~30 % más largos que el inglés). Solo existe en desarrollo y staging.

**Cuándo pasar a Tolgee autoalojado**: cuando entre un traductor que no use git, o un cuarto idioma. Tolgee lee y escribe los mismos JSON ICU vía CLI, así que la migración es un `push` inicial y cambiar el paso 2 por "Tolgee con IA + revisión en su UI". Weblate es la alternativa si se prefiere 100 % GPL y flujo por commits.

---

## Tests y CI

| Chequeo | Herramienta | Falla si… |
|---|---|---|
| Claves faltantes e inválidas | `@lingual/i18n-check -s es -l packages/i18n/messages -o missingKeys invalidKeys` | A `en` o `pt-BR` les falta una clave de `es`, o la estructura no coincide |
| Claves sin uso y no definidas | `@lingual/i18n-check -u apps/web -f next-intl -o unused undefined` (soporte next-intl experimental) + allowlist de namespaces dinámicos (`errors`, `plans`, `features`, `email`) | Hay claves que ningún código usa, o código que usa claves inexistentes |
| Sintaxis ICU | Script propio con `@formatjs/icu-messageformat-parser` | Un mensaje no parsea |
| Paridad de placeholders | `scripts/i18n-placeholders.ts` | Un mensaje tiene distintos argumentos o tipos (`plural`, `select`, `date`…) entre idiomas |
| Categorías de plural | Mismo script, contra `new Intl.PluralRules(locale).resolvedOptions().pluralCategories` | Un `plural` no cubre `other` o le falta una categoría que ese idioma necesita |
| Errores completos | Test unitario sobre `Object.values(ErrorCode)` | Un `ErrorCode` no tiene `errors.{CODE}` en algún idioma (complementa DS-20) |
| Claves tipadas | `tsc --noEmit` + test de tipos de Vitest (`--typecheck`) | Una clave o un argumento ICU inexistente compila |
| Strings sueltos | `eslint-plugin-i18next` `no-literal-string` en `apps/web` y `packages/ui` (amplía F1-57) | Hay texto visible fuera del catálogo |
| Pseudo-idioma | Playwright recorre las pantallas principales en `en-XA` | Aparece texto visible sin marcadores, o hay scroll horizontal a 375 px |
| Cambio de idioma | Playwright E2E del perfil | Ver I18N-12 |

Todo corre en el job `i18n` de CI y en el pre-push. Los tests citan su ID en el título (`it('[I18N-02] …')`) para el script de trazabilidad.

---

## Borrador de criterios de aceptación

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| I18N-01 | Los catálogos `es`, `en` y `pt-BR` | Se corre `i18n:check` | Falla si a algún idioma le falta una clave presente en `es` y lista cada clave faltante con su archivo | U | `i18n-catalogs.spec › completitud` |
| I18N-02 | Un mensaje con `{count, plural, …}` en `es` y `{total, plural, …}` en `en` | Se corre `i18n:check` | Falla indicando la clave y la diferencia de argumentos | U | `i18n-catalogs.spec › placeholders` |
| I18N-03 | Un `plural` en `pt-BR` sin la rama `other` | Se corre `i18n:check` | Falla; también falla si falta una categoría que `Intl.PluralRules('pt-BR')` exige | U | `i18n-catalogs.spec › plurales` |
| I18N-04 | Un mensaje con ICU mal formado (llave sin cerrar) | Se corre `i18n:check` | Falla con la clave, el idioma y la posición del error | U | `i18n-catalogs.spec › sintaxis` |
| I18N-05 | Una clave que ningún código usa (fuera de los namespaces dinámicos declarados) | Se corre `i18n:check` | Falla listando la clave sin uso | U | `i18n-catalogs.spec › sin uso` |
| I18N-06 | Un componente que llama `t('editor.slidePanel.addSlid')` | Se corre `tsc` | No compila | U | `i18n-types.test-d › clave inexistente` |
| I18N-07 | Un mensaje `{count, plural, …}` | Se llama `t('results.votes')` sin `count` | No compila | U | `i18n-types.test-d › argumentos` |
| I18N-08 | El enum `ErrorCode` | Se corre el test de errores | Cada código tiene `errors.{CODE}` en los tres idiomas | U | `error-messages.spec › completitud` |
| I18N-09 | Un `<button>Guardar</button>` en `apps/web` o `packages/ui` | Se corre el lint | Falla con `no-literal-string` | U | `lint › i18n` |
| I18N-10 | `resolveLocale` con `Accept-Language: pt-PT,pt;q=0.9`, `en-GB`, `es-MX` y `fr` | Se negocia | Devuelve `pt-BR`, `en`, `es` y `es` respectivamente | U | `resolve-locale.spec › negociación` |
| I18N-11 | Una cuenta con idioma `en`, cookie `NEXT_LOCALE=es` y `Accept-Language: pt-BR` | Abre la app | Toda la UI está en inglés y `<html lang="en">` | E | `i18n.e2e › precedencia perfil` |
| I18N-12 | Un presentador con la cuenta en castellano | En "Mi cuenta" elige English y guarda | Sin recargar a mano, la UI pasa a inglés y `<html lang="en">`; al entrar desde otro navegador sin cookie sigue en inglés | E | `account-language.e2e › cambio` |
| I18N-13 | Un presentador autenticado | `PATCH /me` con `{ locale: 'en' }` | 200, persiste `account.locale = en`, la respuesta trae el idioma y setea la cookie `NEXT_LOCALE=en` | I | `account.int › idioma` |
| I18N-14 | Un presentador autenticado | `PATCH /me` con `{ locale: 'fr' }` | 400 `VALIDATION_ERROR` con `issues[0].path = ['locale']`; el idioma guardado no cambia | I | `account.int › idioma inválido` |
| I18N-15 | Un visitante sin cuenta con `Accept-Language: en` | Se registra | La cuenta nace con `locale = en` y `timeZone` del navegador | I | `signup.int › idioma inicial` |
| I18N-16 | Un pedido anónimo con `Accept-Language: en` | Ingresa un código inexistente | 404 con `code: JOIN_CODE_NOT_FOUND`, `message` en inglés y `Content-Language: en` | I | `errors.int › idioma anónimo` |
| I18N-17 | Una cuenta en `pt-BR` que manda `Accept-Language: en` | Provoca `SLIDE_LIMIT` | `message` en portugués (gana el perfil); `code` idéntico | I | `errors.int › idioma del perfil` |
| I18N-18 | La UI en castellano y una respuesta de error con `message` en otro idioma | Se muestra el error | El texto visible sale de `errors.{code}` en castellano con los detalles interpolados; `message` no se muestra | E | `errors.e2e › front traduce por código` |
| I18N-19 | Un presentador en castellano invita a un colaborador con cuenta en inglés | Se envía la invitación | Asunto y cuerpo en inglés (cubre también F9-11) | I | `invitation-email.int › idioma del destinatario` |
| I18N-20 | Un email encolado para una cuenta en castellano | La cuenta cambia a inglés antes de que corra el job | El email sale en inglés | I | `mail-jobs.int › idioma al enviar` |
| I18N-21 | Un email con fecha `2026-11-27T02:00:00Z` para una cuenta con `timeZone = America/Argentina/Buenos_Aires` | Se renderiza | Muestra el 26/11 a las 23:00, no la hora del servidor | U | `email-renderer.spec › huso horario` |
| I18N-22 | Un `Money` de `123456789012345678n` centavos en `ARS` | Se formatea en `es` y en `en` | El resultado coincide con `Intl.NumberFormat(locale, { style: 'currency', currency: 'ARS' })` sobre el decimal exacto, sin pérdida de dígitos | U | `format-money.spec › precisión` |
| I18N-23 | Una presentación con `participantLocale = en` y un navegador en castellano | El participante entra por código | Toda la UI del participante está en inglés (cubre F3-64) | E | `participant-language.e2e › fijado` |
| I18N-24 | Una presentación con `participantLocale = auto` | Entran participantes con navegador en `es` y en `pt-BR` | Cada uno ve la UI en su idioma | E | `participant-language.e2e › auto` |
| I18N-25 | Una presentación con `participantLocale = en` | El participante elige Español en su selector | La UI pasa a castellano, se mantiene al volver a entrar desde el mismo dispositivo y no afecta a otros participantes | E | `participant-language.e2e › override` |
| I18N-26 | Una slide escrita en castellano y un participante con la UI en inglés | Ve la slide | La pregunta y las opciones siguen en castellano; solo los controles están en inglés | E | `participant-language.e2e › contenido del usuario` |
| I18N-27 | `/`, `/en` y `/pt-br` | Se piden sin JavaScript | Cada una trae `<html lang>` correcto, `canonical` a sí misma y `hreflang` cruzado a las tres versiones más `x-default` apuntando a `/` | E | `seo.e2e › hreflang` |
| I18N-28 | Un navegador con `Accept-Language: en` | Abre `/` | Responde 200 en castellano, sin redirección, con un banner que ofrece la versión en inglés | E | `seo.e2e › sin redirección` |
| I18N-29 | `sitemap.xml` | Se pide | Cada URL pública aparece con sus alternates por idioma y las rutas localizadas (`/funciones/quiz`, `/en/features/quiz`) | E | `seo.e2e › sitemap i18n` |
| I18N-30 | Una clave que falta en `pt-BR` en tiempo de ejecución (catálogo desplegado incompleto) | Se renderiza | Se muestra el texto de `es`, no la clave cruda, y se loguea `i18n.missing_key` con clave e idioma | I | `catalog.int › fallback` |
| I18N-31 | La grilla de planes con nombres localizados `{ es, en, 'pt-BR' }` | Se pide la página de precios en `en` | Los nombres y features salen en inglés; publicar una versión sin `en` devuelve 400 `VALIDATION_ERROR` | I | `pricing.int › nombres localizados` |
| I18N-32 | La galería de plantillas oficiales | La abre una cuenta en inglés | Muestra las variantes `en`; las que no tienen variante `en` no aparecen (o aparecen marcadas, según decisión) | I, E | `templates.int › idioma` |
| I18N-33 | El pseudo-idioma `en-XA` | Playwright recorre login, home, editor, presentación y participante | No aparece texto visible sin marcadores de pseudo-idioma (fuera del contenido del usuario) | NF | `pseudo-locale.e2e › textos sin catálogo` |
| I18N-34 | El pseudo-idioma `en-XA` (texto +35 %) | Se renderizan las mismas pantallas a 375 px de ancho | No hay scroll horizontal ni botones con texto cortado | NF | `pseudo-locale.e2e › desbordes` |
| I18N-35 | El servidor MCP de la Fase 11 | Una cuenta en inglés pide `prompts/list` o provoca un error | Prompts y mensajes de error en inglés (cubre F11-21) | I | `mcp-i18n.int › idioma de la cuenta` |

---

## Preguntas para Gabriel

1. **Variante del castellano.**
   - A) Un solo `es` en rioplatense con voseo ("Revisá los campos"), como está escrito todo hoy. Cuando se venda fuera de Argentina, se suma `es-419` (tuteo) como capa que solo pisa las claves con voseo.
   - B) Castellano neutro con "tú" desde ahora.
   - C) Dos catálogos completos `es-AR` y `es-419` desde el día uno.
   - **Recomendación: A.** Coherente con el tono del producto y con todas las specs ya escritas; la capa `es-419` cuesta poco después porque solo cambia una fracción de las claves.

2. **¿Cuándo entra `pt-BR`?**
   - A) Estructura lista desde la Fase 1 (es y en activos); `pt-BR` se activa con el sitio de marketing (10.1) y el cobro con Mercado Pago (Fase 8).
   - B) Los tres desde la Fase 1.
   - C) Más adelante, sin fecha.
   - **Recomendación: A.** Brasil es el mercado educativo grande de la región, pero mantener tres idiomas mientras la UI cambia todos los días multiplica el trabajo de revisión; el patrón ya lo soporta sin tocar código.

3. **Idioma por defecto de la audiencia en una presentación nueva.**
   - A) El idioma del presentador, con opción "Automático (idioma del navegador)", y el participante puede sobrescribirlo desde su selector.
   - B) "Automático" por defecto.
   - C) Igual que A pero sin que el participante pueda cambiarlo.
   - **Recomendación: A.** El contenido de las slides está en el idioma del presentador; mezclar controles en inglés con preguntas en castellano confunde más de lo que ayuda. El override del participante cubre accesibilidad y audiencias mixtas.

4. **`/` con navegador en inglés.** F1-56 hoy dice que `/` sale en inglés si `Accept-Language` es `en`.
   - A) Sin redirección en páginas indexables: `/` es siempre castellano y un banner ofrece la versión en inglés; F1-56 se ajusta para `/` y se mantiene para `/join` y `/v/x`.
   - B) Redirigir `/` → `/en` según el navegador.
   - **Recomendación: A.** Es lo que recomienda Google para sitios multilenguaje; con redirección, el crawler indexa mal las versiones.

5. **Herramienta de traducción.**
   - A) Git + traducción con IA + revisión humana en el PR ahora; Tolgee autoalojado cuando haya traductores externos o un cuarto idioma.
   - B) Tolgee desde el día uno.
   - C) Crowdin o Lokalise (SaaS).
   - **Recomendación: A.** Cero infraestructura nueva mientras los únicos que tocan textos son devs, y la salida a Tolgee es directa porque usa el mismo formato.

6. **¿Se puede publicar `pt-BR` traducido por IA sin revisión humana?**
   - A) No para `en`; sí para `pt-BR` con la etiqueta "beta" en el selector, hasta que alguien lo revise.
   - B) No para ningún idioma.
   - **Recomendación: A.** Permite abrir Brasil sin bloquearse por revisión, con la expectativa explícita.

7. **Huso horario en el perfil junto con el idioma.**
   - A) Sí: "Mi cuenta" tiene idioma y huso horario (precargado del navegador al registrarse).
   - B) Solo idioma; las fechas usan el huso del navegador y los emails el de Argentina.
   - **Recomendación: A.** Sin el huso guardado, los emails y las exportaciones muestran la hora del servidor, y next-intl necesita un `timeZone` fijo para que server y client rendericen igual.

8. **Nombres de planes y features de la grilla.**
   - A) Campo localizado en la base (`{ es, en, 'pt-BR' }`), validado por zod al publicar una versión de grilla.
   - B) Claves de catálogo (`plans.pro.name`), lo que obliga a un deploy para renombrar un plan.
   - **Recomendación: A.** La grilla se versiona y se edita sin deploy (Fase 8.1); ponerla en catálogos rompería esa propiedad.

---

## Cambios a aplicar en otros documentos (si se aprueba)

- **Plan, "Convenciones compartidas"**: reemplazar "Todo lo que ve el usuario va en castellano, mediante next-intl (…)" por una referencia a esta nota: catálogos en `packages/i18n`, next-intl en la web, `use-intl/core` en la API, idioma por perfil y fallback `es`.
- **Plan, estructura del monorepo**: sumar `packages/i18n`.
- **Plan, "Registro central de `ErrorCode`"**: aclarar que el front traduce por `code` y que `message` es para clientes que no son la web.
- **Fase 1**: ajustar F1-56 (pregunta 4), extender F1-57 a `packages/ui`, agregar `timeZone` a F1-81.
- **Fase 3**: F3-64 pasa a `participantLocale: 'auto' | Locale` con override del participante (pregunta 3).
- **Fase 10**: `template` suma `locale` y `translationGroupId`.
- **Matriz de trazabilidad**: agregar `I18N-01 a I18N-35`.

---

## Fuentes

- next-intl, TypeScript (`AppConfig`, `Messages`, `Locale`, `Formats`, `createMessagesDeclaration`): https://next-intl.dev/docs/workflows/typescript
- next-intl, configuración de routing (`localePrefix`, `pathnames`, `localeDetection`, `localeCookie`, `alternateLinks`): https://next-intl.dev/docs/routing/configuration
- next-intl, middleware/proxy (orden de detección; `middleware.ts` → `proxy.ts` desde Next.js 16): https://next-intl.dev/docs/routing/middleware
- next-intl, uso sin React (`createTranslator`, `createFormatter` de `use-intl/core`): https://next-intl.dev/docs/environments/core-library
- next-intl 4.0 (locales y argumentos ICU tipados, ESM): https://next-intl.dev/blog/next-intl-4-0
- Next.js `generateMetadata` (`alternates.canonical`, `alternates.languages`): https://nextjs.org/docs/app/api-reference/functions/generate-metadata
- nestjs-i18n (capacidades y tipos generados con `typesOutputPath`): https://nestjs-i18n.com/ y https://nestjs-i18n.com/guides/type-safety
- Lingui (macros, extracción, compilación, RSC): https://lingui.dev/introduction
- Paraglide JS (funciones compiladas, plugin ICU, variantes): https://paraglidejs.com/
- `@lingual/i18n-check` (missingKeys, invalidKeys, unused, undefined; formato next-intl experimental; licencia MIT): https://github.com/lingualdev/i18n-check
- `eslint-plugin-i18next` (`no-literal-string`): https://github.com/edvardchen/eslint-plugin-i18next
- FormatJS CLI (`compile --pseudo-locale`, locales `xx-LS`, `xx-AC`, `xx-HA`, `en-XA`, `en-XB`): https://formatjs.github.io/docs/tooling/cli/
- Tolgee (planes, IA, self-hosted): https://tolgee.io/pricing
- Weblate (GPL-3.0): https://github.com/WeblateOrg/weblate
- Google Search Central, sitios multilenguaje (evitar redirección automática por idioma, `hreflang`, `x-default`): https://developers.google.com/search/docs/specialty/international/managing-multi-regional-sites (no reverificada en esta sesión)
- Versiones: `npm view <paquete> version` corrido el 27-nov-2026.
