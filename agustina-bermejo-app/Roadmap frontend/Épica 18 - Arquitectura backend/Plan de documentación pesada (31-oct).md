---
proyecto: agustina-bermejo-app
tipo: diseño
estado: propuesta, a decidir por Gabriel
fecha: 2026-10-31
relacionado: "[[Documentación - diferencias entre las 3 opciones (31-oct)]], [[Propuesta de organización de la documentación (31-oct)]], [[Plan de documentación y manual de usuario (31-oct)]], [[Decisiones del apagado de billing (31-oct)]]"
---

# Plan de documentación pesada (31-oct)

> **Ajuste de alcance de Gabriel (31-oct-2026):** la documentación se ARMA recién después de (1) probar todo (olas de cobertura de casos de uso y verificación de punta a punta) y (2) resolver las épicas académicas pendientes. Primero se itera y mejora la app. Las secciones 0 a 7 son el **Diseño del portal de documentación** (herramienta, publicación, módulos, capturas, carpetas, paquetes, preguntas); la sección 8 agrega las compuertas y el orden global, y manda sobre el calendario de la sección 6.

Análisis solo lectura. Lo marcado "verificado" salió del repo o de búsqueda web el 31-oct-2026; lo marcado "a verificar" no pude confirmarlo con fuente primaria y hay que mirarlo al adoptar.

## 0. Resumen

- **Herramienta recomendada: Astro Starlight** (Node, MIT). Motivo decisivo: MkDocs Material entró en modo mantenimiento (sin features nuevas, soporte garantizado "al menos 12 meses" desde el 5-nov-2025, o sea hasta ~nov-2026), y su sucesor Zensical es joven.
- **Publicación recomendada: dos salidas del mismo build.** (a) Sitio general (técnico + manual completo, con datos demo) en GitHub Pages; (b) el manual empaquetado dentro de la imagen del front de cada instituto en `/ayuda`, de la misma versión que la app, filtrado por módulos en tiempo de ejecución según `GET /public/modules`.
- **Módulos:** una sola fuente con bloques etiquetados (`<Modulo nombre="facturacion">`), un solo build; el filtro se aplica en el navegador según el modo real (OFF/MIRROR/FULL). Build con flags solo para el PDF.
- **Capturas:** Playwright con manifiesto YAML, anotación inyectada en el DOM (recuadro + número), detección de viejas por hash de fuentes de la pantalla + diff de píxeles nocturno.
- **Costo:** infraestructura del portal ~560k de plataforma en 7 paquetes; el contenido del manual por rol (~550k) se suma aparte y espera.

## 1. Comparación de herramientas

Datos verificados por búsqueda web (31-oct-2026): Material for MkDocs en mantenimiento desde nov-2025, última estable hallada 9.7.6 (mar-2026, fuente secundaria); Starlight 0.39.x (changelog 0.39.3 actualiza Pagefind a 1.5; 0.38 se adaptó a Astro 6); Docusaurus 3.10.1 (30-abr-2026, changelog oficial); Zensical (equipo de Material, MIT, lee `mkdocs.yml`, sin paridad total de funciones según reportes de dic-2025, versión 0.0.x entonces). Ninguna es 1.0 salvo Docusaurus y MkDocs; Starlight sigue en 0.x pero con ritmo de releases alto y mantenimiento por el equipo de Astro.

| Criterio | MkDocs Material | Docusaurus 3 | Astro Starlight | Zensical |
|---|---|---|---|---|
| Stack | Python (pip) | Node, React | Node (Astro) | Rust/Python, binario |
| Búsqueda local sin servicio externo | Sí (lunr/propia; idioma `es` soportado) | No nativa: plugin comunitario `@cmfcmf/docusaurus-search-local` (compat con 3.10 a verificar) o Algolia (externo) | Sí, **Pagefind** incluido, índice estático, soporta filtros por metadato y español | Sí, propia (con fuzzy); español a verificar |
| Admoniciones, tabs, imágenes | Admoniciones y tabs nativas (pymdownx) | Admoniciones y tabs nativas (MDX) | Asides y `<Tabs>` nativos (MDX), zoom de imágenes por plugin | Heredadas de Material (paridad parcial) |
| Versionado de docs | `mike` (plugin externo, maduro) | Nativo (`docs:version`), pesado: copia carpetas | No nativo; se resuelve con build por tag en subcarpeta (ver 2.4) | Aún no confirmado |
| Castellano | Sí | Sí (i18n nativo) | Sí (i18n nativo, `lang: es`, UI traducida) | A verificar |
| Etiquetado por módulo en el markdown | Requiere macros (`mkdocs-macros`) | MDX: componente propio | MDX: componente propio + frontmatter | Limitado |
| CI reproducible | `pip install` con lock (poetry/uv) | `npm ci` | `npm ci` | Binario o Docker oficial |
| Encaje con el repo | `.github/scripts` ya tiene Python, pero el front y e2e son Node | Node | Node: mismo `npm ci`, mismo Playwright de `e2e/` | Nuevo |
| Mantenimiento | **En riesgo** (mantenimiento, migración futura a Zensical) | Alto, proyecto de Meta, pesado (React + webpack/rspack) | Bajo-medio, liviano, 0.x con cambios de API entre menores | Alto riesgo por ser 0.0.x |
| Licencia | MIT | MIT | MIT (Astro, Starlight, Pagefind) | MIT |

**Otras relevantes:** VitePress (Vue, búsqueda local MiniSearch, sin versionado nativo; sería buena opción pero introduce Vue en un repo React) y Mintlify/GitBook (SaaS, descartados: pedimos sin servicios externos).

**Recomendación: Starlight.** Razones con datos: (1) Pagefind da búsqueda estática con **filtros por metadato**, que es justo lo que necesitamos para ocultar resultados de módulos apagados; (2) MDX permite el componente `<Modulo>` sin plugins frágiles; (3) Node: reutiliza `npm ci`, la caché de CI y Playwright (`e2e/` ya fija `@playwright/test` 1.55.0) y el repo no gana un segundo ecosistema; (4) evita apostar a una herramienta en mantenimiento. Riesgos: versión 0.x (fijar versión exacta en `package-lock.json` y actualizar por PR de Dependabot revisado) y falta de versionado nativo (se cubre en 2.4). Alternativa de contingencia si Gabriel prefiere Python y acepta el riesgo: MkDocs Material fijado en 9.7.x, sabiendo que hay que migrar a Zensical hacia 2027.

## 2. Publicación

El repo es público (dato del encargo). Hay dos tipos de contenido con distinta sensibilidad:

- **Técnico** (arquitectura, ADR, DER, operación): ya es público al estar en el repo; publicarlo no suma exposición. No debe incluir secretos ni hostnames reales de institutos.
- **Manual de usuario**: son pantallas demo con datos ficticios; no es secreto, pero sí es "producto vendido por módulos" y conviene que cada institute vea solo lo suyo.

### 2.1 Opciones

| Opción | Cómo | Pros | Contras | Costo |
|---|---|---|---|---|
| A. GitHub Pages único | Deploy desde Actions a `gh-pages`/Pages | Gratis en repo público, cero infraestructura, URL estable, preview por PR posible | Todo público; no se puede filtrar por instituto ni poner login; la versión del manual no coincide con la versión desplegada en cada instituto | 0 (nota: los minutos de Actions están agotados según la memoria del 9-oct; el deploy tendría que correr cuando vuelvan los minutos o publicarse desde local) |
| B. Estáticos dentro de la app de cada instituto | El build del portal se copia a la imagen del front (nginx) y se sirve en `/ayuda` | Misma versión que la app, mismo dominio y mismo despliegue, sin hosting nuevo; puede quedar detrás del login | Cada release de la app arrastra el sitio (unos MB); el sitio técnico no tiene por qué ir ahí | Casi 0: disco de la imagen |
| C. Sitio separado por instituto (subdominio) | Un deploy por instituto | Aislamiento | Un deploy más por cliente, dominio, certificados, desincronización con la app | Alto, no recomendado |

**Recomendado: A + B con la misma fuente.** Pages publica el sitio general (técnico + manual completo); la imagen de cada instituto incluye el manual como estático en `/ayuda`.

### 2.2 Acceso (público vs. detrás del login)

- Un sitio estático no sabe de sesiones. Para ponerlo detrás del login hay dos mecanismos: (1) nginx `auth_request` contra un endpoint del backend que valida el JWT (cookie o header; hoy el front guarda token, por lo que habría que pasarlo a cookie `HttpOnly` o servir `/ayuda` desde una ruta del propio SPA); (2) servir los archivos desde el backend en `/api/help/**` con la seguridad existente.
- **Recomendación:** arrancar con `/ayuda` público dentro del dominio del instituto (el contenido es genérico y demo) y dejar el login como mejora opcional (paquete extra ~50-70k). Si Gabriel prefiere privado desde el día 1, el camino más barato es (2).
- Aviso: sin login, un tercero ve qué módulos tiene el instituto si el sitio los lista; con filtro en el navegador basta consultar `/public/modules`, que ya es público por la decisión 7 de [[Decisiones del apagado de billing (31-oct)]], así que no se agrega exposición.

### 2.3 Búsqueda y navegación
Pagefind genera el índice en el build y corre en el navegador sin servidor. Cada página lleva `data-pagefind-filter="modulo:facturacion"` cuando corresponde; el buscador agrega el filtro excluyendo módulos apagados.

### 2.4 Versiones
- **Del manual por instituto:** la versión es la de la app desplegada (el sitio viaja en la imagen). No hace falta selector.
- **Del sitio público:** `/` = develop/última, y `/v1.x/` por tag de release, construido en el workflow de release con `base: '/v1.x/'` y un `versions.json` que alimenta un selector (componente propio de ~40 líneas). Se publican solo las últimas N (propongo 3). Con minutos de Actions agotados, esto se puede disparar desde local con un script.

## 3. Versiones por módulo (sin facturación vs con facturación)

### 3.1 Principio
Los módulos son add-ons y los modos de facturación (`OFF`/`MIRROR`/`FULL`) se cambian **al instante desde la base** (decisión 2). Por eso un manual generado en build quedaría desalineado cuando el admin de plataforma cambie un flag. Entonces: **una sola fuente, un solo build, filtro en ejecución**, y build con flags solo para formatos estáticos (PDF).

### 3.2 Sintaxis propuesta (MDX)
Frontmatter para páginas completas:

```md
---
title: Cargar un pago por transferencia
role: administrativo
module: facturacion
modes: [FULL]
verified: 2026-10-31
verified-commit: 3f2a9c1
---
```

Bloques dentro de una página:

```mdx
Para inscribirse el alumno elige comisión y confirma.

<Modulo nombre="facturacion" modos={['FULL','MIRROR']}>
:::note
Al confirmar se genera la primera cuota y llega un aviso de pago.
:::
</Modulo>

<Modulo nombre="facturacion" modos={['OFF']}>
La inscripción no genera deuda; el pago se gestiona fuera del sistema.
</Modulo>
```

- `Modulo` renderiza el contenido con `data-modulo`/`data-modos`; un script de ~30 líneas lo oculta o muestra según la respuesta de `GET /public/modules` (por defecto, sin respuesta, muestra todo con una insignia "requiere facturación").
- Las páginas con `module:` se marcan con el filtro de Pagefind y el sidebar atenúa las que no aplican.
- Para PDF por instituto: `DOCS_MODULES=facturacion:OFF npm run build:pdf` hace que el componente se resuelva en build (renderiza o no). Un test de build falla si una página enlaza a otra que no existe en esa variante.
- Alineación con la consola de features (Épica 19): los nombres de módulo y los modos del markdown salen de un único archivo `docs/site/modules.json` que el test de CI compara con el enum de módulos del backend (módulo `platform`, hoy inexistente en el código: no hay clases `platform` en `origin/develop`, verificado por `git ls-tree`). Así, agregar un módulo sin documentarlo o documentar uno que no existe rompe el CI.
- `MIRROR` tiene su propio contenido (importación externa, pantallas de espejo); mientras C5d siga bloqueado, esas páginas quedan con `draft: true` y no se publican.

## 4. Pipeline de capturas

### 4.1 Base disponible (verificado)
`e2e/` tiene Playwright 1.55.0, `playwright.config.js` que levanta `SystemTestApplication` (backend con Testcontainers) y el front con `vite preview`, `locale: 'es-AR'`, 2 workers, y `fixtures/accounts.js` con los 5 roles demo (todos `Test1234`). Documentado también en `docs/context/test-users.md`. Hay 3 specs (smoke y un flow).

### 4.2 Diseño
- Directorio `e2e/screenshots/` con un spec por rol y un **manifiesto** `docs/manual/captures.yml`:

```yaml
- id: admin-cargar-pago-01
  role: administrativo
  route: /administrativo/pagos
  steps: [{click: 'getByRole("button",{name:"Registrar pago"})'}]
  highlight:
    - {n: 1, selector: 'getByLabel("Alumno")'}
    - {n: 2, selector: 'getByRole("button",{name:"Confirmar"})'}
  module: facturacion
  source: [frontend/src/features/billing/pages/RegisterPaymentPage.jsx]
```

- **Anotación:** antes de `page.screenshot()` se inyecta con `page.evaluate` un overlay: `outline: 3px solid <color de marca>` sobre el elemento y un círculo numerado posicionado con `getBoundingClientRect()`, en un contenedor con `z-index` máximo y `pointer-events:none`. No usa librerías de imagen; el número del paso del manual coincide con `n`. El texto alternativo se genera del manifiesto.
- **Parámetros fijos para estabilidad:** modo claro (`colorScheme: 'light'` y tema forzado en localStorage), viewport 1280x800 (y una variante móvil 390x844 opcional), `deviceScaleFactor: 2`, animaciones desactivadas (`reducedMotion: 'reduce'` + CSS que anula transiciones y shimmer del sistema Vidrio Líquido), reloj fijo con `page.clock.setFixedTime(...)`, y espera de `networkidle` más selector del elemento.
- **Datos demo estables:** un seed determinista dedicado (`CapturesSeed`, similar a `LocalSeedRunner`) con nombres, montos y fechas fijas, y reloj fijado también en el backend para cuotas/vencimientos. Hoy no pude verificar qué tan determinista es el seed del `SystemTestApplication` (no lo leí); es el primer punto a revisar en el paquete.
- **Salida:** `docs/manual/assets/<rol>/<id>.png` (WebP opcional) más `captures.lock.json` con hash del PNG y hash de las fuentes.

### 4.3 Detección de capturas desactualizadas
1. **Barata, en cada PR:** script que lee `source` de cada captura, calcula el hash git (`git log -1 --format=%H -- <archivos>`) y lo compara con el guardado en `captures.lock.json`; si cambió el código de la pantalla, el check lista "capturas probablemente viejas" (aviso, no falla; falla solo con la etiqueta `docs-required`).
2. **Exacta, nocturna o manual:** regenerar todo y comparar con `pixelmatch` (umbral ~0,5 %); si difiere, abre un PR automático con las imágenes nuevas.
3. Un test falla si algún `.png` referenciado en el markdown no existe o si hay un `.png` sin referencia.

### 4.4 Costo de tiempo
Estimación (a medir en el primer paquete): arranque del stack 1-2 min; ~3-6 s por captura con navegación y anotación; con 2 workers, **150 capturas ≈ 6-10 min**, 300 ≈ 15-20 min. Correrlo en CI en cada PR no se justifica; sí nocturno y manual. Espacio: ~150 KB por PNG a 1280x800 retina; 300 capturas ≈ 40-50 MB en el repo, razón para evaluar WebP y Git LFS (ver preguntas).

## 5. Estructura de carpetas

```
docs/
  README.md                      índice raíz (test: todo doc está en el índice)
  site/                          proyecto Starlight (package.json, astro.config.mjs, modules.json)
    src/content/docs/            se arma por symlink/copia desde las carpetas de abajo
  tecnica/                       a mano
    arquitectura/  adr/  dominio/  operacion/  desarrollo/
  manual/
    alumno/ docente/ preceptor/ administrativo/ director/ plataforma/
    flujos/                      recorridos entre roles
    puesta-en-marcha/
    captures.yml  captures.lock.json
    assets/<rol>/<id>.png
  generated/                     NO se edita a mano; cada archivo con test "verify"
    der/  roles-matrix.md  eventos-notificaciones.md  jobs.md  migraciones.md
  context/                       para agentes (se mantiene)
  billing/  architecture/        existentes
```

**Reglas de nombres:** carpetas y archivos en castellano sin tildes, kebab-case (`cargar-pago-transferencia.md`); un archivo por tarea; ids de captura `<rol>-<tarea>-<NN>`; frontmatter obligatorio `title`, `role` o `area`, `verified`, `verified-commit`; `module` si aplica; assets solo bajo `manual/assets`. (Los identificadores de código nuevo siguen en inglés; el contenido de la documentación va en castellano porque es lo que ve el usuario.) Nota: `docs/context/` conserva sus nombres actuales para no romper los índices de `CLAUDE.md`.

**DER:** la imagen `docs/DDL-v2.png` y `diagrama_entidades.puml` están viejas (V161 vigente). Opciones de generación a evaluar (no verificadas en esta nota): `tbls` (genera markdown + mermaid desde Postgres), SchemaSpy, o un script propio sobre `information_schema` tras aplicar Flyway en Testcontainers. Recomendación: script propio o `tbls` ejecutado contra el Postgres que el test ya levanta, con test que compara el resultado commiteado, igual que `PolicyCatalogTest`.

## 6. Plan de implementación (paquetes ≤120k de plataforma)

| # | Paquete | Contenido | Dep. | Estimación |
|---|---|---|---|---|
| P1 | Esqueleto del sitio y build | Starlight en `docs/site`, tema con marca, i18n `es`, índice desde `docs/` existente (architecture, adr, billing, context), Pagefind, check de enlaces rotos, workflow de build (CI y `npm ci`) | ninguna | **~80k, puede empezar YA** |
| P2 | Publicación general | Deploy a GitHub Pages, selector de versiones por tag, `versions.json` | P1 | ~60k, ya (con la salvedad de minutos de Actions) |
| P3 | Anexos generados | DER, matriz de roles, eventos/notificaciones, jobs, migraciones, cada uno con test "verify" y enganche al sitio | P1 | ~110k, ya (es la ola D2 de la base) |
| P4 | Módulos y filtro | Componente `Modulo`, frontmatter, `modules.json` comparado con el backend, script de filtro con `/public/modules`, filtros Pagefind, build PDF con flags | P1 y definición de módulos de la consola (Épica 19, 1A/1B) | ~90k; la parte técnica ya, la comparación con el enum espera al módulo `platform` |
| P5 | Pipeline de capturas | Manifiesto, anotación, seed determinista de capturas, lock y detección, workflow nocturno/manual, PR automático | e2e existente; pantallas estables | ~120k; infraestructura ya con 2-3 pantallas piloto, el grueso espera |
| P6 | Empaquetado en la app | Copiar el build al nginx de la imagen del front en `/ayuda`, enlace "Ayuda" en el layout, opcional login por `auth_request` | P1, P4 | ~70k (+60k si login) |
| P7 | Guía de operación publicada | Despliegue por instituto, módulos on/off, backups, runbooks (material en Épicas 6 y 17, `docker-compose*.yml`) | P1 | ~90k |
| M1-M6 | Contenido del manual | Un paquete por rol (alumno, docente, preceptor, administrativo, director) + flujos y puesta en marcha | P4, P5 y **cierre del plan de cobertura de casos de uso y pantallas estables** | ~100k cada uno, ~550k total |

**Total infraestructura (P1-P7): ~620k, o ~560k sin el login de `/ayuda` y sin P7 duplicado con la ola base.** Más contenido (M): ~550k. Es consistente con el +300k sobre la media de [[Documentación - diferencias entre las 3 opciones (31-oct)]] para el portal más la parte de manual ya prevista en la media.

**Orden:** P1 → (P2, P3, P7 en paralelo) → P4 → P5 → P6; M1-M6 después, empezando por el rol con pantallas más estables. Respetar máx. 2 agentes con Maven (P3 toca Maven; el resto es Node/markdown) y la regla de valor por PR: P1 ya entrega un sitio navegable y con búsqueda.

**Riesgos:** (1) Starlight 0.x cambia APIs: fijar versión exacta; (2) capturas inestables por animaciones/datos: mitigado en 4.2; (3) minutos de Actions: build y deploy se pueden correr local (`npm run build`) y la regla "CI local antes de PR" aplica igual; (4) peso de PNG en git; (5) manual desalineado con flags: mitigado por filtro en ejecución.

## 7. Preguntas para Gabriel

1. **¿Aceptás una herramienta 0.x (Starlight) o preferís Python (MkDocs Material, en mantenimiento)?** Qué es: el generador del sitio. Importa porque define el stack de docs y el riesgo de migración. Starlight: Node, sin migración forzada, API cambiante. Material: estable hoy, pero soporte garantizado solo hasta ~nov-2026 y migración probable a Zensical. *Recomiendo Starlight.*
2. **¿El manual dentro de cada instituto debe ser privado (detrás del login) o alcanza con público en `/ayuda`?** Importa porque privado exige cambiar cómo se guarda el token (cookie) o servir desde el backend (+60k). Público: el contenido es genérico y demo. *Recomiendo público al inicio, privado como mejora si un cliente lo pide.*
3. **¿Aprobás filtro por módulo en el navegador (un build) en lugar de un sitio distinto por instituto?** Importa porque los flags cambian al instante desde la base: un sitio generado en build quedaría viejo. Un sitio por instituto da aislamiento pero suma deploy por cliente. *Recomiendo filtro en ejecución, build con flags solo para PDF.*
4. **¿El sitio general (técnico + manual completo) puede ser público en GitHub Pages?** Ya lo es el repo, pero el manual con pantallas es producto. Alternativa: publicar solo lo técnico y entregar el manual dentro de la app. *Recomiendo publicar ambos; no hay datos reales.*
5. **¿Cuántas versiones del sitio público se mantienen (propuesta: 3) o solo la última?** Importa porque cada versión suma build y espacio. Con una sola, desaparece el selector (-30k).
6. **¿Las capturas van en git normal (~40-50 MB a 300 capturas), con Git LFS o fuera del repo (artefacto de release)?** Importa porque el peso del clon crece con cada regeneración. *Recomiendo WebP en git normal hasta ~100 MB y reevaluar.*
7. **¿Hacemos P1-P3 ya, antes de que termine la cobertura de casos de uso?** No dependen de pantallas y entregan sitio con búsqueda más DER generado. *Recomiendo sí; el manual (M) espera como ya decidiste.*
8. **¿Idioma de los nombres de archivos de docs?** Propuse castellano sin tildes para docs de usuario (coincide con lo que verá el lector) y mantener inglés en código. Si preferís inglés en rutas, cambian los enlaces pero nada más.

## 8. Compuertas de entrada y orden global (ajuste del 31-oct)

### 8.1 Orden global
1. **Pruebas:** olas de cobertura de casos de uso y verificación de punta a punta.
2. **Épicas académicas pendientes** (las que cambian pantallas o reglas).
3. **Documentación módulo por módulo**, cada uno apenas se estabiliza (no todo al final). Mientras tanto la infraestructura que no depende de pantallas se construye en paralelo, sin rehacer nada.

### 8.2 Paquetes que NO dependen de las compuertas (se pueden hacer ya)
Sin riesgo de rehacer porque no describen pantallas ni comportamiento de usuario que pueda cambiar:

| Paquete | Por qué es seguro ya |
|---|---|
| P1 Esqueleto del sitio y build en CI con la documentación técnica existente | Solo empaqueta lo que ya está en `docs/` |
| P2 Publicación general (Pages, selector de versiones) | Infraestructura |
| P3 Generadores de anexos (DER, roles, eventos, jobs, migraciones) | Se regeneran solos y fallan si quedan viejos: siguen vivos aunque la app cambie |
| ADR faltantes y correcciones de la base D1 | Documentan decisiones ya tomadas |
| P7 Guía de operación | Depende de infraestructura, no de pantallas (revisar tras la consola de features) |
| P4 parte técnica (componente `Modulo`, filtro, PDF con flags) | Mecanismo sin contenido; la comparación con el enum de `platform` espera al módulo |
| P5 parte técnica (manifiesto, anotación, lock, detección) con 2-3 pantallas piloto | Mecanismo; los pilotos se rehacen en un comando |

### 8.3 Paquetes que esperan
P6 (empaquetado en `/ayuda`, esperar a tener manual real que servir), P4 comparación con el enum de módulos (espera al módulo `platform`) y todo el contenido M1-M6 (manual por rol, flujos, puesta en marcha) más las capturas definitivas de P5.

### 8.4 Compuertas medibles para empezar el manual de un módulo
El manual de un módulo X (por ejemplo inscripciones, asistencia, notas, exámenes y finales, facturación) empieza cuando se cumplen **todas**:

| # | Compuerta | Cómo se mide |
|---|---|---|
| G1 | Cobertura de ramas de los casos de uso del módulo >= 80 % | Informe de cobertura del plan de cobertura de casos de uso (por módulo) |
| G2 | Recorrido E2E de cada rol que usa el módulo en verde | Specs de `e2e/` (smoke y flows) del rol, verde en la última corrida completa |
| G3 | Sin páginas `Placeholder` ni funciones sin pantalla en el módulo | Búsqueda de `Placeholder` en `frontend/src/routes`/`features` del módulo = 0; comparación casos de uso del módulo contra pantallas = sin faltantes |
| G4 | Sin épicas académicas pendientes que cambien el módulo | Lista de épicas abiertas (Obsidian) cruzada con el módulo: ninguna toca sus pantallas o reglas |
| G5 | Pantallas congeladas | Sin cambios en los archivos `source` de sus capturas durante 2 semanas (`git log` sobre ellos), o aprobación explícita de Gabriel |
| G6 | Anexos generados del módulo ya publicados | P3 vigente para el módulo (roles, eventos, DER) |
| G7 | Para módulos opcionales: sus flags `OFF/MIRROR/FULL` implementados | Consola de features en `develop`; `MIRROR` queda `draft` mientras C5d siga bloqueado |

Compuertas por paquete de infraestructura:

| Paquete | Empieza cuando |
|---|---|
| P1, P2, P3, ADR, P7 | Ya (sin compuerta) |
| P4 | Ya para el mecanismo; el cruce con el enum de módulos cuando exista `platform` en `develop` |
| P5 | Ya para el mecanismo con pilotos; seed determinista de capturas cuando G2 se cumple para el primer rol |
| P6 | Cuando existe al menos un módulo documentado (M) y el sitio tiene contenido real |
| M (cada módulo) | G1 a G7 de ese módulo |

### 8.5 Efecto en estimaciones
No cambia el total (~620k de infraestructura + ~550k de contenido); cambia cuándo se gasta. Ya: P1+P2+P3+P7 y las partes técnicas de P4/P5 (~430k). Después, módulo por módulo, ~100k de contenido cada uno, lo que además evita rehacer capturas.
