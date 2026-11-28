---
proyecto: tribu
tipo: spec técnica
estado: diseño
rama base: develop
---

# Spec — Sitio de marketing (Fase 10.1)

Plan: [[Plan de implementación - Tribu MVP]] · Diseño: [[Sistema de diseño y biblioteca de componentes]] · Índice: [[Indice]]

## Qué resuelve

El sitio público tiene que **vender cada función de forma intuitiva y llamativa**, como la referencia: un mega-menú que muestra todo el producto de un vistazo y **una landing por función** con el mismo esqueleto (hero con demo animada, beneficios en zigzag, 3 pasos, plantillas, funciones relacionadas, FAQ y CTA). Las landings se arman **desde contenido, no con código por página**: sumar una función nueva al sitio es cargar su contenido.

## Depende de

- [[Spec - Biblioteca, plantillas, temas y onboarding]]: home pública, SEO técnico, galería de plantillas y registro.
- [[Sistema de diseño y biblioteca de componentes]].
- `SlideCanvas` (Fase 2), que se reutiliza para las demos animadas.
- [[Spec - Planes, límites y cobro]] (F8.1): la página `/planes` y sus contratos; esta fase la integra al sitio (M9). [[Spec - Consola de administración]]: los planes son datos y solo se muestran los `ON_SALE`.
- Páginas legales (términos, privacidad, cookies) en `es-419` y `en`: **existen desde R0** (P0.2); esta fase las integra al sitio y las traduce a `pt-BR` (M13).
- [[Spec - Multilenguaje (i18n)]]: esta fase **activa `pt-BR`** (P-42); si salió traducido por IA sin revisión, se marca beta (P-46).

Reemplaza y detalla los flujos F10.1 de la Fase 10. Los criterios F10-01 a F10-07 siguen vigentes; esta fase agrega el menú y la plantilla.

## Flujos de usuario

**M1 — Header.**
- Fijo arriba, con fondo blanco y borde inferior al scrollear.
- Contiene: logo, **Producto ▾**, **Soluciones ▾**, **Recursos ▾**, **Precios** y **Hablar con ventas**. Hay un cuarto menú **Empresas ▾** para casos de éxito, seguridad y eventos, que se publica cuando exista ese contenido.
- **Sin adelantos de funciones Enterprise** (P-144): el sitio no muestra funciones que no existen (SSO, SCIM, dominios verificados, grupos) ni badges "Enterprise" con "Contactar ventas". La página de seguridad ("Seguridad y privacidad" en Recursos y, cuando se publique, en Empresas) solo lista lo que funciona hoy: verificación en dos pasos y sesiones abiertas. "Hablar con ventas" sigue siendo el formulario de instituciones (M10), no un acceso a funciones ocultas.
- A la derecha: sin sesión, "Ingresar" (borde) + "Empezar gratis" (primario); con sesión, **"Ir a la app"** (primario, lleva a `/app`) (P-146).
- Es el mismo header en todas las páginas públicas, **también en `/planes`** (M9).

**M2 — Mega-menús** (contenido inicial; editable desde el CMS, ver Patrones):

| Menú | Columnas e ítems |
|---|---|
| Producto | **Herramientas**: tarjetas con ícono, título y bajada: Vista general ("Todo lo que puedes hacer con Tribu"), Tribu en vivo ("Presentaciones interactivas"); y, cuando existan, Encuestas y Pulsos. **Funciones**: Quiz, Votaciones en vivo, Nube de palabras, Preguntas de la audiencia (Q&A), Escalas y ranking, Presentaciones, Integración con IA (MCP), Todas las funciones › |
| Soluciones | **Educación**: Clases, Evaluaciones, Conferencias y seminarios, Aprendizaje híbrido, Ver más ›. **Empresas**: Capacitación, Reuniones de equipo, Talleres, Asambleas, Ver más › |
| Recursos | **Aprender**: Cómo funciona, Plantillas, Blog, Novedades del producto. **Ayuda**: Centro de ayuda, Seguridad y privacidad |

- Se abre con **clic** (y con Enter o Space desde el teclado).
- Con un menú abierto, **pasar el mouse** sobre otro lo cambia sin cerrar.
- Esc, clic afuera o pasar a "Precios" lo cierran.
- El botón del menú activo queda con fondo `surface-sunken` y el chevron rotado.

**M3 — Menú en mobile (< 768 px).** Botón "Menú" (hamburguesa) que abre un `Sheet` de pantalla completa. Cada menú es un acordeón con los mismos ítems, y los CTAs quedan fijos abajo.

**M4 — Página de función** (`/funciones/[slug]`, SSG). Secciones en este orden; cada una es un componente de la biblioteca con contenido de la función:

| # | Sección | Contenido |
|---|---|---|
| 1 | `FeatureHero` | Migas "Inicio — Todas las funciones". H1 en tipografía display comprimida y mayúsculas, con la **primera parte en el color primario** ("VOTACIONES EN VIVO para clases y reuniones"). Bajada de hasta 2 líneas. CTA según sesión: sin sesión, "Empezar gratis con Google" + email; con sesión, "Ir a la app" (P-146). A la derecha, `DevicePreview` (laptop) con una **demo animada** de la función en loop |
| 2 | `FeatureIntro` | H2 + bajada centrados sobre fondo blanco |
| 3 | `FeatureShowcase` ×3 | Bloques en **zigzag** (texto izquierda / demo derecha y al revés): H2 display, párrafo y una demo animada en caja de color suave (`SlideCanvas` en modo demo, foto con tarjeta superpuesta o un video corto) |
| 4 | `HowItWorks` | "Cómo crear [X] en 3 pasos": 3 tarjetas con ícono de trazo, "1. …", "2. …", "3. …" + CTA oscuro "Empieza a crear" |
| 5 | `Carousel` | "Plantillas para [X]": tarjetas grandes (título, bajada, preview oscuro, "Ver plantilla") con "Anterior" / "Siguiente" y swipe en mobile |
| 6 | `RelatedFeatures` | "Más formas de conectar con tu audiencia": grilla de 3 × 2 tarjetas (ícono, título, bajada, "Más información") que enlazan a otras funciones, **excluyendo la actual** |
| 7 | `Accordion` | "Preguntas frecuentes sobre [X]": de 6 a 12 preguntas, **todas en el idioma de la página** (la referencia mezcla español e inglés: no se copia ese error) |
| 8 | `FinalCta` | Banda con frase display y CTA |
| 9 | `SiteFooter` | Columnas Producto, Recursos, Empresa y Legal (acordeones en mobile), selector de idioma es/en/pt (beta) y redes |

**M5 — "Todas las funciones"** (`/funciones`): grilla de tarjetas de todas las funciones, agrupadas (Interactivas, Quiz, Resultados, Colaboración, IA), con filtro por público (Educación / Empresas).

**M6 — "Vista general"** (`/producto`): hero + una banda por herramienta + "Todas las funciones".

**M7 — Página de solución** (`/soluciones/[slug]`): la misma plantilla que M4, con contenido orientado a un caso de uso (por ejemplo, "Clases"). Las secciones 3 y 5 muestran funciones y plantillas filtradas por ese caso.

**M8 — Idioma del sitio.** `/` no redirige por idioma (P-44): si el navegador pide inglés, sale en español con el banner "View in English", que lleva a `/en`; al cerrarlo no vuelve en ese dispositivo y con la cookie `NEXT_LOCALE` no aparece (I18N-44). Las versiones activas son `es-419`, `en` y `pt-BR` (`/pt-br/...`).

**M9 — Precios (`/planes`).** La página la define la Fase 8 (F8.1); el sitio la enlaza desde "Precios", el footer y el sitemap, con estas reglas:
- Lleva el **`SiteHeader` del sitio** (M1), con "Ir a la app" si hay sesión (P-146); no es una pantalla dentro de la app.
- Las tarjetas y la tabla comparativa se generan con los planes `ON_SALE` (al lanzar: Gratis y Completo), nunca con una lista fija de planes.
- En ARS, cada precio se muestra **con y sin impuestos nacionales** (P-76, Res. SIC 4/2025).
- Mientras la compra en la moneda del visitante está en lista de espera (`WAITLIST`), el botón de Completo es **"Avisarme cuando pueda comprar"** (P-79): guarda email, país y moneda, y al abrir la compra de esa moneda llega `plan.purchase_available` (D47). Cuando abre, el mismo botón pasa a "Comprar Completo" sin deploy.
- Con sesión y la prueba de 7 días de Completo en curso, arriba de las tarjetas aparece el chip **"Prueba de Completo: te quedan N días"** (P-86: contador visible).

**M10 — Propuesta para instituciones.** "Hablar con ventas" lleva al formulario de la Fase 8 (F8-59). La propuesta comercial que se le envía a una institución está en ARS; puede llevar una **referencia en USD solo informativa**, con el tipo de cambio cargado a mano en la propuesta: no se guarda como precio, no se publica en el sitio y no se cobra en esa moneda.

**M11 — Centro de ayuda** (`/ayuda`). Artículos estáticos en MDX (`apps/web/content/{locale}/help/…`), validados con zod en el build, en `es-419` y `en` (y `pt-BR` cuando está activo). Portada con buscador y categorías (Primeros pasos, Sesiones en vivo, Quiz, Evaluaciones, Cuenta y planes, Privacidad). La búsqueda corre en el navegador sobre un índice que se genera en el build, sin servicio externo. Cada artículo cierra con "¿No encontraste lo que buscabas? Escríbenos", que lleva al buzón de soporte con su tiempo de respuesta publicado. "Ayuda" en el producto y "Centro de ayuda" en Recursos abren acá.

**M12 — Estado del servicio y denuncia de contenido.**
- `/estado`: estado actual de la app, las sesiones en vivo, el email y los cobros ("Funciona con normalidad", "Funciona con demoras", "Interrumpido") e incidentes de los últimos 90 días. Se publica fuera de la infraestructura principal para que siga visible si la app se cae; el footer la enlaza.
- `/denunciar`: formulario para reportar contenido ofensivo o ilegal visto en una presentación (código o link de la presentación, motivo, descripción y email opcional para la respuesta). Llega al buzón de soporte; el visitante ve "Recibimos tu denuncia. La revisamos en {plazo publicado}". Lo enlazan el footer, el centro de ayuda y la pantalla del participante.

**M13 — Páginas legales.** `/legal/terminos`, `/legal/privacidad` y `/legal/cookies` (y sus URLs localizadas) usan la plantilla de artículo del centro de ayuda, con fecha de última actualización. Su contenido es el de P0.2; esta fase solo las integra al header, al footer y al sitemap, y suma la versión `pt-BR`.

**M14 — Página de preventa (`/preventa`).** La construye el carril de cobro en K2 y existe **desde D-PV (S24, 14-jun-2027), fuera del sitio**: sin indexar (`noindex`), fuera del sitemap y sin links desde el header ni el footer; se comparte por link (P-83, [[Plan maestro - Iteración 4]] y siguientes). Esta fase no la construye: decide su destino y la mantiene coherente con `/planes` hasta retirarla.
- Contenido: qué incluye Completo **hoy** (la grilla vigente, P-70); el precio anual por licencia **con y sin impuestos nacionales** (Res. SIC 4/2025, C-08, A-04), igual que en `/planes`; las condiciones (cobertura, precio fundador, renovación con ajuste por IPC, arrepentimiento y reembolso) y el formulario "Quiero sumarme" (organización, CUIT o DNI, condición frente al IVA, línea, licencias y email), que manda un email al buzón de operación y no crea tablas.
- Cobertura que explica: para un **piloto**, el año prepago empieza cuando termina su acceso de piloto y **nunca antes de que abra la compra en pesos**; si a la fecha límite impresa en la factura no empezó, puede pedir el reembolso completo (P-94). Para una **institución o empresa no piloto**, la cobertura empieza con el pago y, mientras la compra en pesos no abra, se extiende sin cargo para que nunca termine antes (D72).
- Fuera de una ola abierta (D65, D73), la página muestra "La preventa está cerrada. La próxima abre el {fecha}" (o sin fecha, si no hay otra ola prevista), y el formulario sigue abierto como lista de interés.
- Destino: **en R4b se decide si se retira o se integra** al sitio; **a más tardar se retira en D-AC**, y desde ese día `/preventa` redirige (308) a `/planes`.

**M15 — Página de la integración con IA (`/funciones/mcp`).** Usa la plantilla de M4 con las secciones propias de la [[Spec - Integración con IA (MCP)|Fase 11]] (IA5). El texto dice que la integración está **incluida en Completo, con un límite diario de llamadas** (P-167), sin cifra fija en el contenido: el número sale de la grilla de `ai.mcp.calls_per_day` del plan `COMPLETE`. "Quién puede usarlo" dice "Cuentas con Completo (también durante la prueba de 7 días)" y el CTA, sin Completo, es "Ver planes" (lleva a `/planes`); con Completo, "Conectar". Nunca dice "gratis" ni "en todos los planes".

## Patrones de diseño usados

- **Template Method / plantilla de página**: `FeaturePageTemplate` define el orden fijo de secciones; cada página solo aporta contenido. Ninguna landing tiene layout propio.
- **Content as data (CMS headless liviano)**: el contenido de menús, funciones, soluciones y FAQs vive en archivos MDX/JSON versionados en `apps/web/content/{es,en}/…`, validados con zod en el build. Así el contenido pasa por review de PR, sin un CMS externo por ahora. Detrás del puerto `ContentSource` queda previsto un adapter para un CMS (Sanity o Contentful) si marketing necesita editar sin deploy.
- **Composite**: `MegaMenu` → `MegaMenuPanel` → `MegaMenuColumn` → `MegaMenuItem`/`MegaMenuToolCard`, sobre `NavigationMenu` de Radix (accesible).
- **Reutilización**: las demos animadas son `SlideCanvas` en modo `demo` (datos guionados que se repiten en loop), así el marketing muestra el producto real y no capturas que quedan viejas.

## Componentes nuevos para la biblioteca

Todas las animaciones usan los tokens `motion.*` existentes del [[Sistema de diseño y biblioteca de componentes]], el más cercano a lo medido en la referencia (P-169): no hay tokens `motion.marketing.*`. Con reducción de movimiento rige la regla global de `MotionProvider`.

| Componente | Motion | Comportamiento |
|---|---|---|
| `SiteHeader` | Borde inferior y sombra con fade `motion.duration.fast` al scrollear > 8 px | Sticky; CTA según sesión ("Ir a la app" con sesión, P-146); también en `/planes` |
| `MegaMenu` | **Primera apertura**: panel opacity + scale 0,97→1 en `motion.duration.fast` con `motion.ease.panel`; columnas con fade `motion.duration.base` con `motion.ease.decelerate`. **Cambio entre menús abiertos**: el panel no se reanima, solo fade de columnas `motion.duration.base`. **Cierre**: `motion.duration.fast` con `motion.ease.panel`. Sin tokens propios del sitio (P-169) | Clic abre; hover cambia mientras está abierto; Esc, clic afuera o tab fuera cierran; flechas recorren los ítems |
| `MegaMenuToolCard` | Hover: fondo `motion.duration.fast` y pop del ícono 1→1,1 con `motion.ease.bounce` | Ícono en tarjeta + título + bajada |
| `MobileNav` | `Sheet` `motion.duration.base` con `motion.ease.decelerate` | Acordeones; foco atrapado |
| `FeatureHero`, `FeatureIntro`, `FeatureShowcase`, `HowItWorks`, `RelatedFeatures`, `FinalCta` | Entrada al hacer scroll: preset `revealOnScroll` (fade + translateY 16 px en `motion.duration.slow` con `motion.ease.decelerate`), **una sola vez** por sección (IntersectionObserver al 20 %). Nunca arranca en opacity 0 sin JS: el estado de reposo es visible | Contenido por props tipadas |
| `DevicePreview` | Demo en loop; se pausa fuera de pantalla y con reducción de movimiento muestra el estado final estático | Laptop o celular |
| `Carousel` | Desplazamiento entre tarjetas en `motion.duration.chart` con `motion.ease.decelerate` (el token más cercano a los ~850 ms medidos, P-169); flechas con pop 1,1 `motion.ease.bounce` | Botones deshabilitados en los extremos (no hace loop); swipe táctil; teclado ←/→ |
| `Accordion` | Abre con grid-template-rows + opacity en `motion.duration.base` con `motion.ease.decelerate`; chevron rota 180° en `motion.duration.fast` | Varios abiertos a la vez; `aria-expanded`; el contenido es texto SSR (indexable) |
| `SiteFooter` | — | Columnas o acordeones según el ancho; selector de idioma es/en/pt (beta); links a estado, denuncia y legales |
| `HelpSearch` | Resultados con fade `motion.duration.fast` | Búsqueda en el navegador sobre el índice del build; teclado ↑/↓ y Enter; "Sin resultados" con link al buzón de soporte |
| `ArticleLayout` | — | Plantilla de artículo (centro de ayuda y legales): título, fecha de actualización, índice lateral y artículos relacionados |
| `TrialCountdownChip` | — | "Prueba de Completo: te quedan N días"; solo con sesión y prueba en curso |

## Criterios de aceptación

Niveles: U · I · E · NF.

### Header y mega-menú

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F101-01 | Un visitante sin sesión / con sesión | Mira el header | Sin sesión: "Ingresar" y "Empezar gratis". Con sesión: solo "Ir a la app", que lleva a `/app` (P-146) | E | `header.e2e › sesión` |
| F101-02 | El header | Se scrollea más de 8 px | Aparece el borde inferior con fade de `motion.duration.fast` y sigue fijo | E | `header.e2e › sticky` |
| F101-03 | "Producto" | Se hace clic | Abre el panel con las columnas Herramientas y Funciones y exactamente los ítems de `content/es/nav.json`; el botón queda activo con el chevron rotado | E | `megamenu.e2e › producto` |
| F101-04 | La primera apertura | Se mide | Panel: opacity 0→1 y scale 0,97→1 con `motion.duration.fast` (±20 ms) y `motion.ease.panel`; columnas: opacity 0→1 con `motion.duration.base` (±20 ms); ningún valor de duración o curva fuera de los tokens `motion.*` (P-169) | E | `megamenu.motion.e2e › apertura` |
| F101-05 | "Producto" abierto | Hover sobre "Soluciones" | Cambia al panel de Soluciones **sin reanimar el contenedor** (solo fade de columnas con `motion.duration.base`) | E | `megamenu.motion.e2e › cambio` |
| F101-06 | Un menú abierto | Esc, clic afuera o tab fuera del panel | Se cierra en `motion.duration.fast` (±20 ms) y el foco vuelve al botón (con Esc) | E | `megamenu.e2e › cierre` |
| F101-07 | El teclado | Tab hasta "Producto", Enter, y después flechas | Abre y las flechas recorren los ítems en orden; Enter navega | E | `megamenu.a11y.e2e` |
| F101-08 | Un ítem del mega-menú | Se hace clic | Navega a su página y el menú se cierra | E | `megamenu.e2e › navegar` |
| F101-09 | Un ítem en `nav.json` que apunta a un slug inexistente | Corre el build | Falla con el slug faltante (no hay links rotos) | U | `content.spec › links` |
| F101-10 | Ancho < 768 px | Se toca "Menú" | Abre el `Sheet` a pantalla completa con un acordeón por menú y los CTAs fijos abajo; Esc o swipe lo cierran | E (mobile) | `mobile-nav.e2e` |

### Página de función

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F101-11 | Cualquier `/funciones/[slug]` | Se renderiza | Tiene las 9 secciones en el orden de M4 (sin secciones extra ni faltantes) | E | `feature-page.e2e › estructura` |
| F101-12 | El contenido de una función con un campo faltante (por ejemplo, sin `howItWorks` o con menos de 3 pasos) | Corre el build | Falla la validación zod con el campo y el slug | U | `content.spec › schema` |
| F101-13 | El H1 | Se renderiza | Display comprimida, en mayúsculas, con `highlight` en `primary`; es el único H1 | E | `feature-page.e2e › h1` |
| F101-14 | El CTA del hero | Sin sesión / con sesión | Sin sesión: "Empezar gratis con Google" y email (registro y vuelta a `/app`); con sesión: "Ir a la app" (P-146) | E | `feature-page.e2e › cta` |
| F101-15 | La demo del `DevicePreview` | La página está visible | Corre en loop con datos guionados; se pausa cuando sale del viewport; con reducción de movimiento queda en el estado final | E | `device-mockup.e2e` |
| F101-16 | Cada sección | Entra al 20 % del viewport | Se ve con el preset `revealOnScroll` (fade + translateY 16 px en `motion.duration.slow`), una sola vez; **sin JS, la sección es visible** | E | `reveal.e2e`, `reveal.nojs.e2e` |
| F101-17 | Los `FeatureShowcase` | Se renderizan | Alternan la posición de texto y demo (zigzag); en mobile, siempre texto arriba y demo abajo | E | `feature-page.e2e › zigzag` |
| F101-18 | El `Carousel` en la primera tarjeta | Se mira | "Anterior" deshabilitado; "Siguiente" avanza una tarjeta en `motion.duration.chart` (±20 ms) con `motion.ease.decelerate`; en la última, "Siguiente" deshabilitado | E | `carousel.e2e` |
| F101-19 | El carrusel en un celular | Se hace swipe | Avanza o retrocede una tarjeta; el teclado ←/→ también funciona con foco | E (mobile) | `carousel.e2e › swipe` |
| F101-20 | "Ver plantilla" | Se toca | Lleva a `/plantillas/[slug]` | E | `carousel.e2e › link` |
| F101-21 | `RelatedFeatures` en la página de Quiz | Se renderiza | 6 tarjetas que **no** incluyen Quiz | U | `related-features.spec` |
| F101-22 | El FAQ | Se abre una pregunta | Se expande con grid-rows + opacity en `motion.duration.base`, el chevron rota en `motion.duration.fast` y `aria-expanded=true`; se pueden tener varias abiertas | E | `faq.e2e` |
| F101-23 | El FAQ de una página en cada idioma activo (español, inglés y, con `pt-BR` activo, portugués) | Se valida el contenido | Todas las preguntas y respuestas están en el idioma de la página (el detector de idioma del build corre para cada idioma activo) | U | `content.spec › idioma` |
| F101-24 | El FAQ | Se inspecciona el HTML sin JS | Las respuestas están en el HTML (indexables) y hay JSON-LD `FAQPage` con las mismas preguntas | E, U | `seo.e2e › faq` |
| F101-25 | Cada página de función | Corre Lighthouse | SEO ≥ 95, accesibilidad ≥ 90, LCP < 2,5 s y CLS < 0,1 en móvil | NF | `lighthouse-ci › funciones` |
| F101-26 | Las versiones es, en y, con `pt-BR` activo, pt | Se piden | Tienen `hreflang` cruzado (solo idiomas activos) más `x-default` a la versión en español, y `<html lang>` correcto; las URLs están localizadas (`/funciones/quiz`, `/en/features/quiz`, `/pt-br/recursos/quiz`) (I18N-43) | E | `seo.e2e › i18n` |

### Índices y soluciones

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F101-27 | `/funciones` | Se filtra por "Educación" | Muestra solo las funciones con público educación; el filtro queda en la URL (`?publico=educacion`) | E | `features-index.e2e` |
| F101-28 | `/producto` | Se renderiza | Hero, una banda por herramienta disponible y el link a "Todas las funciones" | E | `product-overview.e2e` |
| F101-29 | `/soluciones/clases` | Se renderiza | Usa la misma plantilla que M4, con funciones y plantillas filtradas por el caso "clases" | E | `solution-page.e2e` |
| F101-30 | Sumar una función nueva | Se agrega solo su archivo de contenido es/en | Aparece en el mega-menú, en `/funciones`, en el sitemap y en `RelatedFeatures` de las demás, sin tocar código | I | `content.int › nueva función` |

### Precios, ayuda, estado y legales

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F101-31 | Planes `FREE` y `COMPLETE` en `ON_SALE` y un plan `TEAM_PLUS` en `DRAFT` | Se abre `/planes` | Hay exactamente dos tarjetas (Gratis y Completo) y la tabla comparativa solo tiene esas columnas; poner `TEAM_PLUS` en `ON_SALE` desde la consola lo suma sin deploy | E | `plans-site.e2e › planes como datos` |
| F101-32 | Un visitante desde Argentina | Abre `/planes` | Cada precio en ARS se ve con y sin impuestos nacionales (P-76), también en el HTML sin JS | E | `plans-site.e2e › impuestos` |
| F101-33 | La compra en ARS en `WAITLIST` | Un visitante toca "Avisarme cuando pueda comprar" y deja su email | Queda en la lista de espera con país y moneda ARS y ve "Te avisamos cuando puedas comprar"; un visitante desde otro país queda en la lista de USD (D47) | E | `plans-site.e2e › lista de espera` |
| F101-34 | La compra en ARS pasa a `SELF_SERVE` | Se recarga `/planes` desde Argentina | El botón de Completo dice "Comprar Completo" y lleva al checkout, sin deploy; desde otro país sigue "Avisarme cuando pueda comprar" | E | `plans-site.e2e › apertura` |
| F101-35 | Una cuenta con la prueba de 7 días de Completo y 3 días restantes | Abre `/planes` | Ve el chip "Prueba de Completo: te quedan 3 días"; sin sesión o sin prueba, no aparece | E | `plans-site.e2e › chip de prueba` |
| F101-36 | `/ayuda` en `es-419` | Se busca "código" | Aparecen los artículos que lo mencionan en título o texto, sin llamadas a servicios externos; sin resultados, "No encontramos artículos" con el link al buzón de soporte | E | `help-center.e2e › búsqueda` |
| F101-37 | Un artículo del centro de ayuda sin versión `en` o sin categoría | Corre el build | Falla la validación con el slug y el campo faltante | U | `content.spec › ayuda` |
| F101-38 | `/estado` | Se renderiza | Muestra el estado de la app, las sesiones en vivo, el email y los cobros y los incidentes de los últimos 90 días; responde aunque `api` esté caída | E, NF | `status-page.e2e` |
| F101-39 | `/denunciar` con el código de una presentación y un motivo | Se envía | Llega al buzón de soporte con el código, el motivo y la descripción escapada; el visitante ve "Recibimos tu denuncia"; un segundo envío igual en 1 minuto da 429 `TOO_MANY_ATTEMPTS` | I, E | `content-report.int`, `content-report.e2e` |
| F101-40 | Las páginas legales | Se piden en cada idioma activo | Existen en `es-419`, `en` y, con `pt-BR` activo, en portugués, con fecha de última actualización, enlazadas desde el footer y en el sitemap | E | `legal-pages.e2e` |
| F101-41 | `/preventa` publicada y una ola abierta | Se pide la página y se generan el sitemap y el mega-menú | La respuesta lleva `noindex`; `/preventa` no está en el sitemap ni enlazada desde el header o el footer; el precio anual en ARS se ve con y sin impuestos nacionales, igual que en `/planes` (M14) | E | `presale-page.e2e › sin indexar` |
| F101-42 | `/preventa` con la ola 1 cerrada y la ola 2 prevista para el 14-feb-2028 | Un visitante abre la página y envía "Quiero sumarme" | Ve "La preventa está cerrada. La próxima abre el 14 feb 2028"; el formulario sigue disponible y llega al buzón de operación con los datos escapados; no se crea ninguna fila (D65) | E, I | `presale-page.e2e › ola cerrada` |
| F101-43 | `/preventa` | Se lee la sección de condiciones | Dice que el año de un piloto empieza al terminar su acceso de piloto y nunca antes de que abra la compra en pesos, con reembolso completo a pedido desde la fecha límite si no empezó (P-94), y que la cobertura de un no piloto se extiende sin cargo mientras la compra no abra (D72) | E | `presale-page.e2e › condiciones` |
| F101-44 | La compra en ARS pasa a `SELF_SERVE` (D-AC) y la página no se integró en R4b | Se pide `/preventa` | Redirige con 308 a `/planes`, sin deploy | E | `presale-page.e2e › retiro en D-AC` |


### Sesión, contenido Enterprise, MCP y motion (27-nov)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F101-45 | Una cuenta con sesión / un visitante sin sesión | Abre `/planes` | Ve el `SiteHeader` del sitio (Producto, Soluciones, Recursos, Precios); con sesión, el botón de la derecha es "Ir a la app" y lleva a `/app`; sin sesión, "Ingresar" y "Empezar gratis" (P-146) | E | `plans-site.e2e › header` |
| F101-46 | El contenido de todas las páginas públicas (`nav.json`, funciones, soluciones, ayuda, legales) | Corre el build | Falla si aparece una mención a SSO, SCIM, dominios verificados o grupos, o un badge "Enterprise" con "Contactar ventas"; la página de seguridad solo lista verificación en dos pasos y sesiones abiertas (P-144) | U | `content.spec › sin enterprise` |
| F101-47 | `ai.mcp.calls_per_day` de Completo en 500 en la grilla vigente | Se renderiza `/funciones/mcp` en cada idioma activo | Dice que la integración está incluida en Completo con un límite de 500 llamadas por día; no dice "gratis" ni "en todos los planes"; sin sesión o en Gratis el CTA es "Ver planes" (a `/planes`) y con Completo, "Conectar". Cambiar el valor en la consola cambia la cifra sin deploy (P-167) | E | `mcp-page.e2e › plan` |
| F101-48 | Los componentes del sitio de marketing | Corre el lint de motion | Ninguna duración ni curva literal (200 ms, 850 ms, `cubic-bezier(...)`) fuera de `packages/ui`; solo tokens `motion.*` y presets de `@tribu/ui/motion` (P-169) | U (lint) | `lint › motion marketing` |

## Verificación

- [ ] Comparar en video, lado a lado, la apertura y el cambio del mega-menú de la referencia y de Tribu: la sensación es la misma con los tokens `motion.*` más cercanos (F101-04 y F101-05, P-169).
- [ ] Recorrer una página de función con teclado y con lector de pantalla.
- [ ] Lighthouse CI en verde para todas las páginas de función y de solución.
- [ ] Recorrer `/planes` en ARS con la compra en lista de espera y después abierta (con `OffsetClock` en staging).
- [ ] Apagar `api` en staging y confirmar que `/estado` sigue respondiendo.
- [ ] En la reunión de etiquetado de R4b, registrar en el [[Indice]] si `/preventa` se retira o se integra (M14).
