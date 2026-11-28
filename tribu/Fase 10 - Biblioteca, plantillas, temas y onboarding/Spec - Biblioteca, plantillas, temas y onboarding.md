---
proyecto: tribu
tipo: spec técnica
estado: diseño
rama base: develop
---

# Spec — Biblioteca, plantillas, temas y onboarding (Fase 10)

Plan: [[Plan de implementación - Tribu MVP]] · Arquitectura: [[Arquitectura - Monolito modular hexagonal]] · Índice: [[Indice]]

## Depende de

[[Spec - Editor y opción múltiple en vivo]]: presentaciones y slides. Integra, si ya existen:
- el paso "Elige un plan" de la [[Spec - Planes, límites y cobro]];
- "Compartidas conmigo" de la [[Spec - Colaboración y comentarios]].

Si no existen, esos elementos se ocultan.

**Reutiliza** el puerto `BlobStorage` y `POST /api/assets`, que ahora introduce la Fase 2 (R2.8).

## Flujos de usuario

**F10.1 — Marketing con SEO** (`(marketing)`, SSR/SSG).
- **Home** pública: hero, cómo funciona en 3 pasos, tipos de pregunta, plantillas destacadas, testimonios y FAQ.
- **Páginas por función**: `/funciones/quiz`, `/funciones/nube-de-palabras`, `/funciones/votaciones`, `/funciones/preguntas`.
- **Galería pública de plantillas**: `/plantillas` y `/plantillas/[slug]`, con un botón "Usar esta plantilla" que lleva al registro y vuelve.
- **SEO técnico**: `sitemap.xml`, `robots.txt`, metadata y Open Graph por página, JSON-LD (`SoftwareApplication`, `FAQPage`) y `hreflang` es/en.

**F10.2 — Home de la app** (`/app`).
- Saludo y una caja "¿Qué quieres crear?", reservada para la IA (fuera del MVP: hoy abre la galería de plantillas).
- "Empezar de cero" y "Funciones populares" (Nube, Votación, Abierta, Escala, Ranking, Quiz).
- **"Recientes"** (P-156): carrusel con las presentaciones que abriste hace poco (la misma consulta que Recientes, F10-12) y "Ver todas". Si no hay ninguna, la sección no aparece. Una sección de resultados nuevos queda para después.
- "Plantillas populares" en carrusel con "Ver todas".
- La barra superior muestra el plan y el CTA de upgrade (Fase 8).

**F10.3 — Barra lateral.**
- Botón "Nueva presentación" con menú: En vivo, Desde plantilla.
- Inicio, Recientes, Mis presentaciones, Compartidas conmigo.
- Bloque del workspace: Presentaciones del workspace, Plantillas del equipo (★; el plan mínimo sale de `EntitlementPolicy`, Completo al lanzamiento, P-62).
- Plantillas, Ayuda, Papelera.
- Avatar con menú: nombre + badge del plan, Cuenta, Facturación, Workspace, Miembros, Salir.

**F10.4 — Mis presentaciones.**
- Nueva carpeta y buscador.
- Filtro por tipo (En vivo; Encuesta, que se suma más adelante).
- Orden: modificación, creación, nombre, autor.
- Vista de grilla o de lista; por defecto, **grilla ordenada por "Última edición"** (P-155). La lista tiene columnas Nombre, Última edición, Colaboradores y Resultados. La columna "Herramienta" se suma cuando las evaluaciones (Fase 12) aparezcan como tipo propio en la biblioteca (P-164).
- Cada tarjeta tiene miniatura, nombre, "Con resultados" y un menú "…" con: Presentar, Ver resultados, Invitar a colaborar, Compartir con participantes, Renombrar, Mover a…, Duplicar y Eliminar. Eliminar va a la papelera **sin confirmación**, con un `UndoToast` "Deshacer" (P-154), y se restaura dentro de los 30 días. Desde la papelera se puede **eliminar definitivamente** antes, con confirmación y borrado en cascada de los resultados (P-160). Si la carpeta de origen ya no existe, la presentación restaurada vuelve a Mis presentaciones con aviso (P-159).
- Al pie del menú: "Creada hace X por {autor} · Editada hace Y".
- Se puede arrastrar una tarjeta a una carpeta.
- Se permiten **carpetas con el mismo nombre** en el mismo nivel (P-158).
- Las carpetas **no se comparten** en el MVP (P-157): se comparte cada presentación o con el workspace (P-24).

**F10.5 — Plantillas.**
- Modal con pestañas "Plantillas de Tribu" y "Del equipo" (★).
- Categorías: Rompehielos, Capacitación y evaluación, Talleres y lluvia de ideas, Feedback, Planificación, Clases. Cada tarjeta muestra la cantidad de slides.
- "Usar plantilla" crea una copia en Mis presentaciones. Insertar las slides de una plantilla en la presentación actual **no está en el MVP** (P-161): para eso se copian y pegan slides (F2-71).
- Idioma: cada plantilla oficial puede tener variantes por idioma (mismo `translationGroupId`). La galería muestra la variante del idioma del usuario y, al final, las que no tienen versión en su idioma, con la etiqueta del idioma ("Inglés"); nunca dos variantes del mismo grupo (I18N-42, P-57).
- Con la feature `workspace.team_templates` (★) se puede "Guardar como plantilla del equipo".

**F10.6 — Temas.**
- Panel "Temas" del editor: "Mis temas" (Crear ★) y "Temas de Tribu", con 6 temas propios (claro, oscuro y 4 de color) que muestran una miniatura con barras de ejemplo.
- Un tema define fondo, texto, paleta de 6 colores de opción, tipografía de títulos y de cuerpo, y logo.
- Aplicar un tema cambia toda la presentación en vivo (canal del editor).
- **Compartir con el workspace** (P-153; Completo, feature `themes.share_workspace` ★). Quien creó un tema, o un Admin, lo comparte desde su menú "…" con "Compartir con el workspace" y lo retira con "Dejar de compartir". Los temas compartidos aparecen a todos los miembros en una grilla "Del workspace" del panel; los miembros los aplican, pero no los editan. Al dejar de compartir, las presentaciones que ya lo usan lo conservan. El tema por defecto del workspace queda para después.

**F10.7 — Onboarding** (cuentas nuevas, una vez; se puede saltear). Tiene 3 pasos y una barra de progreso.
1. **Uso**: "¿Dónde vas a usar Tribu?" (Institución educativa, Empresa, Sector público, ONG, Soy estudiante, Otro). Le siguen dos preguntas que cambian según la respuesta. Para educación: "¿Qué enseñas?" (Nivel inicial, Primario, Secundario, Terciario/Universitario, Formación profesional, Otro) y "¿Cuál es tu rol?". Para empresas: área (12 opciones) y rol (7 opciones).
2. **Elige un plan** (Fase 8, si existe; si no, se omite). Muestra los planes a la venta de la línea de precios que corresponde según la respuesta del paso 1: al lanzamiento, Gratis y Completo (P-62). El botón de Completo lo decide `PlanPurchasability` ("Avisarme cuando pueda comprar" antes de D-AC, P-79).
3. **"¿Qué quieres hacer primero?"**: Nube, Votación, Quiz o Abierta. Cada opción tiene una **vista previa animada** de "Tu pantalla" y "Pantalla del participante". Botones "Explorar por mi cuenta" o "Crear", que crea la presentación con ese tipo y abre el editor.

Si se llegó desde una invitación (Fase 9), al terminar vuelve a la presentación compartida (`continue` en la URL, validado contra rutas internas).

**F10.8 — Página 404** propia con ilustración, "Esta página no existe", "Volver al inicio" y "Contactar soporte".

**F10.9 — "Mi cuenta" completa** (P-170, P-162, P-163). El contenido de la cuenta lo define la [[Spec - Sesión en vivo y unión por código|Fase 1]], que también dibuja una versión mínima (P1.5). Esta fase dibuja la pantalla completa, que la reemplaza, y suma imagen de perfil, "Reducir movimiento", **Apariencia** ("Según el sistema" por defecto, "Claro" u "Oscuro"; R1.18), **"Cerrar sesión en los demás dispositivos"** (R1.16) y **"Eliminar cuenta"** (R1.17, con el mismo diálogo de la Fase 1).

**F10.10 — Verificación en dos pasos de la cuenta** (P-171, P-172). Cualquier usuario la activa desde "Mi cuenta > Seguridad" con una app de autenticación (TOTP) y 10 códigos de recuperación de un solo uso. Una vez activa, se pide el código en cada ingreso, con contraseña, Google o Microsoft, salvo en un dispositivo recordado por 30 días. El Admin de un workspace Completo puede exigirla a sus miembros (lo define la [[Spec - Colaboración y comentarios|Fase 9]], `security.require_2fa`); esta fase define la activación individual, el ingreso con código, los códigos de recuperación y la desactivación. Las passkeys quedan fuera del MVP (P-172).

### Pantallas en detalle

Relevamiento del 27-nov sobre la referencia, traducido a Tribu: comportamiento y estructura de la referencia, con tokens y componentes del [[Sistema de diseño y biblioteca de componentes]] y textos propios. Las medidas son proporciones de referencia para un escritorio de 1440–1600 px, no valores a copiar. Los "componentes nuevos" se piden al DS en la última subsección.

#### Shell de la app (`AppShell`)

**Mapa de zonas** (todas las rutas `/app/*` salvo el editor y la vista de presentación):
- **Arriba, ancho completo**: franja de plan (`PlanBanner`, ver la [[Spec - Planes, límites y cobro#Pantallas en detalle|Fase 8]]) solo cuando hay algo que avisar (prueba, pago vencido, beneficio por vencer). Si no, no ocupa espacio.
- **Izquierda**: barra lateral fija de 264 px con scroll propio. De arriba a abajo: logo (lleva a `/app`), botón "Nueva presentación", navegación principal (Inicio, Recientes, Mis presentaciones, Compartidas conmigo), rótulo con el nombre del workspace y su bloque (Presentaciones del workspace, Plantillas del equipo ★), y al pie los secundarios (Plantillas, Ayuda, Papelera).
- **Arriba del contenido** (barra de 72 px): buscador global a la izquierda (hasta 480 px); a la derecha, chip del plan con el CTA de upgrade, campana de notificaciones ([[Spec - Notificaciones]]) y avatar de 40 px.
- **Centro**: contenido con margen lateral de 32 px y ancho máximo de 1200 px.
- **Responsive**: < 1024 px la barra lateral se colapsa a un riel de íconos de 72 px con `Tooltip`; < 768 px desaparece y se abre como cajón desde la izquierda con un botón de menú en la barra superior; el buscador se reduce a un `IconButton` que lo expande a todo el ancho.

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Logo | Barra lateral, arriba | `Button` ghost con imagen | normal, hover, focus | Clic | Va a `/app` | — |
| "Nueva presentación" | Barra lateral, bajo el logo | `Button` primary md con ícono "+" | normal, hover, focus, cargando (al crear) | Clic | Abre el menú "Nueva presentación" | — |
| Ítem de navegación (Inicio, Recientes, Mis presentaciones, Compartidas conmigo, Presentaciones del workspace, Plantillas del equipo) | Barra lateral | componente nuevo: `SidebarNav` | normal, hover (fondo `surface-sunken`, `fast`), focus, seleccionado (barra vertical de 2×16 px en `primary` a la izquierda, texto en negrita, `aria-current="page"`) | Clic | Navega a `/app`, `/app/recents`, `/app/library`, `/app/shared`, `/app/workspace`, `/app/team-templates` | — |
| Estrella de "Plantillas del equipo" | A la derecha del ítem | `Badge` `PaidFeatureBadge` | visible solo sin la feature | — | Texto accesible "Función paga: {plan}" | — |
| Plantillas | Barra lateral, pie | `SidebarNav` (ítem secundario, sin ícono) | normal, hover, focus | Clic | Abre la galería de plantillas (modal) sobre la página actual | — |
| Ayuda | Barra lateral, pie | `SidebarNav` | normal, hover, focus | Clic | Abre el centro de ayuda en una pestaña nueva | — |
| Papelera | Barra lateral, pie | `SidebarNav` | normal, hover, focus, seleccionado | Clic | Va a `/app/trash` | — |
| Buscador global | Barra superior, izquierda | `Input` (variante búsqueda: lupa a la izquierda, "×" para limpiar) | normal, hover, focus (fondo `surface` + borde 2 px), cargando (spinner en lugar de la lupa) | Escribir | Resultados en un `Popover` debajo, agrupados en Presentaciones, Compartidas y Plantillas (F10-55) | `/` enfoca el buscador |
| Chip del plan | Barra superior, derecha | `Badge` (plan) + `Button` secondary sm | normal, hover, focus | Clic en el botón | Va a `/planes` | — |
| Campana | Barra superior, derecha | `IconButton` filled con punto de no leídas | normal, hover, focus, seleccionado (panel abierto) | Clic | Panel de notificaciones (Notificaciones) | — |
| Avatar | Barra superior, extremo derecho | `Avatar` dentro de `IconButton` | normal, hover, focus, seleccionado | Clic | Abre el menú del avatar | — |
| Botón de menú | Barra superior, izquierda (< 768 px) | `IconButton` ghost | normal, focus | Clic | Abre el cajón de navegación; se cierra al navegar, con Esc o tocando afuera | — |

**Estados de la pantalla**: cargando la sesión del usuario → `Skeleton` en la barra lateral y la superior; error al cargar el perfil → página de error "No pudimos cargar tu cuenta" con "Reintentar"; sin sesión → redirige al login con `continue`.

#### Menú "Nueva presentación"

**Mapa de zonas**: `Menu` anclado debajo del botón, alineado a la izquierda, de 280 px. Dos ítems de 40 px con ícono y una línea de descripción.

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| "En vivo" + "Preguntas, quizzes y votaciones en vivo" | Primer ítem | `Menu` item | normal, hover, focus, cargando | Clic o Enter | Crea la presentación "Sin título" en la carpeta actual (o en la raíz) y abre el editor, sin paso intermedio | ↑/↓ y Enter |
| "Desde plantilla" + "Empieza con una plantilla lista" | Segundo ítem | `Menu` item | normal, hover, focus | Clic o Enter | Abre la galería de plantillas | ↑/↓ y Enter |

**Estados**: error al crear → `Toast` de error "No pudimos crear la presentación. Intenta de nuevo"; el menú se cierra y el botón vuelve a normal.

#### Menú del avatar

**Mapa de zonas**: `Menu` anclado debajo del avatar, alineado a la derecha, de 280 px. Arriba, nombre + `Badge` del plan y el email en `fg-muted`; debajo, la tarjeta de upgrade (Fase 8, F8-61) cuando el plan no es el más alto a la venta; después, los ítems con separador antes de "Salir".

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Cuenta | Ítem 1 | `Menu` item | normal, hover, focus | Clic | Va a `/app/settings/account` ("Mi cuenta") | ↑/↓ y Enter |
| Facturación | Ítem 2 | `Menu` item | normal, hover, focus; oculto sin permiso de facturación | Clic | Va a `/app/settings/billing` | ↑/↓ y Enter |
| Workspace | Ítem 3 | `Menu` item | ídem; solo Admin | Clic | Ajustes del workspace (Fase 9) | ↑/↓ y Enter |
| Miembros | Ítem 4 | `Menu` item | ídem; solo Admin | Clic | Miembros del workspace (Fase 9) | ↑/↓ y Enter |
| Salir | Último, tras un separador | `Menu` item destructivo (texto `danger`) | normal, hover, focus | Clic | Cierra la sesión y va al login | ↑/↓ y Enter |

Se cierra con Esc, clic afuera o al elegir, y el foco vuelve al avatar (DS-09).

#### Home (`/app`)

**Mapa de zonas** (columna centrada de hasta 900 px):
1. Saludo "Hola, {nombre}" en `font-display` 32 px, centrado.
2. Caja "¿Qué quieres crear?" (`Textarea` de 2 líneas, `radius-md`, fondo `surface-sunken`) con botón de enviar circular de 32 px abajo a la derecha. Mientras la IA esté fuera del MVP, tocarla abre la galería de plantillas (F10.2).
3. "Empezar de cero": fila de botones secundarios con ícono (una por tipo de presentación; hoy solo "En vivo").
4. "Recientes" (P-156): `Carousel` de `PresentationCard` (hasta 20, la más reciente primero) con flechas y "Ver todas" a la derecha del título. No aparece si no abriste ninguna.
5. "Funciones populares": grilla de 6 tiles de 160×200 px con ilustración propia (Nube, Votación, Abierta, Escala, Ranking, Quiz) sobre fondo `surface-sunken`.
6. "Plantillas populares": carrusel de `TemplateCard` con flechas a la derecha del título y "Ver todas".
- **Responsive**: < 768 px los tiles pasan a 2 columnas y el carrusel se desplaza con el dedo (sin flechas).

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Caja "¿Qué quieres crear?" | Zona 2 | `Textarea` | normal, hover, focus | Foco o clic | Abre la galería de plantillas (sin IA en el MVP) | — |
| Botón "En vivo" | Zona 3 | `Button` secondary con ícono | normal, hover, focus, cargando | Clic | Crea "Sin título" y abre el editor | — |
| Tarjeta de "Recientes" | Zona 4 | `PresentationCard` | normal, hover, focus, cargando (`Skeleton`) | Clic | Abre el editor (o la vista, según el rol) | Enter |
| "Ver todas" (Recientes) | Zona 4, junto a las flechas | `Button` ghost sm | normal, hover, focus | Clic | Va a `/app/recents` | — |
| Tile de función | Zona 5 | `Button` ghost (tile) con ilustración | normal, hover (elevación de sombra `fast`), focus, cargando | Clic | Crea una presentación con una slide de ese tipo y abre el editor (F10-09) | Tab y Enter |
| Flechas de los carruseles | Zonas 4 y 6, a la derecha del título | `IconButton` filled 32 px | normal, hover, focus, disabled (al inicio o al final) | Clic | Desplaza una página de tarjetas | ←/→ con el foco en el carrusel |
| "Ver todas" (plantillas) | Zona 6, junto a las flechas | `Button` ghost sm | normal, hover, focus | Clic | Abre la galería de plantillas | — |
| `TemplateCard` | Zona 6 | `TemplateCard` | normal, hover (borde 2 px `primary` + botón "Vista previa"), focus, cargando (`Skeleton`) | Clic | Abre la galería en la vista previa de esa plantilla | Enter |

**Estados**: cargando → `Skeleton` de tiles y tarjetas; sin recientes → la sección "Recientes" no aparece; error al cargar recientes o plantillas → esa sección se oculta y queda el resto de la home; sin plantillas en el idioma → se muestran las de otro idioma con etiqueta (P-57).

#### Tarjeta de presentación y menú "…"

**Mapa de zonas** (`PresentationCard`, igual en Recientes, Mis presentaciones, Compartidas y Workspace): miniatura 16:9 con `SlideCanvas` de la primera slide y `radius-md`; abajo, una fila con ícono del tipo, nombre truncado a una línea y botón "…" de 24 px; debajo, la marca "Con resultados" cuando hay respuestas (F10-57). Sobre la miniatura, arriba a la derecha, el ícono de compartida con la cantidad de personas, visible con hover o foco.

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Tarjeta | — | `PresentationCard` | normal, hover (borde 2 px `primary` en la miniatura, `fast`), focus (anillo de foco), cargando (`Skeleton` miniatura), seleccionado (borde `primary` + check) | Clic | Abre el editor (o la vista, según el rol de la Fase 9) | Enter |
| "Con resultados" | Bajo el nombre | `Button` ghost sm con ícono | normal, hover, focus | Clic | Abre Resultados (Fase 7) | — |
| "…" | Fila inferior, derecha | `IconButton` ghost, `aria-label` "Más acciones para {nombre}" | normal, hover, focus, seleccionado (menú abierto) | Clic | Abre el menú "…" | Mayús+F10 o tecla de menú con la tarjeta enfocada |

**Menú "…"** (`Menu` de 280 px; se abre hacia arriba si no hay lugar abajo). Grupos separados por divisores, solo con las acciones que la matriz de la F9.4 permite (F10-19):

| Grupo | Ítem | Resultado esperado |
|---|---|---|
| Presentar | Presentar | Abre la vista de presentación (Fase 3) |
| | Ver resultados | Abre Resultados (Fase 7) |
| Compartir | Invitar a colaborar | Diálogo de colaboración (Fase 9) |
| | Compartir con participantes | Diálogo de compartir con la audiencia (Fases 1 y 9) |
| Organizar | Renombrar | Diálogo con el nombre seleccionado |
| | Mover a… | Diálogo "Mover a…" |
| | Duplicar | Copia "{nombre} (copia)" en la misma carpeta, con `Toast` "Presentación duplicada" (F10-20) |
| Eliminar | Eliminar (texto `danger`) | Va a la papelera sin confirmación (P-154) con `UndoToast` "Se movió a la papelera" y "Deshacer" (5 s); "Deshacer" la devuelve a su carpeta y a su lugar (F10-21, F10-106) |
| Pie | Avatar + "Creada hace X por {autor} · Editada hace Y" | No se puede elegir; `fg-muted` 12 px |

#### Mis presentaciones (`/app/library`) y carpeta (`/app/library/folders/{id}`)

**Mapa de zonas**:
- **Arriba**: título "Mis presentaciones" en `font-display` 28 px. Dentro de una carpeta, el título es una ruta "Mis presentaciones / {carpeta} / {subcarpeta}" donde cada tramo anterior es un link en `fg-muted`.
- **Fila de acciones** (debajo del título): a la izquierda, "Nueva carpeta" (y, dentro de una carpeta, también "Nueva presentación"); a la derecha, el buscador local de 288 px.
- **Barra de vista**: a la izquierda, "Tipo" y, en grilla, "Ordenar por"; a la derecha, el selector grilla / lista.
- **Contenido**: primero las carpetas, después las presentaciones. Grilla de 3 columnas (gap 32 px horizontal, 48 px vertical) o tabla de filas de 64 px.
- **Pie**: barra de selección múltiple, cuando hay algo seleccionado.
- **Estado en la URL**: búsqueda, tipo y orden viven en `?q=`, `?type=` y `?sort=`; recargar o compartir el link mantiene la vista. La vista (grilla o lista) y el orden se recuerdan por usuario (F10-14, F10-15). Por defecto: grilla, ordenada por "Última edición" descendente.
- **Responsive**: grilla de 3 columnas ≥ 1024 px, 2 entre 640 y 1023 y 1 debajo; en < 768 px la lista oculta Colaboradores y Resultados, y el checkbox y el "…" se ven siempre (sin hover).

**Columnas de la lista** (`DataTable`): checkbox (48 px) · Nombre (con ícono de tipo o de carpeta) · Última edición (relativa hasta 7 días, después fecha absoluta en el formato de la región, P-57) · Colaboradores (`AvatarStack`) · Resultados ("Con resultados" o vacío) · "…" (48 px). Ordenan Nombre, Última edición y Autor (desde el menú "Ordenar por" en grilla). La columna "Herramienta" (En vivo, Evaluación) se suma entre Nombre y Última edición cuando las evaluaciones sean un tipo propio en la biblioteca (P-164); hasta entonces diría lo mismo en todas las filas.

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| "Nueva carpeta" | Fila de acciones, izquierda | `Button` secondary con ícono | normal, hover, focus, disabled (dentro de una carpeta de nivel 3, con `Tooltip` "Llegaste al máximo de 3 niveles de carpetas") | Clic | Abre el diálogo "Nueva carpeta" | — |
| "Nueva presentación" (en carpeta) | Fila de acciones, izquierda | `Button` secondary con ícono | normal, hover, focus, cargando | Clic | Crea "Sin título" dentro de la carpeta y abre el editor | — |
| Buscador local "Buscar en mis presentaciones" | Fila de acciones, derecha | `Input` (variante búsqueda) | normal, hover, focus, cargando | Escribir | Filtra en vivo (debounce 300 ms) por nombre de presentación, carpeta y texto de slides, en todas las carpetas (F10-13); sincroniza `?q=` | `/` lo enfoca; Esc lo limpia |
| "Tipo" | Barra de vista | `Button` secondary + `Menu` con ítems de radio (Todos, En vivo) | normal, hover, focus, seleccionado (con filtro activo: "Tipo: En vivo" y borde `primary`) | Elegir | Filtra y sincroniza `?type=`; "Todos" lo quita | ↑/↓ y Enter |
| "Ordenar por" (solo grilla) | Barra de vista | `Select` (Última edición, Creación, Nombre, Autor) | normal, hover, focus, seleccionado | Elegir | Reordena y se recuerda (F10-14) | ↑/↓ y Enter |
| Encabezado ordenable (lista) | Fila de encabezado | `DataTable` header | normal, hover, focus, seleccionado (flecha ↑/↓ y `aria-sort`) | Clic | Ordena por esa columna; un segundo clic invierte el sentido | Enter o Space |
| Selector grilla / lista | Barra de vista, derecha | `SegmentedTabs` de 2 íconos con `Tooltip` "Grilla" y "Lista" | normal, hover, focus, seleccionado | Clic | Cambia la vista con crossfade (F10-47) | ←/→ |
| Checkbox de fila | Columna 1 (lista) o esquina de la tarjeta (grilla) | componente nuevo: `Checkbox` | oculto, visible con hover o foco de la fila, marcado (fila con fondo `primary` suave), disabled (sin permiso de mover ni eliminar) | Clic | Agrega o quita la fila de la selección | Space con la fila enfocada |
| Checkbox del encabezado | Encabezado de la lista | `Checkbox` tri-estado | vacío, indeterminado, marcado | Clic | Selecciona o deselecciona todas las cargadas | Space |
| Fila de carpeta | Contenido, antes que las presentaciones | `DataTable` row / tarjeta de carpeta | normal, hover, focus, destino de arrastre (borde `primary` punteado) | Clic | Entra a la carpeta | Enter |
| "…" de carpeta | Fila de carpeta | `IconButton` + `Menu` (Renombrar, Mover a…, Eliminar en `danger`; sin "Compartir", P-157) | normal, hover, focus | Elegir | Eliminar una carpeta con contenido → 409 `FOLDER_NOT_EMPTY` y `Toast` "Vacía la carpeta antes de borrarla" (F10-53) | ↑/↓ y Enter |
| Arrastrar una tarjeta o fila | Contenido | dnd-kit sobre `PresentationCard` | arrastrando (sombra `shadow-pop`), destino válido, destino inválido | Soltar sobre una carpeta | Se mueve (F10-16) con `Toast` "Se movió a {carpeta}" | — (con teclado se usa "Mover a…") |
| Scroll al final | Contenido | `Skeleton` de 3 filas o tarjetas | cargando | Llegar al final | Carga la página siguiente (50 ítems) | — |

**Estados de la pantalla**:
- Cargando → `Skeleton` de tarjetas o filas (F10-46).
- Vacía (sin nada en la raíz) → `EmptyState`: "Todavía no tienes presentaciones" / "Crea la primera o empieza con una plantilla." + botones "Nueva presentación" y "Ver plantillas".
- Carpeta vacía → `EmptyState`: "Esta carpeta está vacía" / "Arrastra una presentación hasta acá o crea una nueva." + "Nueva presentación".
- Búsqueda sin resultados → se ocultan "Nueva carpeta", "Tipo" y la lista; `EmptyState`: "No encontramos nada con «{texto}»" / "Busca por el nombre de una presentación, de una carpeta o por el texto de una pregunta." + "Limpiar búsqueda".
- Error → `EmptyState` de error: "No pudimos cargar tus presentaciones" + "Reintentar".
- Sin permiso (carpeta de otro workspace o borrada) → 404 propio de la app: "Esta carpeta no existe o no tienes acceso" + "Ir a Mis presentaciones".
- Límite del plan: no aplica a la biblioteca.

#### Barra de selección múltiple

**Mapa de zonas**: barra fija al pie del área de contenido (no tapa la barra lateral), alto 72 px, fondo `surface`, borde superior `border`. Izquierda: checkbox indeterminado "Deseleccionar todo" + "{N} seleccionadas". Derecha: "Eliminar" (destructive) y "Mover a carpeta" (primary). Entra con `slideIn` desde abajo (`base`) y sale con fade `fast`. Vale en lista y en grilla.

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| "Deseleccionar todo" | Izquierda | `Checkbox` indeterminado | normal, focus | Clic | Vacía la selección y la barra se va | Esc |
| Contador | Izquierda | Texto `role=status` | — | — | "1 seleccionada" / "{N} seleccionadas", anunciado al cambiar | — |
| "Eliminar" | Derecha | `Button` destructive | normal, hover, focus, cargando, disabled (si ninguna se puede eliminar) | Clic | Sin confirmación (P-154), mueve a la papelera las que se puedan; `UndoToast` de 15 s (P-176) "{N} se movieron a la papelera" con "Deshacer", que las restaura todas; las que fallan se informan por nombre (F10-58) | — |
| "Mover a carpeta" | Derecha | `Button` primary | normal, hover, focus, cargando, disabled | Clic | Abre "Mover a…" para los {N} ítems | — |

#### Diálogos "Nueva carpeta" y "Renombrar"

**Mapa de zonas**: `Dialog` de 560 px. Título ("Nueva carpeta" o "Renombrar"), un `Input` con `CharCounterRing` (80 para carpetas, el máximo de la Fase 2 para presentaciones) con foco automático y, al pie, "Cancelar" (ghost) y la acción principal ("Crear carpeta" o "Guardar").

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Nombre | Cuerpo | `Input` + `CharCounterRing` | normal, focus, error, límite | Escribir | Al renombrar viene precargado y seleccionado | — |
| "Crear carpeta" / "Guardar" | Pie, derecha | `Button` primary | normal, hover, focus, disabled (vacío o solo espacios; al renombrar, sin cambios), cargando | Clic | Guarda, cierra y muestra `Toast` "Carpeta «{nombre}» creada" o "Nombre actualizado"; la carpeta nueva aparece primera | Enter |
| "Cancelar" | Pie | `Button` ghost | normal, hover, focus | Clic | Cierra sin guardar | Esc |

**Nombres repetidos** (P-158): se permiten dos carpetas con el mismo nombre en el mismo nivel; no hay error de duplicado. En "Mover a…" se distinguen por su posición en el árbol.

**Estados**: error del servidor → el diálogo queda abierto con el error debajo del campo (`aria-describedby`); profundidad máxima → 409 `FOLDER_DEPTH` "No puedes crear más de 3 niveles de carpetas".

#### Diálogo "Mover a…"

**Mapa de zonas**: `Dialog` de 640 px. Título `Mover «{nombre}»` (o "Mover {N} elementos"). Cuerpo: árbol de carpetas con scroll propio de hasta 360 px; la raíz "Mis presentaciones" arriba, las subcarpetas indentadas 24 px por nivel con chevron para expandir. La ubicación actual lleva el chip "Ubicación actual". Pie: "Cancelar" y "Mover".

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Fila de carpeta | Árbol | componente nuevo: `FolderTree` | normal, hover, focus, seleccionado (fondo `primary` suave), disabled (la carpeta que se mueve y sus descendientes, F10-18; destinos que superarían 3 niveles, F10-17), expandido o colapsado | Clic | La marca como destino | ↑/↓ para moverse, →/← para expandir o colapsar, Enter para elegir |
| "Mover" | Pie, derecha | `Button` primary | disabled (sin destino o igual a la ubicación actual), normal, hover, focus, cargando | Clic | Mueve y cierra. Un solo ítem: `Toast` "Se movió a {carpeta}". Varios desde la barra de selección (P-176): `UndoToast` de 15 s "Se movieron {N} a {carpeta}" con "Deshacer", que devuelve cada uno a su carpeta de origen | Enter con un destino elegido |
| "Cancelar" | Pie | `Button` ghost | normal, hover, focus | Clic | Cierra | Esc |

**Estados**: cargando el árbol → `Skeleton` de 4 filas; sin carpetas → solo la raíz y el texto "Todavía no tienes carpetas"; error → "No pudimos cargar tus carpetas" + "Reintentar".

#### Recientes, Compartidas conmigo y Presentaciones del workspace

**Mapa de zonas**: título en `font-display` 28 px con una línea de subtítulo en `fg-muted`; a la derecha, el selector grilla / lista; sin "Nueva carpeta", sin filtro y sin selección múltiple. Mismas tarjetas y filas que Mis presentaciones.

| Pantalla | Subtítulo | Contenido | Vacía |
|---|---|---|---|
| Recientes (`/app/recents`) | "Las últimas 20 que abriste" | F10-12 | "Todavía no abriste ninguna presentación" / "Las que abras van a aparecer acá." |
| Compartidas conmigo (`/app/shared`) | "Presentaciones en las que te invitaron a colaborar" | F9-45, con el rol y el dueño en cada fila | "Nadie compartió nada contigo todavía" / "Cuando alguien te invite a una presentación, la vas a ver acá." |
| Presentaciones del workspace (`/app/workspace`) | "Compartidas con todo {workspace}" | F10-56 (P-24) | "Nadie compartió presentaciones con el workspace" / "Usa «Compartir con el workspace» para que tu equipo las vea." |

**Estados comunes**: cargando → `Skeleton`; error → "No pudimos cargar esta lista" + "Reintentar".

#### Papelera (`/app/trash`)

**Mapa de zonas**: título "Papelera" + subtítulo "Lo que elimines se borra definitivamente a los 30 días". Lista (`DataTable`) con Nombre, "Eliminada" (relativa) y "Se borra el {fecha}"; a la derecha de cada fila, "Restaurar" y un "…" con "Eliminar definitivamente" (P-160). Sin buscador ni "Vaciar papelera".

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| "Restaurar" | Fila, derecha | `Button` secondary sm | normal, hover, focus, cargando, disabled (sin permiso: solo el dueño, F10-51) | Clic | Vuelve a su carpeta con slides, resultados y colaboradores (F10-22); sale de la lista con `Toast` "«{nombre}» se restauró". Si su carpeta ya no existe, vuelve a la raíz con `Toast` "Restaurada en Mis presentaciones porque su carpeta ya no existe" (P-159) | — |
| "…" de la fila | Fila, extremo derecho | `IconButton` ghost + `Menu` ("Eliminar definitivamente" en `danger`) | normal, hover, focus; oculto sin permiso (solo el dueño) | Elegir | Abre el `ConfirmDialog` "Eliminar para siempre" | ↑/↓ y Enter |
| `ConfirmDialog` "¿Eliminar «{nombre}» para siempre?" | Modal de 480 px | `ConfirmDialog` (un paso) | normal, cargando | "Eliminar para siempre" (destructive) o "Cancelar" | Texto: "Se borran sus slides y todos sus resultados, también las respuestas de los participantes. No se puede deshacer." Al confirmar, la fila sale con `Toast` "«{nombre}» se eliminó para siempre" (P-160, F10-112) | Esc cancela |

**Estados**: vacía → `EmptyState` "La papelera está vacía" / "Lo que elimines queda acá 30 días antes de borrarse."; cargando → `Skeleton`; error → "No pudimos cargar la papelera" + "Reintentar"; restaurar una ya purgada → 404 y `Toast` "Esta presentación ya se borró definitivamente" (F10-52); eliminar definitivamente una presentación con evaluaciones dentro de la retención → 409 `ASSESSMENT_RETENTION_ACTIVE` y el diálogo muestra "Esta presentación tiene evaluaciones que se deben conservar hasta el {fecha}" (R12.17).

#### Plantillas del equipo (`/app/team-templates`)

**Mapa de zonas**: con la feature `workspace.team_templates`, grilla de `TemplateCard` como la galería, con "…" (Renombrar, Quitar de las plantillas del equipo) para quien la creó o un Admin. Sin la feature, el patrón de página de upsell de la Fase 8 (`UpsellContent`): ilustración propia a la izquierda; a la derecha, la estrella con el plan mínimo, el título "Crea plantillas para todo tu equipo", tres beneficios con ícono ("Tu contenido y tu marca, listos para reusar", "Todo el equipo usa la misma base", "Ahorra tiempo en cada presentación nueva") y "Ver planes".

**Estados**: vacía con la feature → `EmptyState` "Todavía no hay plantillas del equipo" / "Abre una presentación y elige «Guardar como plantilla del equipo»."; cargando → `Skeleton`; límite del plan → `UpsellContent` montado en `page` (P-177).

#### Galería de plantillas (`TemplatesModal`)

**Mapa de zonas**: `Dialog` de 1080×640 px (pantalla completa en < 768 px) con botón cerrar de 40 px arriba a la derecha.
- **Arriba**: `SegmentedTabs` "Plantillas de Tribu" / "Del equipo" (con la estrella si falta la feature).
- **Debajo**: fila de chips de categoría (Rompehielos, Capacitación y evaluación, Talleres y lluvia de ideas, Feedback, Planificación, Clases) y "Más categorías", que despliega el resto en el lugar y pasa a "Menos categorías" (F10-60). La primera categoría viene elegida.
- **Centro**: grilla de 3 columnas de `TemplateCard` (miniatura, título, "{N} slides" y, si no está en tu idioma, la etiqueta del idioma; P-57), con scroll propio.
- **Vista previa** (reemplaza la grilla dentro del mismo diálogo): a la izquierda (40 %), "← Volver", "{N} slides", título, descripción con hasta 3 viñetas de uso y "Usar plantilla"; a la derecha (60 %), todas las slides renderizadas con `SlideCanvas` en una columna con scroll.
- **Responsive**: < 768 px, grilla de 1 columna; en la vista previa, las slides van debajo del texto y "Usar plantilla" queda fijo al pie.

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Pestañas | Arriba | `SegmentedTabs` | normal, hover, focus, seleccionado | Clic | Cambia de pestaña; "Del equipo" sin la feature muestra el `UpsellContent` | ←/→ |
| Chip de categoría | Fila de chips | `Chip.Group` sobre la primitiva `OptionGroup` (P-177; un solo tab stop, ←/→ entre chips) | normal (borde `border`), hover (borde `primary`), focus, seleccionado (fondo `primary` suave + borde `primary`) | Clic | Filtra la grilla (F10-25) | ←/→ dentro del grupo (`role=radiogroup`) |
| "Más categorías" / "Menos categorías" | Al final de la fila | `Button` ghost sm | normal, hover, focus | Clic | Despliega o pliega las categorías restantes | Enter |
| `TemplateCard` | Grilla | `TemplateCard` | normal, hover (borde 2 px `primary` + botón "Vista previa" centrado en la miniatura), focus, cargando (`Skeleton`) | Clic | Abre la vista previa | Enter |
| "← Volver" | Vista previa, arriba a la izquierda | `Button` ghost sm | normal, hover, focus | Clic | Vuelve a la grilla con la misma categoría y el mismo scroll | — |
| "Usar plantilla" | Vista previa, izquierda | `Button` primary lg | normal, hover, focus, cargando | Clic | Crea la copia en Mis presentaciones y abre el editor (F10-26) | Enter |
| Cerrar | Arriba a la derecha | `IconButton` filled, `aria-label` "Cerrar" | normal, hover, focus | Clic | Cierra el diálogo y devuelve el foco | Esc |

**Estados**: cargando → `Skeleton` de 6 tarjetas; categoría vacía → "Todavía no hay plantillas en esta categoría"; error al cargar → "No pudimos cargar las plantillas" + "Reintentar"; error al usar → `Toast` de error "No pudimos crear la copia. Intenta de nuevo" y el botón vuelve a normal; límite del plan → `UpsellContent` en "Del equipo".

#### Panel Temas del editor (`ThemesPanel`)

**Mapa de zonas**: `SidePanel` derecho (pestaña "Temas" del riel del editor). Arriba, "Mis temas" con "Crear" (★ si falta la feature) y la grilla de temas propios (los que compartiste llevan el `Badge` "Compartido"); en el medio, "Del workspace" (P-153), con los temas que otros miembros compartieron y el nombre de quien lo creó en `fg-muted`, oculta si no hay ninguno; debajo, "Temas de Tribu": grilla de 2 columnas de tarjetas de 128×92 px con el nombre, el logo si tiene y un mini gráfico de barras con 3 colores de su paleta. Abrir y cerrar el panel desplaza el lienzo con `layoutShift` (`base`).

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| "Crear" | Encabezado de "Mis temas" | `Button` secondary sm con ícono "+" y `PaidFeatureBadge` si falta la feature | normal, hover, focus, disabled (sin permiso de edición en la presentación) | Clic | Con la feature, abre el editor de temas; sin ella, `UpgradeDialog` | — |
| Tarjeta de tema | Grillas | componente nuevo: `ThemeCard`, agrupado por grilla en un `OptionGroup` 2D (P-177; un solo tab stop por grilla, flechas entre tarjetas) | normal, hover (elevación `fast`), focus, seleccionado (`aria-pressed=true`, anillo interior de 4 px en `surface` + borde `primary`), disabled (sin permiso de edición) | Clic | Aplica el tema a toda la presentación al instante, sin confirmación ni `Toast`, con `colorShift` (F10-31, F10-50) | Enter o Space |
| "…" de tema propio | Sobre la tarjeta, con hover o foco | `IconButton` + `Menu` (Editar, "Compartir con el workspace" o "Dejar de compartir", Eliminar en `danger`) | normal, hover, focus | Elegir | Eliminar muestra un `ConfirmDialog` con cuántas presentaciones lo usan, también las de otros miembros si estaba compartido (F10-34) | ↑/↓ y Enter |
| "Compartir con el workspace" | Menú "…" de un tema propio | `Menu` item con `PaidFeatureBadge` sin la feature | normal, hover, focus | Elegir | Con la feature, el tema pasa a "Del workspace" para todos y `Toast` "Compartiste «{tema}» con {workspace}"; sin ella, `UpgradeDialog` (P-153) | ↑/↓ y Enter |
| "Dejar de compartir" | Ídem, en un tema compartido | `Menu` item | normal, hover, focus | Elegir | Sale de "Del workspace" para los demás; las presentaciones que ya lo usan lo conservan; `Toast` "«{tema}» ya no se comparte" | ↑/↓ y Enter |
| Tarjeta "Del workspace" | Grilla "Del workspace" | `ThemeCard` (sin "…" para quien no lo creó, salvo un Admin, que ve "Dejar de compartir") | normal, hover, focus, seleccionado, disabled | Clic | La aplica como cualquier tema (F10-31) | Enter o Space |

**Editor de temas** (`Dialog` de 720 px, con la vista previa de una slide a la derecha): Nombre (`Input`, 60 caracteres), Fondo y Texto (selector de color con HEX), Paleta de 6 colores de opción, Tipografía de títulos y de cuerpo (`Select` con la lista de `next/font`), Logo (zona de carga PNG, JPG o SVG). Al pie, "Cancelar" y "Guardar tema" (disabled sin nombre). La advertencia de contraste es inline (DS-21, F10-33).

**Estados**: cargando → `Skeleton` de 6 tarjetas; error al aplicar → el tema anterior vuelve a verse seleccionado y `Toast` "No pudimos aplicar el tema. Intenta de nuevo"; sin permiso (rol Comentar o Ver) → tarjetas en disabled con `Tooltip` "Necesitas permiso de edición"; límite del plan → estrella en "Crear".

#### Onboarding (`OnboardingWizard`)

**Mapa de zonas**: pantalla completa sin la barra lateral. Arriba, logo a la izquierda, "Paso {n} de {total}" y "Saltar" a la derecha, y la `ProgressBar` a todo el ancho debajo. Centro: columna de hasta 640 px con la pregunta en `font-display` 32 px y las opciones como tarjetas seleccionables de 2 columnas (1 en < 640 px). Pie: "Atrás" (ghost, desde el paso 2) a la izquierda y "Continuar" (primary) a la derecha. En el paso 3, el centro se divide en dos: opciones a la izquierda y la vista previa animada ("Tu pantalla" y "Pantalla del participante") a la derecha; en < 768 px la vista previa va arriba y más chica.

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Opción (segmento, nivel, área, rol, primer uso) | Centro | `ChoiceCard` dentro de un `OptionGroup` 2D (P-177) | normal, hover, focus, seleccionado | Clic | La marca; en las preguntas de una sola respuesta, se puede cambiar | ↑/↓/←/→ dentro del grupo; Space marca |
| "Continuar" | Pie, derecha | `Button` primary | disabled (sin respuesta), normal, hover, focus, cargando | Clic | Pasa al paso siguiente (F10-48) | Enter |
| "Atrás" | Pie, izquierda | `Button` ghost | normal, hover, focus | Clic | Vuelve al paso anterior con las respuestas guardadas | — |
| "Saltar" | Arriba a la derecha | `Button` ghost sm | normal, hover, focus | Clic | Igual que "Explorar por mi cuenta" (F10-42) | — |
| Tarjeta de plan (paso 2) | Centro | `PlanCard` de la Fase 8 | normal, hover, focus, seleccionado (plan actual) | Clic en su CTA | Gratis: "Seguir con Gratis" continúa; Completo: CTA de `PlanPurchasability` (F10-39) | — |
| "Comparar planes ↗" | Bajo las tarjetas del paso 2 | `Button` ghost sm con ícono externo | normal, hover, focus | Clic | Abre `/planes` en una pestaña nueva (F10-59) | — |
| "Crear" | Pie del paso 3 | `Button` primary | disabled (sin opción), normal, cargando | Clic | Crea la presentación y abre el editor (F10-41) | Enter |
| "Explorar por mi cuenta" | Pie del paso 3, izquierda | `Button` ghost | normal, hover, focus | Clic | Va a `/app` (F10-42) | — |

**Estados**: error al guardar un paso → `Toast` de error "No pudimos guardar tu respuesta. Intenta de nuevo" y el paso no avanza; cargando planes (paso 2) → `Skeleton` de 2 tarjetas; sin la Fase 8 → el paso 2 no existe (F10-40).

#### Configuración: "Mi cuenta" (`/app/settings/account`)

El contenido de la cuenta es de la [[Spec - Sesión en vivo y unión por código]] (sección "Mi cuenta", F1-81 y R1.16 a R1.18), que dibuja una versión mínima (P1.5, P-170). Esta pantalla la reemplaza y es el destino de "Cuenta" del menú del avatar; suma la imagen de perfil, "Reducir movimiento", Apariencia (P-162), "Cerrar sesión en los demás dispositivos" y "Eliminar cuenta" (P-163).

**Mapa de zonas**: layout de configuración con su propia barra lateral de 264 px: "← Volver al inicio"; grupo "Mi cuenta" (Cuenta, Seguridad, Notificaciones) y grupo "Workspace" (General, Permisos, Seguridad y Miembros, solo para Admin, Fase 9; Plan y facturación, Fase 8, oculto sin permiso de facturación). Contenido centrado de hasta 720 px con el título "Mi cuenta" y secciones plegables (componente nuevo: `Accordion`) que, cerradas, muestran un resumen de una línea del valor actual.

| Sección | Resumen cerrado | Contenido abierto | Acción | Resultado esperado |
|---|---|---|---|---|
| Nombre e imagen | "{nombre}" + `Avatar` | `Input` Nombre + zona de carga de la imagen + "Guardar" | Guardar | `Toast` "Cambios guardados"; el avatar se actualiza en la barra superior |
| Email | "{email}" + `Badge` "Sin verificar" si corresponde | Email + "Cambiar email" | Cambiar | Manda el link de verificación; el email viejo sigue hasta confirmar (F1-81) |
| Contraseña | "Cambiada hace X" o "Entras con Google o Microsoft" | Contraseña actual, nueva (P-15) + "Cambiar contraseña" | Cambiar | Error inline "La contraseña actual no es correcta" (`WRONG_CURRENT_PASSWORD`) |
| Idioma y huso horario | "Automático (español) · Buenos Aires" | `Select` de idioma con "Automático (idioma del navegador)" (P-33) y `Combobox` de huso (P-47) | Elegir | Se guarda al elegir; el idioma cambia sin recargar |
| Movimiento | "Animaciones completas" o "Movimiento reducido" | `Toggle` "Reducir movimiento" | Cambiar | Aplica al instante en toda la app (DS-08) |
| Apariencia (P-162) | "Según el sistema (ahora: claro)", "Claro" u "Oscuro" | `SegmentedTabs` "Según el sistema" / "Claro" / "Oscuro" | Elegir | Se guarda al elegir y aplica al instante, sin recargar ni parpadeo, con `colorShift` (R1.18) |
| Sesiones (P-163) | "Abierta en {N} dispositivos" | Texto + `Button` secondary "Cerrar sesión en los demás dispositivos" (disabled con N = 1) | Clic | Sin confirmación; `Toast` "Cerraste la sesión en los demás dispositivos" y el resumen pasa a "Abierta en 1 dispositivo" (R1.16) |
| Tus datos (P-163) | "Descarga tus datos o elimina tu cuenta" | "Descargar mis datos" (`Button` secondary) y, separado por un divisor, "Eliminar cuenta" (`Button` destructive) | Clic | "Descargar mis datos" inicia la exportación de C15; "Eliminar cuenta" abre el diálogo de la Fase 1 (P1.5, R1.17) |

**Apariencia sin parpadeo**: la preferencia se copia en la cookie `tribu-appearance` (no es de seguimiento) para que el servidor ponga `data-theme` en `<html>` antes del primer pintado; con "Según el sistema", el atributo no se pone y manda `prefers-color-scheme`.

**Estados**: cargando → `Skeleton` de las secciones; error al guardar → mensaje bajo el campo y la sección queda abierta; cuenta en eliminación → no se llega acá, redirige a P1.6 de la Fase 1.

#### Configuración: "Seguridad" de Mi cuenta (`/app/settings/security`)

Ítem "Seguridad" del grupo "Mi cuenta" de la barra lateral de configuración (el "Seguridad" del grupo "Workspace" es otra página, la del Admin, Fase 9). Lo ven todos los usuarios.

**Mapa de zonas**: mismo layout de configuración. Contenido de hasta 720 px con el título "Seguridad" y dos bloques con fondo `surface` y borde `border` apilados con 24 px de separación:
- **"Verificación en dos pasos"**: a la izquierda, ícono de escudo, título y una línea de estado; a la derecha, el `Badge` de estado ("Activada" en `success` o "Desactivada" neutral) y la acción principal. Con la verificación activa, debajo, una lista de 3 filas separadas por divisor: "App de autenticación", "Códigos de recuperación" y "Dispositivos recordados".
- **"Sesiones"**: el resumen de sesiones de "Mi cuenta" (R1.16) con un link "Gestionar" a esa sección; no se duplica la acción.
- **Aviso de workspace**: si algún workspace del que es miembro exige la verificación (P-171), un `Banner` `info` arriba de la tarjeta: "{workspace} exige la verificación en dos pasos." (con varios: "{N} de tus workspaces la exigen").
- **Responsive**: en < 640 px las acciones de cada fila bajan debajo del texto, a todo el ancho.

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| "Activar" | Tarjeta, derecha (verificación desactivada) | `Button` primary | normal, hover, focus, cargando | Clic | Abre `TwoFactorSetupDialog` en el paso 1 (reautenticación) | — |
| "Cambiar de app" | Fila "App de autenticación" | `Button` secondary sm | normal, hover, focus | Clic | Abre `TwoFactorSetupDialog` con reautenticación; al verificar el código nuevo, el secreto anterior deja de valer. Los códigos de recuperación no cambian | — |
| "Generar códigos nuevos" | Fila "Códigos de recuperación" | `Button` secondary sm | normal, hover, focus | Clic | Abre `RecoveryCodesRegenerateDialog` | — |
| Contador de códigos | Fila "Códigos de recuperación" | Texto + `Badge` `warning` con ≤ 3 | — | — | "Te quedan {n} de 10 códigos sin usar"; con ≤ 3, `Badge` "Quedan pocos" | — |
| "Olvidar todos" | Fila "Dispositivos recordados" | `Button` ghost sm | normal, hover, focus, disabled (0 dispositivos) | Clic | Sin confirmación; invalida todas las cookies de confianza y `Toast` "Olvidamos {N} dispositivos. Te pediremos el código la próxima vez" | — |
| "Desactivar" | Pie de la tarjeta, a la derecha | `Button` ghost sm en `danger` | normal, hover, focus, disabled (un workspace la exige; `Tooltip` "{workspace} exige la verificación en dos pasos. Para desactivarla, sal del workspace o pide al Admin que deje de exigirla") | Clic | Abre `TwoFactorDisableDialog` | — |

**Línea de estado de la tarjeta**: desactivada → "Pide un código de tu app de autenticación además de tu contraseña."; activada → "Activada el {fecha}. Te pedimos un código al ingresar desde un dispositivo nuevo."

**Estados**: cargando → `Skeleton` de las dos tarjetas; error al cargar → "No pudimos cargar tu seguridad" + "Reintentar"; quedan 0 códigos → la fila muestra en `danger` "No te quedan códigos de recuperación. Genera nuevos para no perder el acceso".

#### Activar la verificación en dos pasos (`TwoFactorSetupDialog`)

Composición de pantalla (no va a `packages/ui`): `Dialog` de 560 px con "Paso {n} de 4" y una `ProgressBar` arriba, y el título del paso ("Confirma que eres tú", "Escanea el código", "Verifica", "Guarda tus códigos"). En < 640 px es pantalla completa. Esc o "×" cierran en los pasos 1 a 3 sin cambios; en el 4 piden confirmación (ver Estados).

**Paso 1 — Confirma que eres tú (step-up).** Con contraseña: "Por seguridad, vuelve a ingresar tu contraseña." + `Input` de tipo contraseña con el botón de mostrar + "Continuar". Si el usuario solo entra con Google o Microsoft (no tiene contraseña): "Por seguridad, vuelve a ingresar con {Google|Microsoft}." + el botón del proveedor, que abre el ingreso del proveedor con `prompt=login` en una ventana emergente y, al volver, continúa en el paso 2. Si el usuario se reautenticó hace menos de 5 minutos (con cualquiera de los dos métodos, la misma regla que R1.17), el paso 1 se saltea. La reautenticación vale 5 minutos para todo el flujo.

**Paso 2 — Escanea el código.** "Abre tu app de autenticación (por ejemplo, Google Authenticator, Microsoft Authenticator o 1Password) y escanea este código." QR de 200 px generado en el navegador desde la URI `otpauth://totp/Tribu:{email}?secret=…&issuer=Tribu&digits=6&period=30` (nunca pasa por un servicio externo). Debajo, el plegable "¿No puedes escanearlo?" con la clave en bloques de 4 caracteres en `font-mono`, botón "Copiar clave" y el texto "Tipo: basada en tiempo · 6 dígitos · 30 segundos". "Continuar" pasa al paso 3.

**Paso 3 — Verifica.** "Ingresa el código de 6 dígitos que muestra la app." + `OtpInput` de 6 casillas con foco automático; al completar la sexta cifra se envía solo. Se acepta el código del paso actual y el de ±1 paso de 30 s; un código ya usado no vale dos veces. Al validar, el servidor activa la verificación, genera los 10 códigos de recuperación y pasa al paso 4.

**Paso 4 — Guarda tus códigos.** "Guarda estos códigos en un lugar seguro. Cada uno sirve una sola vez si pierdes tu teléfono. No volveremos a mostrarlos." Grilla de 2 columnas con los 10 códigos en `font-mono` (formato `xxxxx-xxxxx`, sin distinguir mayúsculas; el guion es opcional al ingresarlos). Debajo, "Descargar .txt", "Copiar" y el `Checkbox` "Los guardé". "Terminar" queda en disabled hasta marcar el checkbox.

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Contraseña | Paso 1 | `Input` de contraseña (el de `/login`) | normal, focus, error | Escribir | — | — |
| "Continuar" (paso 1) | Pie, derecha | `Button` primary | disabled (vacío), normal, hover, focus, cargando | Clic | Valida la contraseña; error inline "La contraseña no es correcta" (`WRONG_CURRENT_PASSWORD`) | Enter |
| "Continuar con Google" / "Continuar con Microsoft" | Paso 1, sin contraseña | `Button` secondary con logo del proveedor | normal, hover, focus, cargando | Clic | Reautentica con el proveedor (`prompt=login`); si la cuenta del proveedor no es la misma, error "Ingresa con la cuenta {email}" y sigue en el paso 1 | — |
| QR | Paso 2 | componente nuevo: `QrCode` | normal | — | `alt` "Código QR para tu app de autenticación" | — |
| "Copiar clave" | Paso 2, en el plegable | `Button` ghost sm con ícono de copiar | normal, hover, focus, copiado (2 s, ícono de tilde) | Clic | Copia la clave sin espacios; `Toast` "Clave copiada" | — |
| Código | Paso 3 | componente nuevo: `OtpInput` (6 casillas) | normal, focus, error (borde `danger` + texto), disabled (bloqueado) | Escribir o pegar | Pegar 6 dígitos los reparte; al completar, envía | Backspace vuelve a la casilla anterior |
| "Verificar" | Paso 3, pie | `Button` primary | disabled (menos de 6 dígitos), normal, cargando | Clic | Igual que completar la sexta cifra | Enter |
| "Descargar .txt" | Paso 4 | `Button` secondary sm con ícono | normal, hover, focus | Clic | Descarga `tribu-codigos-de-recuperacion.txt` con el email, la fecha y los 10 códigos | — |
| "Copiar" | Paso 4 | `Button` secondary sm | normal, hover, focus, copiado | Clic | Copia los 10 códigos, uno por línea; `Toast` "Códigos copiados" | — |
| "Los guardé" | Paso 4 | `Checkbox` | normal, focus, marcado | Clic | Habilita "Terminar" | Space |
| "Terminar" | Paso 4, pie | `Button` primary | disabled (sin el checkbox), normal, hover, focus | Clic | Cierra; `Toast` "Activaste la verificación en dos pasos" y la tarjeta pasa a "Activada" | Enter |
| "Atrás" | Pie, izquierda (pasos 2 y 3) | `Button` ghost | normal, hover, focus | Clic | Vuelve al paso anterior con el mismo secreto | — |

**Estados**:
- Código incorrecto → `OtpInput` en error, "El código no es válido. Revisa tu app de autenticación" (`INVALID_TOTP`), las casillas se vacían y el foco vuelve a la primera. Si la hora del teléfono puede estar mal, a partir del 2.º error se agrega "Revisa que la hora de tu teléfono sea automática".
- 5 códigos fallidos en 15 minutos (contando también los del ingreso) → 429 `TOO_MANY_ATTEMPTS`: "Demasiados intentos. Vuelve a intentarlo en {mm:ss}" con cuenta regresiva y el `OtpInput` en disabled.
- El secreto pendiente vence a los 10 minutos sin verificar → `TWO_FACTOR_SETUP_EXPIRED`: "El código QR venció. Empieza de nuevo" y vuelve al paso 2 con un secreto nuevo (la reautenticación, si sigue vigente, no se repite).
- La reautenticación venció (más de 5 minutos) → `REAUTH_REQUIRED`: vuelve al paso 1.
- Cerrar en el paso 4 sin "Los guardé" → `ConfirmDialog` "¿Cerrar sin guardar los códigos?" / "La verificación ya está activada. No podremos volver a mostrarte estos códigos; si los pierdes, genera nuevos desde Seguridad." con "Volver a los códigos" (primary) y "Cerrar igual". La verificación queda activa en ambos casos.
- Ya estaba activada (otra pestaña) → `TWO_FACTOR_ALREADY_ENABLED`: "La verificación en dos pasos ya está activada" y el diálogo se cierra recargando la tarjeta.

#### Ingreso con verificación en dos pasos (`/login/2fa`)

Después de la contraseña o de volver de Google o Microsoft, si la cuenta tiene la verificación activa y el dispositivo no está recordado, Better Auth deja la sesión **pendiente** (sin acceso a la API, solo a esta pantalla) por 5 minutos y redirige acá. Vale también para la ruta de vuelta tras un link de invitación o una presentación compartida: al validar, se continúa a ese destino.

**Mapa de zonas**: el mismo layout de `/login` (columna de 400 px centrada, logo arriba). Título "Verificación en dos pasos" en `font-display` 28 px; texto "Ingresa el código de 6 dígitos de tu app de autenticación."; `OtpInput`; `Checkbox` "Recordar este dispositivo 30 días"; "Verificar" a todo el ancho; debajo, los links "Usar un código de recuperación" y "¿Perdiste el acceso?"; al pie, "← Volver al inicio de sesión".

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Código | Centro | `OtpInput` | normal, focus, error, disabled (bloqueado) | Escribir o pegar | Al completar la sexta cifra se envía (ventana ±1 paso de 30 s, sin reutilizar un código) | — |
| "Recordar este dispositivo 30 días" | Debajo del código | `Checkbox` | normal, focus, marcado (por defecto, desmarcado) | Clic | Al validar, el servidor emite la cookie firmada `tribu-2fa-trust` (HttpOnly, Secure, SameSite=Lax, 30 días) | Space |
| "Verificar" | Centro | `Button` primary lg | disabled (incompleto), normal, cargando | Clic | Valida y entra al destino | Enter |
| "Usar un código de recuperación" | Debajo | `Button` link | normal, hover, focus | Clic | Reemplaza el `OtpInput` por un `Input` "Código de recuperación" (placeholder `xxxxx-xxxxx`) y el link pasa a "Usar la app de autenticación" | — |
| "¿Perdiste el acceso?" | Debajo | `Button` link | normal, hover, focus | Clic | Abre un `Dialog` con el proceso de recuperación por soporte (ver más abajo) y "Escribir a soporte" | — |
| "← Volver al inicio de sesión" | Pie | `Button` link | normal, hover, focus | Clic | Descarta la sesión pendiente y vuelve a `/login` | — |

**Estados**:
- Código o código de recuperación incorrecto → error inline con `INVALID_TOTP` (mismo texto para los dos, sin decir cuál falló).
- 5 fallos en 15 minutos por cuenta → 429 `TOO_MANY_ATTEMPTS` con `retryAfterSeconds`: "Demasiados intentos. Vuelve a intentarlo en {mm:ss}", cuenta regresiva y el campo en disabled. El bloqueo se registra en auditoría.
- Sesión pendiente vencida (más de 5 minutos) → `TWO_FACTOR_CHALLENGE_EXPIRED`: vuelve a `/login` con el `Banner` "Pasó demasiado tiempo. Ingresa de nuevo".
- Entró con un código de recuperación → ese código queda usado. Si quedan ≤ 3 sin usar, al llegar a `/app` aparece un `Banner` `warning` persistente "Te quedan {n} códigos de recuperación." con "Generar códigos nuevos" (lleva a Seguridad); con 0, "Ya no te quedan códigos de recuperación." El `Banner` se va al regenerar.
- Dispositivo recordado → no pasa por esta pantalla. La cookie deja de valer al desactivar la verificación, al cambiar la contraseña, con "Cerrar sesión en los demás dispositivos" (R1.16, que además olvida todos los dispositivos menos el actual), con "Olvidar todos" o a los 30 días.

#### Regenerar códigos (`RecoveryCodesRegenerateDialog`) y desactivar (`TwoFactorDisableDialog`)

**Regenerar**: `Dialog` de 480 px. Paso 1: "Los códigos que tienes ahora dejarán de servir." + reautenticación (la misma del paso 1 de la activación; se saltea si es reciente) + "Generar códigos nuevos" (primary). Paso 2: igual que el paso 4 de la activación (10 códigos nuevos, "Descargar .txt", "Copiar", "Los guardé", "Terminar"). Los anteriores quedan invalidados en el mismo momento en que se generan los nuevos. `Toast` al terminar: "Generaste códigos nuevos".

**Desactivar**: `Dialog` de 480 px con reautenticación (contraseña o proveedor, como arriba) **y** un código de la app o de recuperación, el texto "Tu cuenta quedará protegida solo con tu contraseña. Olvidaremos tus dispositivos recordados y tus códigos de recuperación." y "Desactivar" (destructive). Al confirmar: borra el secreto, los códigos y las cookies de confianza; `Toast` "Desactivaste la verificación en dos pasos".

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| "Generar códigos nuevos" | Regenerar, pie | `Button` primary | disabled (sin reautenticación), normal, cargando | Clic | Invalida los anteriores y muestra los nuevos | Enter |
| Código | Desactivar | `OtpInput` + link "Usar un código de recuperación" | normal, focus, error, disabled | Escribir | — | — |
| "Desactivar" | Desactivar, pie | `Button` destructive | disabled (sin código completo), normal, cargando | Clic | Desactiva; si un workspace la exige, error `TWO_FACTOR_REQUIRED_BY_WORKSPACE` y el diálogo se cierra | Enter |
| "Cancelar" | Pie de ambos | `Button` ghost | normal, hover, focus | Clic | Cierra sin cambios | Esc |

**Estados**: código incorrecto → `INVALID_TOTP`; bloqueo → `TOO_MANY_ATTEMPTS` como en el ingreso; la verificación ya no estaba activa → `TWO_FACTOR_NOT_ENABLED` "La verificación en dos pasos ya está desactivada" y se recarga la tarjeta.

#### Recuperación por soporte (proceso manual, sin automatizar)

Para quien perdió el teléfono y no tiene códigos de recuperación. El `Dialog` de "¿Perdiste el acceso?" explica: "Si no tienes tu app ni tus códigos de recuperación, escríbenos desde el email de tu cuenta. Verificaremos que eres tú y, si corresponde, desactivaremos la verificación en dos pasos. Puede tardar hasta 3 días hábiles." con "Escribir a soporte" (`mailto:` a soporte con el asunto "Recuperar acceso: verificación en dos pasos").

Proceso de soporte (se documenta en el manual de soporte; la consola solo ejecuta el último paso):
1. **Pedido desde el email de la cuenta.** Si llega de otro email, soporte responde pidiendo que escriba desde el de la cuenta; nunca se aceptan pedidos por otro canal.
2. **Verificación de identidad**: soporte manda un link de un solo uso al email de la cuenta (prueba que lo controla) y pide al menos **dos** de: el nombre de 2 presentaciones recientes, el nombre del workspace y su fecha aproximada de alta, y, si tiene un plan pago, la fecha y el monto del último cobro (nunca datos de tarjeta completos). Si la cuenta es miembro de un workspace que exige la verificación, se avisa también al Admin de ese workspace.
3. **Espera de 72 h**: se manda al email de la cuenta "Pidieron desactivar la verificación en dos pasos de tu cuenta. Si no fuiste tú, responde este email." Si alguien objeta, se cancela.
4. **Restablecimiento** desde la consola (Fase 8.2) con motivo, TOTP del staff y auditoría (`two_factor.support_reset`): borra el secreto, los códigos y los dispositivos recordados y cierra todas las sesiones. Si un workspace la exige, el usuario deberá activarla de nuevo en el próximo ingreso (Fase 9).

#### Seguridad, datos y auditoría de la verificación en dos pasos

- **Base**: plugin `twoFactor` de Better Auth en la instancia de clientes (la de la consola ya lo usa, CD-5 de la Fase 8.2). TOTP SHA-1, 6 dígitos, 30 s, ventana ±1 paso; se guarda el último paso aceptado para rechazar la reutilización del mismo código.
- **Secreto TOTP cifrado en reposo** (AES-256-GCM con la clave de la app, rotable por versión de clave); nunca se loguea ni vuelve a la API después del paso 2.
- **Códigos de recuperación guardados con hash** (HMAC-SHA-256 con un pepper del servidor; los códigos tienen 50 bits de entropía), marcados como usados con fecha. Si el plugin de Better Auth solo admite guardarlos en claro o cifrados, Tribu los guarda con hash en su propia tabla y los verifica con su use case; el requisito no se baja.
- **Dispositivo recordado**: la cookie lleva un identificador aleatorio firmado; el servidor guarda `trustedDevice` (usuario, hash del identificador, navegador, creado, vence) para poder revocarlo.
- **Límite de intentos**: un contador por cuenta para todos los códigos (activación, ingreso, desactivar): 5 fallos en 15 minutos → 429 por 15 minutos.
- **Auditoría** (`accountSecurityEvent`: usuario, evento, IP, navegador, fecha; nunca el código ni el secreto): `two_factor.enabled`, `two_factor.disabled`, `two_factor.authenticator_changed`, `two_factor.recovery_codes_regenerated`, `two_factor.recovery_code_used`, `two_factor.challenge_failed`, `two_factor.locked`, `two_factor.trusted_devices_cleared`, `two_factor.support_reset`.
- **Emails de seguridad** (para la [[Transversal - Notificaciones|spec de Notificaciones]], que define plantillas y canal; no se pueden apagar): verificación activada, verificación desactivada (incluido el restablecimiento por soporte), códigos de recuperación regenerados y código de recuperación usado (con cuántos quedan).

#### Componentes nuevos pedidos al DS

- `SidebarNav`: ítem de navegación con barra de activo, ícono, estrella opcional y modo riel con `Tooltip`; lo comparten la app y la configuración.
- `Checkbox` (con estado indeterminado): la biblioteca lo necesita para la selección múltiple y el catálogo no lo tiene.
- `FolderTree`: árbol navegable por teclado (`role=tree`) con filas deshabilitadas; no hay un equivalente en el catálogo.
- `Chip.Group` (P-177): chips seleccionables sobre la primitiva `OptionGroup`, para categorías; reemplaza la variante `Chip` `filter` que pedía esta spec.
- `ThemeCard`: tarjeta de tema con mini gráfico de paleta y estado `aria-pressed`; no es una `TemplateCard`.
- `Accordion`: secciones plegables con resumen, para configuración y FAQ (también la usa `/planes`).
- `Carousel`: fila desplazable con flechas y paginación accesible, para "Plantillas populares".
- `QrCode`: QR en SVG generado en el navegador, con `alt` obligatorio y tamaño fijo; para la URI `otpauth` de la verificación en dos pasos.
- `OtpInput`: campo de código de 6 casillas con pegado repartido, envío al completar, `autocomplete="one-time-code"` e `inputmode="numeric"`; lo comparte la consola (Fase 8.2).

### Criterios de aceptación

Niveles: U unitario · C contrato · I integración · E E2E · NF no funcional.

#### F10.1 — Marketing y SEO

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F10-01 | `/`, `/funciones/*`, `/plantillas` y `/plantillas/[slug]` | Se piden sin JS | HTML completo con `<title>` y descripción únicos, Open Graph y canonical | E | `seo.e2e › ssr marketing` |
| F10-02 | Esas páginas | Corre Lighthouse CI | SEO ≥ 95 y accesibilidad ≥ 90 en móvil y escritorio | NF | `lighthouse-ci` |
| F10-03 | `sitemap.xml` | Se pide | Incluye todas las páginas de marketing y plantillas públicas en es y en (y en `pt-BR` cuando está activo), con `hreflang` (incluido `x-default`) y `lastmod` | E | `seo.e2e › sitemap` |
| F10-04 | `robots.txt` | Se pide | Permite marketing y bloquea `/app`, `/v`, `/admin`, `/r` e `/invite` | E | `seo.e2e › robots` |
| F10-05 | La home y las FAQ | Se inspeccionan | Incluyen JSON-LD `SoftwareApplication` y `FAQPage` válidos | U | `jsonld.spec` |
| F10-06 | Una plantilla pública nueva | Se publica | Aparece en `/plantillas` y en el sitemap en < 1 h (revalidación), sin redeploy | I | `templates.int › revalidación` |
| F10-07 | Una URL inexistente | Se abre | 404 propio ("Esta página no existe"), con status 404 real y links a inicio y soporte | E | `not-found.e2e` |

#### F10.2 y F10.3 — Home de la app y navegación

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F10-08 | Un usuario logueado | Abre `/app` | Saludo, "Empezar de cero", "Funciones populares" y "Plantillas populares" | E | `home.e2e` |
| F10-09 | "Funciones populares → Quiz" | Se toca | Crea una presentación con una slide de quiz y abre el editor | E | `home.e2e › atajo quiz` |
| F10-10 | La barra lateral | Se navega | Inicio, Recientes, Mis presentaciones y Compartidas conmigo marcan la sección activa; "Plantillas del equipo" lleva estrella si no hay entitlement | E | `sidebar.e2e` |
| F10-11 | El menú del avatar | Se abre | Nombre, badge del plan (desde `EntitlementPolicy`), Cuenta, Facturación, Workspace, Miembros y Salir; los ítems sin permiso no aparecen | E | `avatar-menu.e2e` |
| F10-12 | "Recientes" | Se abre | Las últimas 20 presentaciones abiertas por el usuario, de cualquier dueño al que tenga acceso | I | `recents.int` |

#### F10.4 — Mis presentaciones

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F10-13 | 30 presentaciones | Se busca "matemática" | Encuentra "Matemática I" en cualquier carpeta (sin distinguir tildes ni mayúsculas) | I | `library.int › búsqueda` |
| F10-14 | El orden | Se cambia a Nombre, Creación, Modificación o Autor | Se aplica y se recuerda por usuario | E | `library.e2e › orden` |
| F10-15 | Vista de grilla o de lista | Se cambia | Se recuerda; la lista muestra Nombre, Última edición, Colaboradores y Resultados | E | `library.e2e › vistas` |
| F10-16 | Una presentación | Se arrastra a una carpeta | Persiste y desaparece de la vista actual | E, I | `library.int › mover` |
| F10-17 | Carpetas anidadas 3 niveles | Se intenta crear un cuarto | 409 `FOLDER_DEPTH` | U, I | `folder.spec › profundidad` |
| F10-18 | Mover una carpeta dentro de una hija suya | Se intenta | 409 `FOLDER_CYCLE` "No puedes mover una carpeta dentro de sí misma" | U, I | `folder.spec › ciclo` |
| F10-19 | El menú "…" de una tarjeta | Se abre con cada rol | Muestra solo las acciones que la matriz de la F9.4 permite (Presentar, Ver resultados, Invitar, Compartir con participantes, Renombrar, Mover, Duplicar, Eliminar); al pie, "Creada hace X por {autor} · Editada hace Y" | E | `card-menu.e2e` |
| F10-20 | Duplicar | Se elige | Copia profunda con el nombre "{nombre} (copia)", sin resultados ni colaboradores | U, I | `presentation-cloner.spec` |
| F10-21 | Eliminar | Se elige | Va a la papelera (`deletedAt`), sale de la lista y aparece en "Papelera" | I | `trash.int › eliminar` |
| F10-22 | Una presentación en la papelera hace 10 días | Se restaura | Vuelve con sus slides, resultados y colaboradores | I | `trash.int › restaurar` |
| F10-23 | Una en la papelera hace 30 días y 1 minuto | Corre `purge-trash` | Se borra definitivamente con todo (respuestas incluidas, P-13) | I (FakeClock) | `trash.int › purga` |
| F10-24 | Una presentación con una sesión LOBBY o LIVE | Se la mueve a la papelera | 409 `SESSION_LIVE` "Termina la sesión antes de eliminarla" | I | `trash.int › en vivo` |

#### F10.5 — Plantillas

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F10-25 | El modal de plantillas | Se filtra por categoría | Muestra solo esa categoría con la cantidad de slides | E | `templates.e2e › categorías` |
| F10-26 | "Usar plantilla" | Se elige | Crea una copia en Mis presentaciones y abre el editor | I, E | `templates.int › usar` |
| F10-27 | Un visitante anónimo en `/plantillas/[slug]` | Toca "Usar esta plantilla" | Pasa por registro y onboarding y termina en el editor con la copia | E | `template-signup.e2e` |
| F10-28 | "Guardar como plantilla del equipo" sin `workspace.team_templates` | Se intenta | 402 con el paywall | I | `templates.int › entitlement` |
| F10-29 | Una plantilla del equipo | La mira un miembro del workspace | Aparece en la pestaña "Del equipo"; un usuario de otro workspace no la ve (404) | I | `templates.int › alcance` |

#### F10.6 — Temas

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F10-30 | El panel Temas | Se abre | Muestra los 6 temas de Tribu con miniatura y "Mis temas" con "Crear". Sin la feature de temas propios, "Crear" lleva la estrella y abre el `UpgradeDialog` (las funciones pagas no se ocultan, Fase 8); con la feature, abre el editor de temas | E | `themes.e2e` |
| F10-31 | Aplicar un tema | Se aplica | Cambia el editor y una sesión en vivo abierta en < 1 s, sin recargar | I, E | `themes.int › aplicar en vivo` |
| F10-32 | Crear un tema con una paleta de opciones de 5 colores | Se guarda | 400 (son 6 exactos) | U | `contracts › ThemeDto` |
| F10-33 | Un tema con contraste de texto < 4,5:1 | Se guarda | Advertencia en el editor; se permite guardar | U | `contrast.spec › tema` |
| F10-34 | Un tema propio en uso | Se borra | Las presentaciones que lo usaban vuelven al tema por defecto, con aviso previo de cuántas son | I | `themes.int › borrar` |
| F10-35 | Un logo SVG con `<script>` o `onload` | Se sube | Se sanitiza (se quitan script y handlers) antes de guardarse | U | `svg-sanitizer.spec` |
| F10-36 | Un logo de 3 MB o un `.gif` | Se sube | 413/415 | I | `asset.int › logo` |

#### F10.7 — Onboarding

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F10-37 | Una cuenta nueva | Entra por primera vez | Ve el paso 1 de 3 con la barra de progreso | E | `onboarding.e2e › inicio` |
| F10-38 | "Institución educativa" en el paso 1 | Continúa | Le siguen "¿Qué enseñas?" y "¿Cuál es tu rol?" (flujo de educación); con "Empresa", área y rol | U, E | `onboarding-flow.spec` |
| F10-39 | El paso 2 con la Fase 8 activa | Se muestra | Los planes a la venta (P-62) de la línea que corresponde al segmento (educación → Educación); el CTA de cada plan sale de `PlanPurchasability` (WAITLIST → "Avisarme cuando pueda comprar") | E | `onboarding.e2e › planes` |
| F10-40 | El paso 2 sin la Fase 8 | Se recorre | Se omite y el progreso muestra 2 pasos | E | `onboarding.e2e › sin planes` |
| F10-41 | El paso 3 | Se elige "Quiz" y "Crear" | Crea una presentación con quiz y abre el editor; la vista previa animada coincide con la opción elegida | E | `onboarding.e2e › crear` |
| F10-42 | "Explorar por mi cuenta" o cerrar el wizard | Se elige | Va a `/app` y el onboarding no vuelve a aparecer | I, E | `onboarding.int › una vez` |
| F10-43 | Respuestas del onboarding | Se guardan | Quedan en `userProfile`; EDUCATION y STUDENT fijan `preferredLine=EDUCATION`, el resto `BUSINESS` | U, I | `onboarding.int › perfil` |
| F10-44 | `continue=/app/p/x/view` desde una invitación | Termina el onboarding | Vuelve a esa ruta; `continue=https://otro.sitio` se ignora | U, E | `safe-redirect.spec`, `onboarding.e2e › continue` |
| F10-45 | La métrica `tribu.onboarding.funnel` | Se recorre el flujo | Suma un evento por paso alcanzado | I | `onboarding.int › funnel` |


#### Motion y comportamiento visual

Valores de [[Sistema de diseño y biblioteca de componentes]]: las tolerancias son ±10 % salvo que se indique otra cosa. Con `prefers-reduced-motion`, todo pasa a fade ≤ 150 ms (DS-08).

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F10-46 | Mis presentaciones | Carga | `Skeleton` de tarjetas; luego aparecen con fade `base` escalonado 40 ms (`motion.stagger.list`); hover con elevación de sombra en `motion.duration.fast` | E | `library.motion.e2e` |
| F10-47 | El cambio grilla ↔ lista | Se cambia | Crossfade `motion.duration.fast`, sin saltos de scroll | E | `library.motion.e2e › vista` |
| F10-48 | Un paso del onboarding | Se avanza o se retrocede | El paso entra con translateX 24 px + fade en 250 ms (en dirección opuesta al retroceder); la barra de progreso avanza en 400 ms | E | `onboarding.motion.e2e` |
| F10-49 | La vista previa animada del paso 3 | Se cambia de opción | Crossfade `motion.duration.layout` entre previsualizaciones; en loop sin parpadeo | E | `onboarding.motion.e2e › preview` |
| F10-50 | Aplicar un tema | Se aplica | Los colores cambian con el preset `colorShift` (250 ms) en el lienzo, sin parpadeo; se publica `theme.applied` | E | `themes.motion.e2e` |


#### F10.8 — Correcciones y cobertura de la revisión del 27-nov

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F10-51 | Un usuario con EDIT que no es dueño | Mueve la presentación a la papelera | 403 `FORBIDDEN` (DELETE solo OWNER) | I | `trash.int › no dueño` |
| F10-52 | Una presentación ya purgada | Se intenta restaurar | 404 `NOT_FOUND` | I | `trash.int › purgada` |
| F10-53 | Una carpeta con presentaciones o subcarpetas | Se intenta borrar | 409 `FOLDER_NOT_EMPTY` "Vacía la carpeta antes de borrarla" | I | `folder.int › no vacía` |
| F10-54 | Una carpeta de otro workspace | Se intenta mover algo a ella | 404 `NOT_FOUND` | I | `folder.int › otro workspace` |
| F10-55 | La home | Se usa la búsqueda global | Busca por nombre en presentaciones propias, compartidas y plantillas, sin distinguir tildes | I, E | `home.e2e › búsqueda` |
| F10-56 | Un miembro de un workspace | Abre "Presentaciones del workspace" | Ve solo las compartidas con el workspace (P-24) | I, E | `library.e2e › workspace` |
| F10-57 | Una presentación con resultados | Se mira su tarjeta | Muestra la marca "Con resultados" | E | `library.e2e › con resultados` |
| F10-58 | La vista de lista | Se seleccionan varias filas | Aparece una barra con "Mover" y "Eliminar" que aplican en bloque; si alguna falla por permisos, se informa cuál | I, E | `library.e2e › selección múltiple` |
| F10-59 | El paso de plan del onboarding | Se toca "Comparar planes ↗" | Abre `/planes` en una pestaña nueva | E | `onboarding.e2e › comparar` |
| F10-60 | La galería de plantillas | Se toca "Más categorías" | Se despliegan todas las categorías | E | `templates.e2e › categorías` |


#### F10.9 — Pantallas en detalle (relevamiento 27-nov)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F10-61 | Cualquier ruta de `/app` | Se navega desde la barra lateral | El ítem de la sección actual muestra la barra de activo y el texto en negrita, con `aria-current="page"`; el hover cambia el fondo en `motion.duration.fast` | E | `sidebar.e2e › activo` |
| F10-62 | Un viewport de 375 px | Se toca el botón de menú | La barra lateral se abre como cajón; se cierra al navegar, con Esc o tocando afuera, y el foco vuelve al botón | E | `sidebar.e2e › móvil` |
| F10-63 | El menú "Nueva presentación" | Se elige "En vivo" estando dentro de una carpeta | Crea "Sin título" en esa carpeta y abre el editor sin paso intermedio; si falla, `Toast` "No pudimos crear la presentación. Intenta de nuevo" | I, E | `new-menu.e2e › en vivo` |
| F10-64 | El menú "Nueva presentación" | Se elige "Desde plantilla" | Abre la galería de plantillas sobre la página actual | E | `new-menu.e2e › plantilla` |
| F10-65 | El menú del avatar o el menú "…" abiertos | Se pulsa Esc o se hace clic afuera | Se cierra y el foco vuelve al disparador; ↑/↓ recorren los ítems y Enter elige | E | `menus.a11y.e2e` |
| F10-66 | Cualquier pantalla de `/app` con el buscador | Se pulsa `/` fuera de un campo de texto | El foco va al buscador (global o local, según la pantalla) | E | `search.e2e › atajo` |
| F10-67 | Mis presentaciones | Se busca "geo" y se elige el tipo "En vivo" | La URL queda con `?q=geo&type=live`; al recargar, la vista es la misma; Esc en el buscador lo limpia y quita `q` | E | `library.e2e › estado en URL` |
| F10-68 | El filtro "Tipo" activo | Se mira el botón | Dice "Tipo: En vivo" con borde `primary`; elegir "Todos" vuelve al estado normal | E | `library.e2e › filtro` |
| F10-69 | La vista de lista | Se hace clic dos veces en el encabezado Nombre | Ordena A→Z y después Z→A; el encabezado expone `aria-sort` ascending y descending | E | `library.e2e › orden por columna` |
| F10-70 | La vista de lista con un mouse | Se pasa el mouse o el foco por una fila | Aparecen el checkbox y el "…"; sin hover ni foco están ocultos. Con puntero táctil (`pointer: coarse`) se ven siempre | E | `library.e2e › acciones al hover` |
| F10-71 | 3 de 10 filas marcadas | Se mira el encabezado | El checkbox del encabezado está indeterminado y la barra dice "3 seleccionadas" (anunciado por `role=status`); al marcarlo, se marcan las 10 | E | `selection.e2e › tri-estado` |
| F10-72 | La barra de selección visible | Se pulsa Esc o "Deseleccionar todo" | Se vacía la selección y la barra sale con fade `fast` | E | `selection.e2e › deseleccionar` |
| F10-73 | 4 presentaciones seleccionadas | Se toca "Mover a carpeta" | Abre "Mover a…" con el título "Mover 4 elementos"; al confirmar, las 4 se mueven y aparece `Toast` "Se movió a {carpeta}" | E | `selection.e2e › mover` |
| F10-74 | Una presentación | Se elige "Eliminar" desde el menú "…" | Sale de la lista sin diálogo de confirmación (P-154) y aparece `UndoToast` "Se movió a la papelera" con "Deshacer" durante 5 s | E | `card-menu.e2e › eliminar` |
| F10-75 | Una biblioteca con 120 presentaciones | Se llega al final del scroll | Se cargan de a 50 con `Skeleton` de 3 filas mientras carga; no se repiten ni faltan ítems | I, E | `library.e2e › scroll infinito` |
| F10-76 | El diálogo "Nueva carpeta" | Se abre | El campo tiene el foco; con el campo vacío o solo espacios, "Crear carpeta" está deshabilitado; el anillo cuenta hasta 80 y no deja escribir más | U, E | `folder-dialog.e2e › validación` |
| F10-77 | Un nombre válido en "Nueva carpeta" | Se pulsa Enter | Se crea, el diálogo se cierra, aparece `Toast` "Carpeta «{nombre}» creada" y la carpeta queda primera en la lista | E | `folder-dialog.e2e › crear` |
| F10-78 | Una carpeta de nivel 3 | Se mira "Nueva carpeta" | Está deshabilitado con el `Tooltip` "Llegaste al máximo de 3 niveles de carpetas" | E | `library.e2e › profundidad` |
| F10-79 | El diálogo "Renombrar" | Se abre | Trae el nombre actual seleccionado; "Guardar" está deshabilitado sin cambios o con el campo vacío; al guardar, `Toast` "Nombre actualizado" | E | `rename.e2e` |
| F10-80 | "Mover a…" de una carpeta con hijas | Se abre | La propia carpeta y sus descendientes aparecen deshabilitados; la ubicación actual tiene el chip "Ubicación actual" y "Mover" está deshabilitado hasta elegir otro destino | E | `move-dialog.e2e › destinos` |
| F10-81 | El árbol de "Mover a…" | Se usa solo el teclado | ↑/↓ recorren, → expande, ← colapsa y Enter elige; el árbol tiene `role=tree` | E | `move-dialog.a11y.e2e` |
| F10-82 | Una carpeta vacía | Se abre | `EmptyState` "Esta carpeta está vacía" con "Nueva presentación", que crea dentro de esa carpeta | E | `library.e2e › carpeta vacía` |
| F10-83 | Una búsqueda sin resultados | Se mira la pantalla | Se ocultan "Nueva carpeta", "Tipo" y la lista; aparece "No encontramos nada con «{texto}»" y "Limpiar búsqueda" vuelve a la lista completa | E | `library.e2e › búsqueda vacía` |
| F10-84 | Un usuario sin presentaciones | Abre Mis presentaciones | `EmptyState` "Todavía no tienes presentaciones" con "Nueva presentación" y "Ver plantillas" | E | `library.e2e › vacía` |
| F10-85 | La carga de la biblioteca falla | Se abre | "No pudimos cargar tus presentaciones" con "Reintentar", que vuelve a pedir la página | E | `library.e2e › error` |
| F10-86 | Una tarjeta enfocada con el teclado | Se pulsa Enter, o Mayús+F10 | Enter abre el editor; Mayús+F10 abre el menú "…", que se abre hacia arriba cuando no hay lugar abajo | E | `card.a11y.e2e` |
| F10-87 | El menú "…" de una tarjeta como dueño | Se abre | Los ítems aparecen en 4 grupos separados (Presentar, Compartir, Organizar, Eliminar) y "Eliminar" en color `danger` | E | `card-menu.e2e › grupos` |
| F10-88 | La papelera con una presentación eliminada el 01/03 | Se mira la fila | Muestra "Se borra el 31/03" en el formato de la región; "Restaurar" la quita de la lista con `Toast` "«{nombre}» se restauró" | E | `trash.e2e › restaurar` |
| F10-89 | Recientes, Compartidas conmigo, Presentaciones del workspace y Papelera vacías | Se abre cada una | Cada una muestra su `EmptyState` con el texto de [[#Recientes, Compartidas conmigo y Presentaciones del workspace]] o de la Papelera | E | `empty-states.e2e` |
| F10-90 | Un workspace sin `workspace.team_templates` | Se abre Plantillas del equipo o la pestaña "Del equipo" de la galería | Se ve el `UpsellContent` con la estrella del plan mínimo, 3 beneficios y "Ver planes", que lleva a `/planes` | E | `team-templates.e2e › upsell` |
| F10-91 | La galería de plantillas | Se abre | La primera categoría viene elegida; los chips son un `radiogroup` que se recorre con ←/→; "Más categorías" pasa a "Menos categorías" al desplegar | E | `templates.e2e › chips` |
| F10-92 | Una `TemplateCard` en la galería | Se pasa el mouse o el foco | Aparece el borde `primary` y el botón "Vista previa"; al tocarla, la vista previa reemplaza la grilla dentro del mismo diálogo | E | `templates.e2e › vista previa` |
| F10-93 | La vista previa de una plantilla | Se toca "← Volver" | Vuelve a la grilla con la misma categoría y la misma posición de scroll | E | `templates.e2e › volver` |
| F10-94 | "Usar plantilla" | La API falla | El botón vuelve de cargando a normal y aparece `Toast` "No pudimos crear la copia. Intenta de nuevo"; el diálogo sigue abierto | E | `templates.e2e › error al usar` |
| F10-95 | El panel Temas | Se hace clic en un tema | Se aplica a toda la presentación sin confirmación ni `Toast`; la tarjeta queda con `aria-pressed=true` y la anterior en `false` | E | `themes.e2e › seleccionar` |
| F10-96 | Un colaborador con rol Comentar | Abre el panel Temas | Las tarjetas están deshabilitadas con `Tooltip` "Necesitas permiso de edición"; la API rechaza `PUT /theme` con 403 | I, E | `themes.e2e › sin permiso` |
| F10-97 | El editor de temas | Se deja el nombre vacío | "Guardar tema" está deshabilitado; con nombre, guarda y el tema aparece primero en "Mis temas" | E | `theme-editor.e2e` |
| F10-98 | Un paso del onboarding sin respuesta | Se mira el pie | "Continuar" está deshabilitado; al elegir una opción se habilita y Enter avanza | E | `onboarding.e2e › continuar` |
| F10-99 | El paso 2 del onboarding antes de D-AC, en una organización nueva | Se muestra | Tarjetas Gratis y Completo; Gratis dice "Seguir con Gratis" y Completo, "Avisarme cuando pueda comprar" (P-79) más la nota de la prueba de 7 días (P-77) | E | `onboarding.e2e › planes antes del cobro` |
| F10-100 | "Mi cuenta" | Se abre | Secciones plegadas con el resumen de su valor actual; al guardar el nombre, `Toast` "Cambios guardados" y el avatar de la barra superior se actualiza sin recargar | E | `account.e2e › pantalla` |
| F10-101 | "Mi cuenta" | Se activa "Reducir movimiento" | Aplica al instante en toda la app con la misma regla de `prefers-reduced-motion` (DS-08) y se conserva en otro dispositivo | I, E | `account.e2e › reducir movimiento` |
| F10-102 | Un viewport de 375 px en Mis presentaciones | Se mira la grilla y la lista | La grilla tiene 1 columna; la lista oculta Colaboradores y Resultados y muestra siempre el checkbox y el "…" | E | `library.e2e › móvil` |
| F10-103 | La home con el carrusel de plantillas al inicio | Se mira | La flecha hacia atrás está deshabilitada; con el foco en el carrusel, ←/→ desplazan una página | E | `home.e2e › carrusel` |


#### F10.10 — Decisiones del 27-nov (P-153 a P-164, P-170)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F10-104 | Un usuario que abrió 25 presentaciones | Abre `/app` | Ve "Recientes" con las 20 últimas abiertas, la más reciente primero, después de "Empezar de cero"; "Ver todas" lleva a `/app/recents`. Un usuario que no abrió ninguna no ve la sección (P-156) | E | `home.e2e › recientes` |
| F10-105 | Un usuario nuevo sin preferencias guardadas | Abre Mis presentaciones | Ve la grilla ordenada por "Última edición" descendente y la URL sin `?sort=` (P-155) | E | `library.e2e › vista por defecto` |
| F10-106 | Una presentación de la carpeta "Álgebra" recién eliminada desde el menú "…" | Se toca "Deshacer" antes de 5 s | `POST …/restore`; vuelve a "Álgebra" en el mismo lugar del orden y ya no figura en la Papelera; pasados los 5 s, el `UndoToast` se va y queda en la papelera (P-154) | I, E | `trash.e2e › deshacer` |
| F10-107 | 4 presentaciones seleccionadas | Se toca "Eliminar" en la barra y después "Deshacer" | Sin confirmación, las 4 van a la papelera con `UndoToast` "4 se movieron a la papelera" visible 15 s (P-176); "Deshacer" las restaura todas a sus carpetas | E | `selection.e2e › eliminar y deshacer` |
| F10-108 | Una persona en el onboarding (o en `/planes`) que ya está en la lista de espera de Completo | Se anota otra vez con el mismo email | Misma respuesta y mismo texto que la primera vez ("Listo. Te escribimos a {email} cuando puedas comprar"), sin revelar que ya estaba; sigue habiendo una sola entrada (P-155) | I, E | `waitlist.int › doble alta` |
| F10-109 | Una carpeta "Unidad 1" en la raíz | Se crea otra "Unidad 1" en la raíz y se renombra una tercera a "Unidad 1" | 201 y 200: conviven las tres, sin error de duplicado; "Mover a…" muestra las tres (P-158) | I | `folder.int › nombre repetido` |
| F10-110 | Una presentación eliminada desde la carpeta "Álgebra", que después se vació y se borró | Se restaura desde la Papelera | Vuelve a la raíz de Mis presentaciones y aparece `Toast` "Restaurada en Mis presentaciones porque su carpeta ya no existe"; si la carpeta existe, vuelve a ella (P-159) | I, E | `trash.int › carpeta borrada` |
| F10-111 | Una carpeta con una sola presentación, que está en la papelera | Se borra la carpeta | Se borra (las de la papelera no cuentan para `FOLDER_NOT_EMPTY`); la presentación guarda `trashedFromFolderId` para el caso de F10-110 | I | `folder.int › borrar con papelera` |
| F10-112 | Una presentación en la papelera con 2 sesiones y 300 respuestas | Su dueño elige "Eliminar definitivamente"; primero cancela y después confirma | Cancelar no cambia nada; confirmar → 204, se borran slides, sesiones, participantes y respuestas (P-13), sale de la lista con `Toast` "«{nombre}» se eliminó para siempre" y restaurarla después da 404 (P-160) | I, E | `trash.int › eliminar definitivamente` |
| F10-113 | "Eliminar definitivamente" | Lo intenta un colaborador con EDIT; o se llama sobre una presentación que no está en la papelera; o sobre una con una evaluación dentro de la retención | 403 `FORBIDDEN`; 404 `NOT_FOUND`; 409 `ASSESSMENT_RETENTION_ACTIVE` (R12.17), sin borrar nada | I | `trash.int › eliminar definitivamente bloqueos` |
| F10-114 | Un workspace en Completo con 3 miembros y un tema propio de Ana | Ana elige "Compartir con el workspace" | El tema aparece en "Del workspace" para los otros 2 al abrir el panel, con el nombre de Ana; lo pueden aplicar; editarlo o borrarlo da 403 `FORBIDDEN`; la tarjeta de Ana lleva "Compartido" (P-153) | I, E | `themes.int › compartir` |
| F10-115 | Ese tema compartido y aplicado por Bruno en una presentación suya | Ana elige "Dejar de compartir" | Desaparece de "Del workspace" para los demás; la presentación de Bruno lo conserva; si Ana después lo elimina, el aviso cuenta también la de Bruno y vuelve al tema por defecto (F10-34) | I | `themes.int › dejar de compartir` |
| F10-116 | Un workspace sin `themes.share_workspace` | Se abre el "…" de un tema propio y se elige "Compartir con el workspace"; aparte, se llama a la API | El ítem lleva la estrella y abre el `UpgradeDialog` con Completo; la API responde 402 (P-153) | I, E | `themes.e2e › compartir sin feature` |
| F10-117 | El menú "…" de una carpeta y la vista previa de una plantilla abierta desde el editor | Se abren | La carpeta ofrece solo Renombrar, Mover a… y Eliminar, sin "Compartir" (P-157); la plantilla solo ofrece "Usar plantilla", que crea una copia, sin "Insertar en esta presentación" (P-161) | E | `library.e2e › fuera del MVP` |
| F10-118 | La biblioteca con solo presentaciones En vivo | Se mira la vista de lista | No hay columna "Herramienta"; aparece cuando la biblioteca muestra evaluaciones como tipo propio (P-164) | E | `library.e2e › columna herramienta` |
| F10-119 | Un usuario sin preferencia de apariencia con el sistema en oscuro | Abre la app; cambia el sistema a claro; después elige "Oscuro" en Mi cuenta y abre la app en otro navegador | La app abre en oscuro sin un cuadro en claro antes; cambia a claro en vivo al cambiar el sistema; al elegir "Oscuro" cambia sin recargar con `colorShift` y el otro navegador abre en oscuro desde el primer pintado (P-162, R1.18). `PATCH /api/me` con `appearance: "BLUE"` da 400 `VALIDATION_ERROR` | U, E | `appearance.e2e` |
| F10-120 | Un usuario con sesión en 3 dispositivos | Abre la sección Sesiones y toca "Cerrar sesión en los demás dispositivos" | Sin confirmación, `Toast` "Cerraste la sesión en los demás dispositivos" y el resumen pasa a "Abierta en 1 dispositivo" con el botón deshabilitado (P-163, R1.16) | E | `account.e2e › sesiones` |
| F10-121 | La pantalla completa de "Mi cuenta" | Se abre "Tus datos" y se toca "Eliminar cuenta" | Se abre el mismo diálogo de dos pasos de la Fase 1 (P1.5) con el link "Descargar mis datos antes"; al confirmar, se ve P1.6 (P-163, R1.17) | E | `account.e2e › eliminar cuenta` |


#### F10 — Decisiones 27-nov (P-171 a P-177)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F10-122 | Un usuario con contraseña y la verificación desactivada | Abre Mi cuenta > Seguridad, toca "Activar", reingresa la contraseña, escanea el QR e ingresa un código válido | Pasa al paso 4 con 10 códigos `xxxxx-xxxxx`; "Terminar" sigue en disabled hasta marcar "Los guardé"; al terminar, `Toast` "Activaste la verificación en dos pasos" y `Badge` "Activada" (P-171) | E | `account-2fa.e2e › activar con contraseña` |
| F10-123 | Un usuario que solo entra con Google | Toca "Activar" | El paso 1 muestra "Continuar con Google" en lugar de la contraseña; reautentica con `prompt=login` y sigue al paso 2. Si se reautenticó hace menos de 5 minutos, el paso 1 no aparece | E | `account-2fa.e2e › activar sin contraseña` |
| F10-124 | El paso 1 con una contraseña incorrecta | Toca "Continuar" | 400 `WRONG_CURRENT_PASSWORD`, error inline y sigue en el paso 1; `POST /setup` sin reautenticación reciente → 403 `REAUTH_REQUIRED` | I, E | `two-factor-setup.int › step-up` |
| F10-125 | Un secreto TOTP pendiente y un `FakeClock` | Se verifican el código del paso actual, el del paso anterior, el del siguiente y el de 2 pasos antes | Los tres primeros valen; el de 2 pasos antes → 401 `INVALID_TOTP`; reenviar un código ya aceptado → 401 `INVALID_TOTP` | U | `TotpVerifier › ventana y reutilización` |
| F10-126 | Un secreto pendiente creado hace 11 minutos | Se ingresa un código válido | 409 `TWO_FACTOR_SETUP_EXPIRED`; el diálogo vuelve al paso 2 con un QR nuevo | I | `two-factor-setup.int › vencimiento` |
| F10-127 | La verificación recién activada | Se miran la base y los logs | El secreto está cifrado (no coincide con la clave mostrada), cada código de recuperación está guardado como hash, ninguno aparece en logs y hay un `accountSecurityEvent` `two_factor.enabled` | I | `two-factor-storage.int › cifrado y hash` |
| F10-128 | El paso 4 | Se toca "Descargar .txt" y "Copiar" | Se descarga `tribu-codigos-de-recuperacion.txt` con el email, la fecha y los 10 códigos, y el portapapeles tiene los 10 códigos, uno por línea | E | `account-2fa.e2e › guardar códigos` |
| F10-129 | El paso 4 sin "Los guardé" | Se presiona Esc | `ConfirmDialog` "¿Cerrar sin guardar los códigos?"; con "Cerrar igual" el diálogo se cierra y la verificación queda activa | E | `account-2fa.e2e › cerrar en códigos` |
| F10-130 | Una cuenta con la verificación activa y un dispositivo no recordado | Ingresa con contraseña correcta | Va a `/login/2fa` con sesión pendiente; `GET /api/me` → 401 hasta validar; con un código válido entra al destino original | E, I | `login-2fa.e2e › código` |
| F10-131 | Una cuenta con la verificación activa que entra con Microsoft | Vuelve del proveedor | También pasa por `/login/2fa`; la verificación aplica a todos los métodos de ingreso | E | `login-2fa.e2e › proveedor` |
| F10-132 | `/login/2fa` con "Recordar este dispositivo 30 días" marcado | Valida y después cierra sesión y vuelve a ingresar el día 29 y el día 31 (`FakeClock`) | Se emite `tribu-2fa-trust` (HttpOnly, Secure, firmada); el día 29 no pide código; el día 31 sí. Una cookie alterada se ignora | I | `trusted-device.int › 30 días` |
| F10-133 | Un dispositivo recordado | El usuario cambia la contraseña, usa "Cerrar sesión en los demás dispositivos" (desde otro) o toca "Olvidar todos" | En los tres casos el próximo ingreso desde ese dispositivo pide el código | I | `trusted-device.int › revocación` |
| F10-134 | Una cuenta en `/login/2fa` | Ingresa 5 códigos incorrectos (mezclando TOTP y de recuperación) en 15 minutos | Los 4 primeros → 401 `INVALID_TOTP` con el mismo texto; el 5.º y cualquier otro durante 15 minutos → 429 `TOO_MANY_ATTEMPTS` con `retryAfterSeconds`, cuenta regresiva y `two_factor.locked` en auditoría | I, E | `login-2fa.int › bloqueo` |
| F10-135 | Una sesión pendiente creada hace 6 minutos | Se envía un código válido | 401 `TWO_FACTOR_CHALLENGE_EXPIRED` y vuelve a `/login` con "Pasó demasiado tiempo. Ingresa de nuevo" | I | `login-2fa.int › vencimiento` |
| F10-136 | Una cuenta con 4 códigos de recuperación sin usar | Entra con "Usar un código de recuperación" | Entra; el código queda usado y reusarlo → 401 `INVALID_TOTP`; en `/app` aparece el `Banner` "Te quedan 3 códigos de recuperación." con "Generar códigos nuevos"; se registra `two_factor.recovery_code_used` y se emite el evento del email | E, I | `login-2fa.e2e › código de recuperación` |
| F10-137 | Una cuenta con la verificación activa | Regenera los códigos tras reautenticarse | Muestra 10 códigos nuevos; cualquiera de los anteriores → 401 `INVALID_TOTP`; el `Banner` de pocos códigos desaparece; `two_factor.recovery_codes_regenerated` en auditoría | I, E | `recovery-codes.int › regenerar` |
| F10-138 | Una cuenta con la verificación activa, sin workspaces que la exijan | Desactiva con contraseña y un código válido | Se borran secreto, códigos y dispositivos recordados; el próximo ingreso no pide código; `two_factor.disabled` en auditoría. Sin código o con uno incorrecto → 401 `INVALID_TOTP` | I, E | `two-factor-disable.int › desactivar` |
| F10-139 | Un miembro de un workspace Completo con `security.require_2fa` encendido | Mira Seguridad y, aparte, llama a `DELETE /api/me/two-factor` | "Desactivar" está en disabled con el `Tooltip` que nombra el workspace y el `Banner` "{workspace} exige la verificación en dos pasos."; la API responde 403 `TWO_FACTOR_REQUIRED_BY_WORKSPACE` | I, E | `two-factor-disable.int › exigida por el workspace` |
| F10-140 | Una cuenta en `/login/2fa` | Toca "¿Perdiste el acceso?" | Se abre el diálogo con el proceso de soporte y "Escribir a soporte" con el asunto prellenado; no hay forma automática de desactivarla desde ahí | E | `login-2fa.e2e › perdí el acceso` |
| F10-141 | Activar, desactivar, regenerar y usar un código de recuperación | Se ejecuta cada acción | Se publica un evento de notificación por cada una (`security.two_factor_enabled`, `…_disabled`, `…_recovery_codes_regenerated`, `…_recovery_code_used`) para la spec de Notificaciones | I | `two-factor-events.int › notificaciones` |
| F10-142 | El `OtpInput` | Se pega "123 456" y después se borra con Backspace | Reparte los 6 dígitos ignorando el espacio y envía; Backspace en una casilla vacía vuelve a la anterior; tiene `autocomplete="one-time-code"` y `inputmode="numeric"` | U | `OtpInput.test › pegar y borrar` |
| F10-143 | 5 presentaciones seleccionadas | Se mueven a "Álgebra" desde la barra de selección y se toca "Deshacer" antes de 15 s | `UndoToast` "Se movieron 5 a Álgebra" visible 15 s (P-176); "Deshacer" devuelve cada una a su carpeta de origen | E | `selection.e2e › mover y deshacer` |
| F10-144 | La galería de plantillas, el panel Temas y el onboarding | Se navega con teclado | Cada grupo de chips, cada grilla de temas y cada grupo de opciones tiene un solo tab stop y se recorre con flechas (`OptionGroup`, P-177); sin la feature, la estrella abre `UpgradeDialog` y la página de plantillas del equipo muestra `UpsellContent` | E | `option-group.e2e › teclado` |

## Patrones de diseño usados

- **Prototype**: "Usar plantilla" y "Duplicar" usan `PresentationCloner`, que copia en profundidad presentación, slides, preguntas, opciones y diseño con IDs nuevos, sin resultados ni colaboradores. Es una sola implementación para los dos casos.
- **Composite**: `Folder` contiene presentaciones y carpetas. Las operaciones de mover y borrar se aplican a todo el árbol, con un límite de 3 niveles de profundidad para no complicar la UI.
- **Strategy (onboarding)**: `OnboardingQuestionFlow` define las preguntas encadenadas según la respuesta anterior (educación o empresa). Agregar un segmento es agregar un flujo, no ramas de `if` en el componente.
- **Soft delete + job programado**: `deletedAt` y el job `purge-trash` diario (reutiliza `JobScheduler` de la Fase 3).
- **Reutiliza**: `BlobStorage` (Fase 2) para las imágenes, `EntitlementPolicy` (Fase 8) para temas propios y plantillas del equipo, y `RealtimeGateway` para aplicar el tema en vivo.

## Contratos

```ts
export const ThemeDto = z.object({ id: z.string().uuid(), name: z.string(), background: z.string(), text: z.string(), optionPalette: z.array(z.string()).length(6), headingFont: z.string(), bodyFont: z.string(), logoUrl: z.string().url().nullable(), builtIn: z.boolean() })
export const TemplateDto = z.object({ id: z.string().uuid(), slug: z.string(), title: z.string(), category: z.string(), slideCount: z.number().int(), previewUrl: z.string().url(), scope: z.enum(['PUBLIC', 'TEAM']) })
export const LibraryQuery = z.object({ folderId: z.string().uuid().nullable(), search: z.string().optional(), sort: z.enum(['UPDATED', 'CREATED', 'NAME', 'AUTHOR']), view: z.enum(['GRID', 'LIST']) })
export const Appearance = z.enum(['SYSTEM', 'LIGHT', 'DARK'])
export const OnboardingAnswers = z.object({ segment: z.enum(['EDUCATION', 'COMPANY', 'PUBLIC_SECTOR', 'NON_PROFIT', 'STUDENT', 'OTHER']), area: z.string().optional(), role: z.string().optional() })
```

## Backend

### Schema (migración `0010_library_templates_themes`)

```ts
folder:       id uuid pk, organizationId → organization, parentId → folder null, name varchar(80), createdBy → user, createdAt
presentation += folderId → folder null, themeId → theme null, deletedAt timestamptz null, trashedFromFolderId uuid null (sin FK; para restaurar, P-159)
theme:        id uuid pk, organizationId → organization null (null = de Tribu), createdBy → user null, name varchar(60), tokens jsonb, logoBlobKey varchar(200) null, sharedWithWorkspaceAt timestamptz null (P-153), createdAt
template:     id uuid pk, slug varchar(80) unique, scope varchar(6), organizationId → organization null, sourcePresentationId → presentation, category varchar(40), title varchar(120), description text, locale varchar(8) (valores de `Locale`), translationGroupId uuid; unique(translationGroupId, locale)
userProfile:  userId pk → user, onboardingCompletedAt null, onboarding jsonb null, preferredLine varchar(10) null, avatarAssetId → asset null, reducedMotion boolean default false, appearance varchar(6) default 'SYSTEM' (R1.18)
twoFactor:    userId pk → user, secretEncrypted bytea, keyVersion smallint, lastAcceptedStep bigint null, enabledAt timestamptz (P-171, P-172)
recoveryCode: id uuid pk, userId → user, codeHash bytea, usedAt timestamptz null, createdAt
trustedDevice: id uuid pk, userId → user, tokenHash bytea, userAgent varchar(200), createdAt, expiresAt
accountSecurityEvent: id uuid pk, userId → user, type varchar(40), ip inet, userAgent varchar(200), createdAt
asset:        id uuid pk, organizationId → organization, blobKey varchar(200), contentType varchar(40), bytes int, createdAt
```

El seed carga los 6 temas de Tribu y unas 12 plantillas públicas en es y en.

### Endpoints

| Método | Ruta | Use case |
|---|---|---|
| GET | `/api/library` | `BrowseLibrary` (carpetas + presentaciones, filtro, orden, búsqueda con `unaccent`) |
| POST / PATCH / DELETE | `/api/folders` · `/:id` | `CreateFolder`, `RenameFolder`, `DeleteFolder` |
| POST | `/api/presentations/:id/move` · `/duplicate` · `/trash` · `/restore` | `MovePresentation`, `DuplicatePresentation`, `TrashPresentation`, `RestorePresentation` (vuelve a `trashedFromFolderId` o a la raíz, P-159) |
| DELETE | `/api/library/trash/:id` | `EraseTrashedPresentation` (solo dueño y solo en la papelera; P-160) |
| GET | `/api/public/templates` · `/:slug` | `ListPublicTemplates`, `GetPublicTemplate` (los consume el SSR) |
| POST | `/api/templates/:id/use` · POST `/api/presentations/:id/save-as-template` | `UseTemplate`, `SaveAsTeamTemplate` (★) |
| GET / POST | `/api/themes` · PUT `/api/presentations/:id/theme` | `ListThemes` (propios, del workspace y de Tribu), `CreateTheme` (★), `ApplyTheme` |
| PUT / DELETE | `/api/themes/:id/workspace-share` | `ShareThemeWithWorkspace` (★ `themes.share_workspace`), `UnshareTheme` (P-153) |
| GET | `/api/library/recents` · `/api/library/trash` | `ListRecents`, `ListTrash` |
| GET / PUT | `/api/me/onboarding` | `GetOnboarding`, `CompleteOnboarding` |
| GET | `/api/me/security` | `GetAccountSecurity` (estado, fecha de activación, códigos sin usar, dispositivos recordados, workspaces que la exigen) |
| POST | `/api/me/two-factor/setup` · `/verify` | `StartTwoFactorSetup` (exige reautenticación reciente; devuelve la URI `otpauth`), `ConfirmTwoFactorSetup` (activa y devuelve los 10 códigos una sola vez) |
| POST | `/api/me/two-factor/recovery-codes` | `RegenerateRecoveryCodes` (reautenticación) |
| DELETE | `/api/me/two-factor` · `/api/me/two-factor/trusted-devices` | `DisableTwoFactor` (reautenticación + código; 403 `TWO_FACTOR_REQUIRED_BY_WORKSPACE`), `ForgetTrustedDevices` |
| POST | `/api/auth/two-factor/verify-totp` · `/verify-backup-code` | Plugin de Better Auth para la sesión pendiente, con `trustDevice` y el límite de intentos de Tribu |
| GET / PATCH | `/api/me` | `GetMyProfile`, `UpdateMyProfile` de la Fase 1, que suman `avatarAssetId`, `reducedMotion` y `appearance` (F10-100, F10-101, F10-119). Sesiones y baja de cuenta: endpoints de la Fase 1 (R1.16, R1.17) |

## Frontend

- **`(marketing)`**:
  - `layout.tsx` con header y footer de marketing;
  - páginas por función y de plantillas con `generateStaticParams` + revalidación cada 1 h;
  - `sitemap.ts`, `robots.ts` y `opengraph-image.tsx` por plantilla.
- **`(app)`**:
  - `AppShell` (barra lateral, header con plan, campana de notificaciones y avatar);
  - `HomePage`, `LibraryPage` (TanStack Table v8 en la vista de lista, dnd-kit para mover a carpetas);
  - `TemplatesModal`, `ThemesPanel`;
  - `OnboardingWizard` con barra de progreso y previews animadas (videos cortos o animación con Motion sobre `SlideCanvas`);
  - `NotFound`.
- **Recursos**: tipografías de los temas con `next/font` (Google Fonts) e imágenes con `next/image` desde `BlobStorage` (loader propio).

## Observabilidad

- **Logs INFO**: `template.used` (slug y origen: público o app), `onboarding.completed` (segmento y paso en que se saltea) y `trash.purged` (cantidad).
- **Métricas**:
  - `tribu.onboarding.funnel` (counter por paso: inicio, paso 1, paso 2, paso 3, creó presentación);
  - `tribu.templates.used` (por slug);
  - `tribu.web.page_views` (por grupo de rutas, para medir el SEO sin un proveedor externo).

## Tests

- **Unitarios**:
  - `PresentationCloner`: copia profunda con IDs nuevos, sin resultados ni colaboradores;
  - `Folder`: límite de profundidad y movimiento sin ciclos;
  - `OnboardingQuestionFlow` por segmento;
  - validación de `continue` (CA7);
  - el sanitizador de SVG elimina scripts y handlers.
- **Integración**:
  - papelera, restauración y purga a los 30 días con `FakeClock` (CA4);
  - la búsqueda con `unaccent` (CA3);
  - aplicar un tema publica `slide.updated` (CA5);
  - subir un archivo de 3 MB da 413 (CA8).
- **E2E**:
  - un visitante anónimo usa una plantilla desde `/plantillas/[slug]`, se registra, completa el onboarding y llega al editor con la copia (CA2);
  - Lighthouse CI sobre `/`, `/funciones/quiz` y `/plantillas` (CA1).

## Verificación

- [ ] Lighthouse CI en verde en las páginas de marketing.
- [ ] Probar `sitemap.xml` y Open Graph con un validador.
- [ ] Recorrer el onboarding completo como educación y como empresa.
- [ ] Mover, duplicar, eliminar y restaurar en grilla y en lista.

## Fuera de alcance

- **Passkeys** (WebAuthn) como segundo factor o como ingreso sin contraseña: después del MVP (P-172).
- **SMS o email como segundo factor**: no se ofrecen; el MVP es solo TOTP + códigos de recuperación (P-172).
- **Recuperación automática** sin códigos: es un proceso manual de soporte.

## Visto en la referencia, sin decidir

Lo que la referencia tiene y Tribu todavía no decidió incluir. No se especifica hasta que Gabriel lo decida.

- **Recientes en la home**: **Decidido: P-156** (carrusel "Recientes"; los resultados nuevos, después).
- **Atajos de IA en la home** ("Empezar con IA", tarjetas con propuestas) y un **asistente de IA** como panel lateral no modal, con navegación por teclado. La IA está fuera del MVP.
- **Importar presentación** (PowerPoint, Keynote o PDF) en el menú "Nueva presentación", como función paga.
- **Otros productos** en el menú "Nueva presentación" (formularios y encuestas recurrentes); Tribu solo tiene "Encuesta" como tipo futuro del filtro.
- **Integraciones** y **Tutoriales** en la barra lateral, y una **Ayuda** en modal con videos y categorías del centro de ayuda.
- **Chat de soporte** flotante en la esquina inferior derecha.
- **Compartir una carpeta**: **Decidido: P-157** (no en el MVP).
- **Destinos "Workspace" y "Compartidas conmigo"** en "Mover a…" (en Tribu, el workspace se comparte, no se mueve: P-24).
- **Carpetas con nombre repetido**: **Decidido: P-158** (se permiten).
- **Restaurar a una carpeta que ya no existe**: **Decidido: P-159** (a Mis presentaciones, con aviso).
- **"Eliminar definitivamente"** desde la papelera: **Decidido: P-160** (con confirmación y cascada de resultados).
- **"Deshacer"** en el `Toast` de eliminar: **Decidido: P-154**. En las acciones masivas (eliminar y mover varios): **Decidido: P-176** (`UndoToast` de 15 s). En el mover de un solo ítem sigue sin decidir.
- **Insertar las slides de una plantilla** en la presentación actual: **Decidido: P-161** (no en el MVP).
- **Más temas de Tribu** (la referencia tiene 12; Tribu decidió 6) y **tema por defecto del workspace**. Compartir un tema con el workspace: **Decidido: P-153** (Completo).
- **Apariencia de la app**: **Decidido: P-162** ("Según el sistema" por defecto, selector en Mi cuenta).
- **"Cerrar sesión en los demás dispositivos"** y **"Eliminar cuenta"**: **Decidido: P-163** (contenido en la Fase 1, R1.16 y R1.17).
- **Columna "Herramienta"**: **Decidido: P-164** (cuando las evaluaciones sean un tipo propio).
- **Resultados nuevos en la home**: quedan para después (P-156).
- **Verificación en dos pasos de la cuenta**: **Decidido: P-171** (opcional para cada usuario, exigible por el Admin de un workspace Completo) y **P-172** (TOTP + 10 códigos de recuperación; passkeys después del MVP).
