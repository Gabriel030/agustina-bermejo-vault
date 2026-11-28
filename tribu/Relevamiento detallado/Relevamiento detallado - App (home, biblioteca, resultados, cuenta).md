---
proyecto: tribu
tipo: relevamiento
estado: vigente (2026-11-27)
---

# Relevamiento detallado — App de Mentimeter (home, biblioteca, resultados, cuenta)

Relevamiento hecho el 2026-11-27 en el Chrome real de Gabriel (cuenta **Free**, workspace "Gabriel's team"), fuera del editor y del modo en vivo. Sirve como referencia para que las specs de Tribu describan cada pantalla con precisión; **no** es para copiar la identidad visual.

**Método y convenciones**
- Medidas tomadas con `getBoundingClientRect()` y `getComputedStyle()`. Viewport de la app: **1600×770 px CSS** (el screenshot sale escalado 0,98). El dominio de resultados (`insights.mentimeter.com`) se midió a **1440×693**.
- Formato de posición: `x,y,ancho×alto` en px CSS, desde la esquina superior izquierda del viewport.
- Colores en hex; `/0.55` = alfa. `tr` = transparente.
- Tipografías propietarias: **MentiDisplay** (títulos) y **MentiText** (todo lo demás).
- Las animaciones de apertura de menús/diálogos terminaban antes de poder leerlas con `document.getAnimations()` (devolvió vacío en todos los casos); la única transición medible fue `0.15s cubic-bezier(0.2, 0, 0, 1)` en ítems del sidebar y filas de tabla.

---

## Tokens observados (resumen transversal)

| Token | Valor | Dónde aparece |
|---|---|---|
| Texto principal | `#171717` / `#302e2c` | Botones, títulos, ítems de sidebar |
| Texto secundario | `#000000/0.55` | Etiquetas de métricas, tabs inactivos, subtítulos de cards |
| Texto deshabilitado | `#c5c3c1` | Botones disabled (Send, Move, flecha de carrusel) |
| Fondo base | `#ffffff` | Body, menús, diálogos |
| Fondo gris de controles | `#f2f1f0` | Botones secundarios, inputs, search |
| Hover de botón gris | `#e8e6e3` | Botón de notificaciones con panel abierto |
| Hover de ítem (menú/sidebar) | `#f8f8fe` (lavanda muy suave) | Ítems de menú, sidebar (`#f8f8fe/0.26`) |
| Seleccionado (opción/fila/card expandida) | `#e1e2fa` (lavanda) | Opción seleccionada en listbox, fila seleccionada, card de resultados expandida, chips top en nube |
| Acento primario | `#5e59b3` (violeta) | Barra activa del sidebar, subrayado de tabs, focus ring, barras de gráficos, borde hover de thumbnails |
| Switch activo | `#6c67cf` | Toggles y radios en Account settings |
| Focus ring | `inset 0 0 0 2px #5e59b3` + `outline 3.9px rgba(142,142,234,0.5)` | Inputs con foco |
| Botón primario oscuro | bg `#302e2c`, texto `#fff`, 14px/600, radio 9999px, alto 40 | "New Menti", "Create folder", "Move to folder", "Preview", "Copy" |
| Botón de upgrade | bg `#3b8552` (verde), texto `#fff`, ícono estrella | "Upgrade", "See plans" |
| Peligro | texto `#802e2d`, bg `#fff3f2` (botón) / `#ffdedd` (badge) | "Delete" en menús, badge "Low" |
| Borde de card/opción | `0.56px #ebeae8` | Cards "Start with AI", pills Live/Form/Pulse |
| Overlay de modal | `#000000/0.55` | Detrás de todos los diálogos |
| Radios | 4 (checkbox), 8 (menú, inputs, ítems), 12 (cards, filas, sidebar), 16 (diálogos), 9999 (botones/pills) | — |
| Badge "Pro"/paywall | Pill verde claro con estrella + texto "Pro" | Funciones pagas en toda la app |

---

## Navegación global

### Layout general (todas las pantallas `/app/*` salvo el área de resultados)

| Zona | Posición | Contenido |
|---|---|---|
| **Banner de plan** (franja negra) | 0,0, ancho completo × 72 | Texto "Unlock unlimited participants to reach more people." + botón verde **Upgrade** (395,16,123×40) a la izquierda; a la derecha, contador **"1/50 Participants this month"** con barra de progreso y botón "?" (1552,22,16×16, aria-label "Description"). Solo aparece en plan Free. |
| **Sidebar** | 0,72, 280×698 (`<nav>`), con scrollbar propia | Logo (32,96,216×56 → `/app/home`), botón **New Menti +** (32,176,134×40), navegación principal, sección del workspace, links secundarios |
| **Top bar del contenido** | Fila a y≈104 | Search global (346,106,497×40) a la izquierda; a la derecha **AI Assistant** (142×40, pill gris), **notificaciones** (40×40 círculo gris, punto rojo si hay sin leer) y **avatar** (40×40, iniciales "GA" sobre verde claro) |
| **Contenido** | x≈344 en adelante, ancho ≈1192 | Página |
| **Chat de soporte** | Esquina inferior derecha, círculo oscuro 40×40 | Intercom ("Open support chat") con punto rojo de notificación |

La top bar **varía por página**: en Trash, Workspace, Shared templates, Shared with me no aparece "AI Assistant"; en Trash y páginas de settings tampoco aparece el search. En My Mentis el search del top bar se reemplaza por uno local ("Search my Mentis").

### Sidebar — ítems

| Control | Ubicación | Estilo | Estados | Acción / Ruta |
|---|---|---|---|---|
| New Menti + | 32,176,134×40 | Botón oscuro pill, 14px/600 blanco | — | Abre menú de creación (ver más abajo) |
| Home | 32,240,216×36 | 16px/400 `#302e2c`, radio 12, padding 8/12, ícono de casa | **Activo**: barra vertical 2×16 `#5e59b3` a la izquierda (x=32) y texto en negrita; **hover**: bg `#f8f8fe/0.26`; transición 0.15s | `/app/home` |
| Recents | 32,276,216×36 | Ídem, ícono de reloj | Ídem | `/app/recents` |
| My Mentis | 32,311,216×36 | Ídem, ícono de persona | Ídem | `/app/dashboard` |
| Shared with me | 32,347,216×36 | Ídem, ícono de bandeja | Ídem | `/app/shared-with-me` |
| (Rótulo) "Gabriel's team" | y≈420 | Texto chico gris | — | Nombre del workspace |
| Workspace Mentis | 32,455,216×36 | Ídem | Ídem | `/app/workspace` |
| Shared templates | 32,491,216×36 | Ídem | Ídem | `/app/shared` |
| Templates | 32,620,216×33 | Ítem secundario sin ícono | Ídem | `/app/templates-modal` (abre modal) |
| Integrations | 32,653,216×33 | Ídem (es `button`) | Ídem | Abre modal Integrations |
| Tutorials | 32,686,216×33 | Ídem | — | Link externo (Vimeo showcase) |
| Help | 32,719,216×33 | Ídem (`button`) | — | Abre modal Help |
| Trash | 32,751,216×33 | Ídem | Ídem | `/app/trash` |

### Mapa de rutas observado

| Ruta | Pantalla |
|---|---|
| `/app` → redirige a `/app/home` | Home |
| `/app/recents` | Recents |
| `/app/dashboard` (+ `?types=form|live|pulse`, `?search=…`) | My Mentis |
| `/app/folder/{id numérico}` | Carpeta |
| `/app/shared-with-me` | Compartido conmigo |
| `/app/workspace` | Workspace Mentis (paywall en Free) |
| `/app/shared` | Shared templates (paywall en Free) |
| `/app/templates-modal` | Galería de templates (modal sobre la página) |
| `/app/trash` | Papelera |
| `/app/settings` | Account settings |
| `/app/billing` | Billing |
| `/app/workspace-settings/general|permissions|security` | Ajustes del workspace |
| `/app/manage-members` | Miembros |
| `/app/presentation/{id}/edit` | Editor (fuera de alcance) |
| `/app/presentation/qr-code/{base64}` | Descarga del QR |
| `/app/new` | Nueva Live (desde carpeta) |
| `https://insights.mentimeter.com/{id}?tab=highlight|questions|participants` | Resultados (dominio aparte) |
| `https://form.mentimeter.com/…`, `https://pulse.mentimeter.com/…` | Productos Form y Pulse (dominios aparte) |
| `/plans` | Página pública de precios |

No hay breadcrumbs globales; solo dentro de carpetas ("My Mentis / [Carpeta]") y en resultados (flecha atrás + nombre).

### Menú de perfil (avatar)

- **Cómo se llega**: clic en el avatar (1511,104,40×40).
- **Panel**: `role=menu`, 1269,156,282×423, bg blanco, radio 8.
- **Contenido**: nombre + badge "Free", email; card verde claro con texto de upsell y botón **Upgrade** (verde, 87×32); luego ítems de 250×38 (14px/400 `#171717`, radio 8, hover `#f8f8fe`).

| Control | Acción |
|---|---|
| Upgrade | `/plans` |
| Account settings | `/app/settings` |
| Billing | `/app/billing` |
| Workspace settings | `/app/workspace-settings` |
| Manage members | `/app/manage-members` |
| Log out | Cierra sesión (texto en rojo `#802e2d`; no se probó) |

Cierra con Escape o clic afuera.

### Panel de notificaciones

- **Cómo se llega**: botón campana (1459,104,40×40). Con el panel abierto, el botón pasa a bg `#e8e6e3`.
- **Panel**: `role=dialog`, 1091,156,408×189 (alto según contenido), blanco, radio 8, anclado bajo la campana alineado a la derecha.
- **Contenido**: título "Notifications" + acción "✓ Mark all as read" a la derecha; lista de ítems con avatar (iniciales), punto rojo de no leído a la izquierda, texto "X commented on **[Menti]**." y tiempo relativo ("15 hours ago").
- **Empty state**: no se observó (había una notificación).

### AI Assistant (panel lateral)

- **Cómo se llega**: botón "AI Assistant" (pill gris con ícono de destello violeta).
- **Panel**: `role=dialog` flotante a la derecha, 748,80,820×658, borde 0.56px `#ebeae8`, radio 12. No bloquea el resto de la página.
- **Cabecera**: selector "New chat ⌄" (historial), botón "+" (nuevo chat, deshabilitado si está vacío), "×" cerrar.
- **Cuerpo**: badge "Beta", disclaimer ("AI can make mistakes… Your data is not used to train models."), tarjeta de onboarding "Welcome back, Gabriel. What do you want to create?" con 4 opciones numeradas (1–4: "Make my presentation interactive", "Build a feedback form", "Schedule a weekly pulse check", "Help me figure out what I need"), botón "Skip" y ayuda de teclado "↑ ↓ to navigate · Enter to select · Esc to skip".
- **Pie**: textarea "Start typing…" (758×40) + botón adjuntar "+" ("Attach Mentis or files") + enviar.
- **Atajos**: ↑/↓, Enter, Esc dentro de la tarjeta de opciones.

### Modal Help

- **Cómo se llega**: sidebar → Help.
- **Modal**: 440,64,720×553, radio 16, overlay `#000/0.55`, botón cerrar círculo 40×40 arriba a la derecha.
- **Tabs** (3 de 203×52, texto 16px/400): **Get started** (video "How to Create your first Menti"), **How to** (lista de videos de YouTube con miniatura a la izquierda, título y descripción a la derecha), **Help center** ("Feeling stuck?" + botón oscuro "Go to Help Center" + grilla 2 columnas de categorías con ícono: Getting started, Creating presentations and questions, Presenting, How to vote, After the presentation, Pricing and payment information…).
- **Tab activo**: subrayado violeta `#5e59b3` hecho con `box-shadow: inset 0 -4px 0 0` (no con border).

### Modal Integrations

- **Cómo se llega**: sidebar → Integrations.
- **Modal**: 320,64,960×642, radio 16.
- **Layout**: título "Integrations"; columna izquierda con navegación tipo acordeón: "Explore" (activo, con barra violeta), "AI tools" (badge "New"), "Presentation", "Video call", "Chat tools", "LMS" (cada uno con chevron ⌄). Columna derecha: "Bring Menti into the tools you already use" / **"Connect with your favorite tools"** + fila de logos circulares (Copilot, PowerPoint, ChatGPT, Teams, Claude, Canvas/Moodle, Zoom) + card lavanda de promoción de Pulse con mini‑gráfico y botón "Create Pulse". Botón "Request integration" abajo a la derecha.
- Integraciones listadas: Copilot, Claude, ChatGPT, PowerPoint, Zoom, Microsoft Teams, Canvas, Moodle, Blackboard, D2L Brightspace.

### Contador de participantes (banner)

- "1/50 Participants this month" con barra de progreso fina; el "?" (16×16) no mostró tooltip al hover (probablemente abre un popover al clic; no se probó).

---

## 1. Home (`/app/home`)

**Propósito**: punto de entrada; crear algo nuevo (con IA o desde cero), retomar lo reciente y descubrir templates.

### Layout

| Zona | Posición | Contenido |
|---|---|---|
| Saludo | H1 532,208,800×50 | "Welcome back, Gabriel" — MentiDisplay 36px/400 `#171717`, centrado |
| Prompt de IA | textarea 498,318,828×68, bg gris, radio 12 | Placeholder "What would you like to create?" (label oculto "Ask Menti AI"); botón enviar circular 32×32 abajo a la derecha, deshabilitado vacío (`#c5c3c1` sobre `#f2f1f0`). Debajo, nota chica "AI can make mistakes. Make sure to review your draft." |
| Start with AI | Encabezado colapsable 486,447,892×27 con chevron | Grilla 2×2 de cards 440×54 (bg blanco, borde 0.56 `#ebeae8`, radio 8, ícono a la izquierda, texto `#000/0.55`): "Kick off your meeting with a Word cloud", "Track your team's confidence with a Pulse", "Get feedback after any session with a Form", "Make your next meeting fun with a Quiz" |
| Or start from scratch | y≈649 | Tres pills con ícono: **Live** (77×35), **Form · Beta** (122×35), **Pulse · Beta** (124×35); bg blanco, borde `#ebeae8`, radio 9999 |
| Recently viewed | H2 16px/600 a y≈736 | Carrusel horizontal de cards (279×191; 279×215 si tienen línea extra "Results available") con flechas "Scroll backward/forward" (32×32 círculo gris; la de atrás disabled al inicio). Paginación "Page 1 of 2" (solo lectores de pantalla). |
| New results | (apareció en una segunda visita) | Sección de resultados nuevos (no relevada en detalle) |
| Popular features | H2 a y≈1084, bloque con bg gris claro | 6 tiles 166×200 radio 16 con ilustración geométrica grande: Word clouds, Polls, Open-ended questions, Scales questions, Ranking questions, Pin on Image questions |
| Popular Live templates | H2 a y≈1416 | Carrusel de cards de templates (≈298 px de paso) con botón oscuro "Preview" 98×40 al hover, título y "N slides"; link "See all templates" (pill transparente 139×32) + flechas |

### Card de Menti (Recently viewed / Recents / grilla de My Mentis)

| Parte | Detalle |
|---|---|
| Thumbnail | Render real de la primera slide, radio 12, borde fino; **hover**: borde 2px `#5e59b3` alrededor del thumbnail |
| Badge de compartido | Al hover aparece "Shared with 1 person" (ícono de personas) arriba a la derecha del thumbnail |
| Fila inferior | Ícono del producto (Live/Form/Pulse) + título truncado + botón "⋯" (24×24) |
| Línea extra | "▣ Results available" (link "Go to results" a insights) cuando hay respuestas |
| Clic en la card | Live → `/app/presentation/{id}/edit`; Form → `form.mentimeter.com/editor/{id}`; Pulse → `pulse.mentimeter.com/app/pulse/{id}` |

### Menú "New Menti"

- `role=menu`, 32,221,480×246, bg blanco, radio 8, padding 8, anclado bajo el botón.
- Fila de 3 tiles 143×134 (radio 8, padding 8/20/8/8): **Live** "Make a presentation", **Form** (badge Beta) "Share a quick survey", **Pulse** (badge Beta) "Post a recurring check-in", cada uno con ícono de color.
- Separador + ítem ancho **Import presentation** (432×42) con badge verde de estrella (función paga). Hover: bg `#f8f8fe`, texto `#101010`. No mostró tooltip.

### Menú "⋯" de una presentación (igual en Home, Recents y My Mentis)

`role=menu`, 300×573, radio 8, se abre hacia arriba/abajo según espacio. Ítems 268×38, 14px/400, agrupados con separadores:

| Grupo | Ítem | Resultado observado |
|---|---|---|
| Presentar | Present | (no probado) |
| | Present in Teams | (no probado) |
| | Open Mentimote | Badge verde de upgrade (pago) |
| | View results | Link a `insights.mentimeter.com/{id}` |
| Compartir | Invite to collaborate | Abre diálogo "Collaborate on this Menti" |
| | Share with participants | Abre diálogo "Participant sharing options" |
| Gestión | Rename | (no probado) |
| | Move to… | Abre diálogo "Move …" |
| | Duplicate | (no probado, prohibido duplicar) |
| Peligro | Delete | Texto `#802e2d` (no probado) |
| Pie | Avatar + "Live created 15 hours ago by Gabriel Antonietti. Last edited 6 hours ago." | Metadatos, no clickeable |

---

## 2. Diálogo "Collaborate on this Menti" (Invite to collaborate)

- **Cómo se llega**: menú ⋯ → Invite to collaborate.
- **Modal**: 550,64,500×462 (crece a 500×583 al enfocar el input), radio 16, overlay oscuro, botón cerrar 40×40 gris.
- **Estado inicial**:
  - Título "Collaborate on this Menti".
  - Banner verde claro: "You can invite others to comment. To edit together, all collaborators need to be on Pro." + botón verde **See plans** (110×32).
  - Input "Enter email or workspace member" (403×40, bg gris, radio 8).
  - "2 people have access to this Menti" + lista: avatar, nombre, email, y a la derecha el rol ("Owner" fijo para el dueño; dropdown "Can comment ⌄" para los demás).
- **Estado al enfocar el input** (el diálogo se expande):
  - Input se achica a 265×40 con focus ring violeta; a su derecha aparece selector de rol **"Can edit ⌄"** (130×40, gris, radio 12).
  - Textarea "Add your message (optional)" (419×100, gris, radio 8).
  - Chips de mensaje rápido (pills gris 36 de alto, 14px/600): "Can you review this? 🔎", "Please take a peek 👀", "Thoughts? 💭", "What do you think? 🤔".
  - Pie: **Cancel** (transparente) + **Send** (deshabilitado hasta que haya email válido).
- **Dropdown de rol de un colaborador**: `menuitemradio` 140×36: Can edit / **Can comment** (seleccionado, bg `#f8f8fe`) / Can view / **Remove access** (rojo).
- No se envió ninguna invitación.

## 3. Diálogo "Participant sharing options" (Share with participants)

- **Cómo se llega**: menú ⋯ → Share with participants.
- **Modal**: 550,64,500×642, radio 16, con scroll interno.

| Sección | Controles | Notas |
|---|---|---|
| Participation link | Link "Customize" (texto 14px/600) a la derecha del título; input de solo lectura con la URL (330×40, gris, ícono de cadena); botón oscuro **Copy** (82×40) | Customize no se probó |
| QR code access | Texto descriptivo + link **Download** | Descarga PNG en `/app/presentation/qr-code/…` (no se descargó) |
| Set access code expiration | Texto con el código ("The code 7755 5238 expires in 2 days") + dropdown **2 days ⌄** | Opciones: 2 days (seleccionado) / 7 days / 14 days |
| Enable participation | Switch (48×28, violeta, activo) | "Anyone with the link, voting code, or QR code can join…" |
| Embed slides | Link "Copy code" | Código de embed con resultados en vivo |
| Access level | Botón "Public (open for participants)" con candado/estrella | En Free abre **popover de paywall** oscuro (bg `#120d0a`, 330×218, radio 12): "Presentation access — With a free account, participants can request the results after the presentation. Upgrade to control who can see the data." + botón verde "See plans" + "×". Link "Copy link" a la derecha |

## 4. Diálogo "Move …" (Move to…)

- **Modal**: 440,64,720×355, radio 16. Título `Move "Quiz de capitales"`.
- **Árbol de destinos** (filas 600–640×38–40, radio 8):
  - **My Mentis** + pill lavanda "Current location" + chevron para expandir/colapsar.
  - Subcarpetas indentadas con ícono de carpeta amarilla (ej. "[Relevamiento]").
  - **Workspace** (badge verde de pago) y **Shared with me** (badge verde de pago).
- Pie: **Cancel** + **Move** (deshabilitado hasta elegir un destino distinto al actual).

---

## 5. My Mentis — biblioteca (`/app/dashboard`)

**Propósito**: biblioteca personal con carpetas, búsqueda, filtro por producto, orden y acciones en lote.

### Layout

| Zona | Posición | Contenido |
|---|---|---|
| Título | 344,183,124×31 | "My Mentis" MentiDisplay 28px/400 (es un link de breadcrumb, `aria-current`) |
| Acciones izquierda | 344,245 | **New folder** (135×40, pill gris con ícono de carpeta) |
| Search local | 1248,245,288×40 | "Search my Mentis", bg `#f2f1f0`, radio 8, lupa a la izquierda y botón "×" (Close search) a la derecha |
| Toolbar de vista | y≈301 | **Filter** (68×40, gris, radio 8, ícono embudo); en grilla además **Sort by** (combobox 115×40, "Last modified ⇅"); toggle **Grid view / Table view** (32×32 cada uno; activo con bg `#f8f8fe` y borde) |
| Contenido | 344,365,1192×… | Tabla o grilla |

### Vista tabla

- Contenedor con `role=row`; encabezado 1192×48, filas **1175×64**, bg blanco, radio 12, sin bordes entre filas.
- **Columnas** (ancho): checkbox 48 · **Name** 390 · **Tool** 160 · **Last edited** 216 (con flecha de orden ↓) · compartido 152 ("👥 1 person") · resultados 176 ("▣ Results available") · acciones 50 (⋯).
- **Encabezados ordenables**: botones pill 14px/600 ("Sort table in ascending order on property Name/Tool/Last edited"). Por defecto, Last edited descendente.
- **Hover de fila**: bg `#f7f6f5/0.9` (gris cálido), transición 0.15s; aparecen el checkbox y el botón ⋯ (ocultos sin hover).
- **Fila seleccionada**: bg `#e1e2fa/0.9` (lavanda), checkbox violeta `#5e59b3`.
- **Columna Tool**: "Menti Live", "Menti Form · Beta", "Menti Pulse · Beta".
- **Last edited**: relativo ("31 seconds ago", "6 hours ago") y fecha absoluta para lo viejo ("October 26, 2024").
- Paginación por scroll infinito ("Loading more..."). En grilla el contador mostraba "Mentis (11)".

### Barra de selección múltiple

- Aparece **anclada al pie del área de contenido** al marcar ≥1 checkbox: 344,600,1192×90, bg blanco, borde superior 1.67px `#ebeae8`.
- Izquierda: checkbox "Deselect all items" (estado indeterminado/violeta) + "1 selected".
- Derecha: **Delete** (89×40, texto `#802e2d` sobre `#fff3f2`) + **Move to folder** (138×40, oscuro).
- Checkbox de encabezado "Select all the selectable items in the table" (20×20, borde `#c5c3c1`, radio 4).

### Vista grilla

- 3 columnas de cards 365×240 (264 con línea "Results available"), gap horizontal 40, vertical ≈55.
- Rótulo de sección "Mentis (11)" 14px/600.
- Card: igual a la de Home (thumbnail con borde violeta 2px al hover; ícono + título + ⋯).

### Filter (menú)

- `role=menu` 118×174 bajo el botón: radios **All tools** (seleccionado, bg `#f8f8fe`) / Menti Live / Menti Form / Menti Pulse.
- Al elegir uno: la URL pasa a `?types=form`, el botón cambia a **"Filter: Menti Form"** (142×40) con borde violeta, y la lista se filtra.

### Sort by (solo en grilla)

- `role=listbox` 159×218: **Last modified** (seleccionado, bg `#e1e2fa`) / Last created / Name / Created by / Tool.

### Search local

- Filtra en vivo (debounce < 1,2 s), sincroniza `?search=…` en la URL. Busca en títulos, carpetas y preguntas.
- Focus: bg pasa a blanco + ring violeta.
- **Empty state de búsqueda**: se ocultan New folder/Filter/tabla; ilustración de línea (dos figuras, una con "?") + **"We tried our best, but found nothing"** + "You can search for presentations, folders or questions in presentations."

### New folder (diálogo)

- Modal 440,245,720×280, radio 16. Título "Create new folder".
- Input "Folder name" (656×40) con contador a la derecha (100 → 86 al escribir 14 caracteres) y texto oculto "100 characters left" para lectores de pantalla. Foco automático con ring violeta.
- Pie: **Cancel** (gris) + **Create folder** (oscuro; no se veía deshabilitado con el campo vacío — no se probó la validación).
- **Resultado**: toast arriba al centro (x≈680, y≈20) "× Created [Relevamiento]" (fondo lavanda, 14px), dura ~2–3 s; la carpeta aparece primera en la lista con ícono amarillo, nombre + "0 Mentis" en gris, "1 second ago".

### Menú ⋯ de carpeta

- 185×212: **Share** / **Rename** / **Move to folder** / **Delete** (rojo).

### Carpeta (`/app/folder/{id}`)

- Breadcrumb como título: "My Mentis" (gris `#000/0.55`, link) " / " "[Relevamiento]" (`#171717`, actual), ambos 28px.
- Acciones: **New Live** (→ `/app/new`), **New Form**, **New Pulse** (pills grises 44 de alto con ícono) + **New folder** (subcarpetas permitidas).
- **Empty state**: ilustración de carpetas con una araña + **"Looks like this folder is empty"** + "Move an existing Menti to this folder, or select "New Menti" to add a Menti right here."

---

## 6. Recents (`/app/recents`)

- Título "Recents" + subtítulo "Mentis you've created or opened in the last 6 months".
- Toggle grilla/tabla a la derecha (grilla por defecto). Sin search, filtro ni New folder.
- Cards iguales a My Mentis (grilla 3 columnas).

## 7. Shared with me (`/app/shared-with-me`)

- Título "Shared with me". Top bar con search global; sin AI Assistant.
- **Empty state**: ilustración de figura con telescopio y estrellas + **"Nothing here yet"** + "Any Menti shared with you will show up here."

## 8. Trash (`/app/trash`)

- Título "Trash". Top bar sin search ni AI Assistant.
- **Empty state**: ilustración de bandeja/tacho + **"No presentations deleted yet"** + "Items in trash are removed after 30 days." (retención de 30 días).
- La vista con ítems no se pudo ver (no se borró nada).

## 9. Workspace Mentis (`/app/workspace`) — paywall

- Título "Gabriel's team" + avatar del workspace; subtítulo "Mentis shared with everyone in your team."
- Bloque de upsell en 2 columnas: ilustración (card verde claro con avatares "JD AL KP EM + Invite" y miniaturas) + badge "★ Pro", título **"Upgrade to co-create and share Mentis with your team"**, 3 beneficios con ícono ("One home for your team Mentis", "Share your Mentis and get inspired by others", "Edit and present together with your peers") y botón verde **See plans**.

## 10. Shared templates (`/app/shared`) — paywall

- Misma plantilla de upsell: "★ Pro" + **"Upgrade to create shareable team templates"** + beneficios ("Create templates with your content and branding", "Share your favorite templates with your team", "Save time and keep your team Mentis consistent") + "See plans".

---

## 11. Galería de templates (`/app/templates-modal`)

- **Cómo se llega**: sidebar → Templates, o "See all templates" en Home.
- **Modal**: 260,64,1080×642, radio 16, botón cerrar gris 40×40.
- **Tabs** superiores (52 de alto): **Mentimeter templates** (activo, subrayado violeta) / **Workspace templates** + badge "Pro".
- **Categorías**: chips tipo radio (pills 46 de alto, radio 9999, 16px). Seleccionado: bg `#f8f8fe` + borde 1px `#5e59b3` (vía box-shadow). No seleccionado: borde 1px `#dedcd9`. Hover: borde violeta.
  - Visibles: Check-ins & Icebreakers (default), Training & Evaluation, Workshop & Brainstorming, Feedback & Reflection, Plan & Prioritize, Events & Town Halls, **More categories** (botón).
  - "More categories" expande en el lugar (no es menú): Classroom Assessments, Formative Assessments, Check-ins & Icebreakers (educación), Faculty & Staff Meetings, Student Services, Feedback & Reflection; el botón pasa a "Fewer categories".
- **Grilla**: 3 columnas de cards ≈325×255: thumbnail de la primera slide (fondos pastel variados) + título + "N slides". Hover: borde violeta + botón oscuro **Preview** centrado sobre el thumbnail.
- **Vista Preview** (dentro del mismo modal): "← Back", "N slides", título, descripción breve + 3 viñetas de uso, botón oscuro **Use template** (159×52) a la izquierda; a la derecha, columna con scroll de todas las slides renderizadas. "Use template" no se clickeó (crearía una presentación).
- **Workspace templates** (Free): mismo bloque de upsell que Shared templates.

---

## 12. Resultados (`insights.mentimeter.com/{id}`)

**Propósito**: análisis post‑sesión de una presentación. Vive en un dominio aparte, con su propio header (sin sidebar).

### Header (alto 63)

| Control | Ubicación | Estilo | Acción |
|---|---|---|---|
| ← Back to My Mentis | 8,12,40×40 | Círculo transparente | Vuelve a `/app/home` |
| Nombre de la presentación | a la derecha de la flecha | 14px | — |
| Tab **Create** | 648,0,44×63 | `#000/0.55` | Link al editor |
| Tab **Results** + badge "1" | 708,0,75×63 | 14px/600 `#171717`; badge gris 24×24 radio 16; subrayado `inset 0 -3px #5e59b3` | Actual. El "1" no abrió nada al clic (posible contador de sesiones; no hay historial de sesiones visible en Free) |
| **Export results** | 1288,16,136×32 | Oscuro pill + ícono descarga + badge verde de estrella | Abre menú de export |

El contenido va en un panel blanco con radio, sobre fondo gris `#f2f1f0` (16 px de margen).

### Sub‑tabs (control segmentado)

- Contenedor 546,128,333×48, bg `#f2f1f0`, radio 9999. Tabs 40 de alto, 14px/600: **Highlight** / **Questions** / **Participants · 1**. Activo: pill blanca, texto `#302e2c`, con un subrayado corto violeta bajo el texto. Inactivo: `#000/0.55`.
- Cambia `?tab=highlight|questions|participants` en la URL.

### Highlight

- Título "Your executive summary is ready" (MentiDisplay 20px) + botón oscuro **Share** (87×32; al clic quedó en estado de carga gris ~1 s y no abrió diálogo visible — probable copia de link o share nativo, no verificado).
- **Acordeón de métricas** (840 de ancho, cada fila 128 de alto, bg lavanda muy claro, radio en el contenedor): etiqueta 16px/600 `#000/0.55` + número grande MentiDisplay 48px/400 + badge a la derecha + chevron.
  - **Engagement rate** "33%" + badge **Low** (rojo: texto `#802e2d`, bg `#ffdedd`). Expandido: gráfico de barras "Engagement rate per question · 1 participant" (barras violeta `#5e59b3`, 24 de ancho, radio superior 5, una por pregunta, numeradas 1–12; cada barra es botón "Go to question N") + nota explicativa del cálculo.
  - **Correct quiz answers** "100%" + badge "1 player" (gris). Expandido: "Quiz leaderboard · Sorted by score" con barras horizontales por jugador y puntaje (1,779).
  - **Total contributions** "4". Expandido: "Contributions by type" (Responses 4 · 100%).
  - Solo una fila expandida a la vez; la expandida toma bg `#e1e2fa`.

### Questions

- Título "Questions"; un bloque por pregunta con ícono del tipo + título; a la derecha chip "👤 1/1" (respondieron/participantes), chip verde "100% correct" en quiz, y dos botones verticales 40×40: **Compare with another question** y **Download screenshot**.
- **Opción múltiple/quiz**: barras horizontales violeta con eje 20–100 %; cada opción con chip ✓ verde (correcta) o × rojo (incorrecta) y el conteo.
- **Nube de palabras**: ranking por frecuencia en 3 niveles: "Most popular" (chip lavanda `#e1e2fa`, palabra 28px), "Also prominent" (lavanda, 20px), "Other responses" (chips grises `#f2f1f0`, 18px); cada chip tiene el conteo en un segmento a la derecha. Lo de frecuencia 1 se atenúa y hay **Show more**.
- **Compare** (popover 280×~130): "Compare · Beta" + "×" + combobox "Select a question to compare with".

### Participants

- Encabezado "Participants" + chip "Anonymous session".
- Dropdown **Sort participants** (160×40): **Participant** (seleccionado) / Most engaged.
- **Tabla con columnas tipo card** (≈202 de ancho, encabezado 16px/700): Participant (avatar "P1" + "Participant 1") · **Engagement** (columna resaltada en lavanda, mini barra segmentada + "33%") · una columna por pregunta con su ícono (respuesta correcta en chip verde con ✓; texto libre en lista).
- Fila de totales al pie: "1 participant", "33% avg", "100% answered" por pregunta.

### Export results (menú)

- `role=menu` 280×202 alineado a la derecha del botón:
  - **Spreadsheet (XLSX)** (no se clickeó).
  - Card informativa gris: "PDF downloads have moved — All slides (PDF) and Choose slides are now available in Create." + link "Go to Create →".

---

## 13. Account settings (`/app/settings`)

- **Layout propio de settings**: sidebar distinto con "← Back to home"; grupo **My profile** (Account settings, Billing) y **My workspace** (Workspace settings → General / Permissions / Security indentados; Manage members); Help abajo. El activo usa la misma barra violeta.
- Contenido centrado (x≈578, ancho ≈708). Título "Account settings" MentiDisplay 28px.
- **Secciones en acordeón** (título 18–20px + chevron en círculo 40×40; resumen gris debajo cuando está colapsada):

| Sección | Resumen colapsado | Contenido expandido |
|---|---|---|
| Name & image | "Logged in as …" + avatar | Input "Name" (574×40) + **Save name**; dropzone "Drag and drop or Click to add an image" (280×73, borde punteado) |
| Email + badge "Unverified" | "Verify your email here." (link) + email | Texto: cuenta Google, para cambiar email hay que crear contraseña vía "here" (`/auth/reset_passwords`) |
| Password | "You haven't created a password yet…" | Link "here" |
| In-app notifications | "All in-app notifications are turned on" | Card "Notify me about" con 4 switches violeta (48×28): Workspace changes & requests, Comments & replies, Presentation results, Changes to my access rights |
| Email notifications | "All email notifications are turned on" | Switches: Comments & replies, Presentation results |
| Appearance | "You're currently using light mode." | 3 opciones radio (filas 479×56, radio a la derecha `#6c67cf`): Light mode / Dark mode / System preferences |
| Language + badge "New" | "Your language: English" | Combobox "Change language" (gris, radio 12) |
| Log out everywhere else | — | Botón "Log out everywhere else" |
| Delete account | "Your account will be permanently deleted. Are you sure?" | Botón "Delete account" |

No se cambió ningún valor.

## 14. Billing (`/app/billing`)

- "Billing" + bloque **"You're on our Free plan"** con texto de upsell y botón verde **★ Upgrade** a la derecha.
- "Billing history" — empty state textual: "When you purchase a subscription, your billing history will show up here".

## 15. Workspace settings

- **General**: "Workspace name" (input gris "Add a name for your workspace" + ayuda + botones **Save** / **Undo** deshabilitados hasta editar); "Workspace logo · Pro" y "Default theme · Pro" atenuados (deshabilitados) con texto explicativo y "Learn more". Secciones separadas por divisores.
- **Permissions**: banner "Take control of your workspace" + Upgrade; bloques: Manage Email Domains, **Workspace Discovery** (estado actual "Discoverability is turned off…"; opciones "Discoverable to workspace email domains · Basic" y "Requires admin approval · Basic"), **Invite link control** (link apagado + Copy), **Member permissions** ("Control member visibility · Pro", "Manage groups · Enterprise", "Add collaborators · Enterprise") con "Learn more" / "Contact sales".
- **Security**: Identity management → Domain control, Connect SCIM, Workspace SSO, Participant SSO — todos con badge **Enterprise**, texto "You need to be on an Enterprise plan…" y botones "Contact sales" / "Learn more".

## 16. Manage members (`/app/manage-members`)

- Acciones arriba a la derecha: **+ Invite** (oscuro) y **Export list** (gris, badge verde de pago).
- Search "Search members by name or email" (gris) + **Filters** a la derecha.
- Tabla: **Name ↑** (avatar con corona de dueño, nombre + email) · ícono de presentaciones (conteo "11") · **Last activity** · **Role** ("Owner" + fecha).
- **Diálogo Invite to workspace** (720×400): input "Separate emails with space" + botón **Invite** (deshabilitado vacío); sección "Workspace invite link" con URL atenuada, "Copy link" deshabilitado y aviso "Invite link is currently disabled" + link "⚙ Enable in workspace settings ›". No se invitó a nadie.

## 17. Plans (`/plans`, sitio público)

- Fuera de la app: header del sitio de marketing (Product, Solutions, Enterprise, Resources, Pricing, Talk to sales + botón violeta "Go to home").
- Hero "PLANS THAT GET PEOPLE TALKING." (tipografía condensada en mayúsculas, "TALKING." en violeta).
- Toggle segmentado: **Individuals and Business** (activo, negro) / Teachers or students.
- 4 columnas de planes (cards con borde, radio ≈16; Pro resaltado con fondo lavanda):

| Plan | Precio | CTA | Diferenciales listados |
|---|---|---|---|
| Free | $0 USD | "Current plan" (deshabilitado) | Menti AI, 50 participantes/mes (ilimitados una vez por mes), múltiples tipos de pregunta, insights |
| Basic | $14 USD por presentador/mes, anual | "Upgrade to Basic" (outline) | Participantes ilimitados, importar slides (PPT/Keynote/PDF), exportar resultados (Excel/PDF) |
| Pro ★ | $28 USD por presentador/mes, anual | "Upgrade to Pro" (violeta lleno) | Diseño/branding, colaboración de workspace, co‑edición, control desde el teléfono (Mentimote) |
| Enterprise | Custom | "Learn more" | SSO, verificación de participantes, SCIM, onboarding a medida, insights del workspace |

No se clickeó ningún CTA.

---

## Patrón de paywall (transversal)

Se repite en toda la app y conviene especificarlo como un patrón único:
1. **Badge de estrella verde** junto a una acción paga (Import presentation, Open Mentimote, Export results, Export list, destinos Workspace/Shared with me en Move).
2. **Badge "Pro"/"Basic"/"Enterprise"** junto a títulos de secciones de settings, que se muestran atenuadas.
3. **Popover oscuro** con título, explicación de 1–2 líneas y botón verde "See plans" (Access level).
4. **Página de upsell** de 2 columnas (ilustración + "★ Pro" + título + 3 beneficios + "See plans") cuando toda la sección es paga (Workspace, Shared templates, Workspace templates).
5. **Banner superior persistente** con contador de participantes del mes.

---

## Hallazgos para Tribu

1. **Biblioteca con dos vistas y estado en la URL**: tabla (default en My Mentis) y grilla; filtro (`?types=`) y búsqueda (`?search=`) viven en la URL, lo que permite compartir/recargar la vista. Conviene replicarlo.
2. **Acciones ocultas hasta el hover** (checkbox y ⋯ en filas): limpio visualmente, pero en Tribu hay que asegurar accesibilidad por teclado y en touch (mostrar siempre en mobile).
3. **Barra de acciones en lote** anclada abajo con solo dos acciones (Delete + Move to folder). Simple y suficiente para una primera versión.
4. **Menú ⋯ agrupado por intención** (Presentar / Compartir / Gestionar / Peligro) con metadatos de autor y fechas al pie: buen modelo para el menú contextual de Tribu.
5. **Separación entre "colaborar" (editores) y "compartir con participantes" (audiencia)**: dos diálogos distintos. El de colaboración tiene roles Can edit / Can comment / Can view / Remove access y mensajes rápidos predefinidos.
6. **Código de acceso con vencimiento configurable** (2/7/14 días) + switch para habilitar participación + QR descargable + embed: bloque clave para la spec de "unirse a la sesión".
7. **Resultados con tres lentes**: resumen ejecutivo (Highlight), por pregunta, por participante. El "engagement rate" por pregunta y el leaderboard del quiz son buenas métricas para docentes. La nube de palabras en resultados se muestra como **ranking por niveles**, no como nube: más legible para análisis.
8. **Comparar preguntas** (beta) y **descargar captura por pregunta**: ideas para la fase de analítica.
9. **Empty states con ilustración de línea + título corto + una línea de ayuda**: consistente en búsqueda vacía, carpeta vacía, compartidos, papelera. Tribu debería definir el set completo desde el inicio.
10. **Papelera con retención de 30 días** explícita en el empty state.
11. **Home orientado a crear**: prompt de IA grande + atajos "Start with AI" + "start from scratch" + recientes + templates. El AI Assistant es un panel lateral no modal con onboarding guiado por teclado.
12. **Toasts mínimos** (arriba al centro, ~2–3 s, con "×") para confirmaciones como "Created [carpeta]".
13. **Settings en acordeón** con resumen del estado actual visible cuando está colapsado ("All in-app notifications are turned on"): útil para pantallas de configuración densas.
14. **Sistema de color sobrio**: base blanca/gris cálido, un único acento violeta para foco/selección/datos, verde reservado para upgrade y rojo para peligro. Para Tribu, definir su propio acento pero mantener esa disciplina de roles de color.
15. **Paywall como patrón de 5 piezas** (ver sección anterior): si Tribu tendrá planes o módulos activables, conviene diseñarlo como un componente único desde el principio.
16. **Productos en dominios separados** (resultados, Form, Pulse): genera saltos de layout (el header de resultados no tiene sidebar). En Tribu conviene mantener todo bajo el mismo shell.

---

## No relevado

- **Acciones destructivas o de escritura**: Rename, Duplicate, Delete (presentación y carpeta), Move confirmado, Delete en lote, vista de Trash con ítems y su restauración — no se ejecutaron por las reglas de seguridad.
- **Envío de invitaciones** (colaboración y workspace), "Customize" del link de participación, "Copy" del link/embed, descarga de QR y export XLSX.
- **Present / Present in Teams / Open Mentimote** desde el menú ⋯ (pertenecen al modo en vivo).
- **Use template** (crearía una presentación) y el flujo posterior.
- **Prompt de IA del Home** y conversación con el AI Assistant (no se envió nada).
- **Historial de sesiones** en resultados: no se encontró UI en la cuenta Free con una sola sesión; el badge "1" junto a Results no abrió nada.
- **Resultados de Form y Pulse** (dominios `form.` y `pulse.`).
- **Botón "Share" del resumen ejecutivo**: mostró carga breve sin diálogo visible; no se verificó qué hizo.
- **Popover del "?" del contador de participantes** (no se clickeó).
- **Empty state de notificaciones** y de Recents (había contenido).
- **Onboarding de cuenta nueva**: la cuenta ya estaba activa; solo se vio el onboarding del AI Assistant.
- **Duraciones de animación** de menús, diálogos y acordeones: terminaban antes de poder medirlas.
- **Página `/plans` en la pestaña "Teachers or students"** y la tabla comparativa completa más abajo.
- **Dark mode** de la app (no se cambió la preferencia).

## Elementos creados durante el relevamiento

- Carpeta **"[Relevamiento]"** en My Mentis (`/app/folder/3120351`), vacía. Se dejó creada; puedes borrarla desde su menú ⋯ → Delete.
