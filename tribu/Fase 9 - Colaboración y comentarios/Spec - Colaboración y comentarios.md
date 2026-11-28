---
proyecto: tribu
tipo: spec técnica
estado: diseño
rama base: develop
---

# Spec — Colaboración y comentarios (Fase 9)

Plan: [[Plan de implementación - Tribu MVP]] · Arquitectura: [[Arquitectura - Monolito modular hexagonal]] · Índice: [[Indice]]

## Depende de

[[Spec - Editor y opción múltiple en vivo]]: editor y slides. El rol "Puede editar" requiere el entitlement `collab.edit` de la [[Spec - Planes, límites y cobro]]. Si esta fase se implementa antes, ese rol aparece con la estrella y deshabilitado. Usa el `OutboxDispatcher` de la Fase 7 para los emails; si la Fase 7 no está, esta fase trae la tabla `outbox_event` y el dispatcher.

**Introduce** el puerto `Mailer`.

## Flujos de usuario

**F9.1 — Invitar a una presentación** (botón "+" junto a los avatares del editor). El diálogo "Colaborar en esta presentación" tiene:
- Un banner que explica qué permite el plan: "Puedes invitar a ver y comentar. Para editar juntos, necesitas el plan {plan}" ({plan} = plan mínimo con `collab.edit`, según `EntitlementPolicy`).
- El campo "Email o miembro del workspace", con autocompletado de miembros.
- Al escribir, cada email queda como chip y aparece:
  - el selector de rol (Puede editar ★ / Puede comentar / Puede ver);
  - un mensaje opcional, con frases sugeridas ("¿Me das una mano revisando?", "Mira esto 👀", "¿Qué te parece?");
  - Cancelar / Enviar.
- La lista "N personas tienen acceso": el dueño como "Propietario" y cada invitado con su rol. Los pendientes se distinguen con un avatar punteado y "Invitación pendiente". El menú de cada uno permite cambiar el rol, "Reenviar invitación" y "Quitar acceso" / "Cancelar invitación".

**F9.2 — Email de invitación.**
- **Remitente**: "Tribu".
- **Idioma**: el del invitado si ya tiene cuenta; si no, el del que invita.
- **Asunto**: "{Nombre} te invitó a «{presentación}»".
- **Cuerpo**: "{Nombre} te invitó a {comentar en / ver / editar} «{presentación}»", el mensaje opcional, botón "Abrir presentación" y un pie de seguridad ("Si no esperabas este email, ignóralo").
- **Mejora sobre la referencia**: el link lleva un **token de invitación**. Al aceptarlo se vincula a la cuenta con la que la persona inicie sesión, **aunque use otro email**. En la referencia hay que pedir otra invitación en ese caso.

**F9.3 — Aceptar la invitación.** El link abre `/invite/{token}`:
- Sin sesión: la presentación aparece de fondo en modo solo lectura, con el modal "Crea tu cuenta gratis o inicia sesión".
- Cuenta nueva: hace el onboarding (Fase 10) y vuelve a la presentación.
- Con sesión: se acepta directo y entra con su rol. El badge muestra "Solo ver", "Puede comentar" o "Puede editar".
- Token vencido (14 días) o revocado: "Esta invitación ya no es válida. Pídele a {Nombre} que te invite de nuevo".

**F9.4 — Comentarios por slide.**
- El panel "Comentarios" del editor muestra la ilustración y "Escribe una nota o menciona a alguien con @" cuando está vacío.
- El textarea tiene un contador de 1.000 caracteres y botones Cancelar / Comentar.
- Cada comentario muestra avatar, nombre, texto y tiempo relativo, más ✓ para **resolver** y "Responder" (hilo de un nivel).
- El ícono del panel tiene un badge con los no resueltos.
- **@mención**: autocompletado de colaboradores. La persona mencionada recibe un email y una notificación en la app.
- Los comentarios resueltos se pueden ver con el filtro "Mostrar resueltos".

**F9.5 — Edición simultánea** (solo con rol editar).
- Se ven avatares de quién está editando y, sobre cada miniatura, quién está en qué slide (presencia).
- Si dos personas editan **el mismo campo**, gana la última escritura, pero el otro ve el cambio en vivo y un aviso "{Nombre} cambió este texto".
- En el MVP no hay edición colaborativa carácter por carácter (CRDT): queda fuera del alcance.

**F9.6 — Workspace.** Configuración → Miembros: invitar miembros al workspace con rol **Admin**, **Miembro** o **Miembro lite** (sin licencia paga, con funciones Free), con la opción de quitarlos. Desde "Compartidas conmigo" se ven las presentaciones de otros.
- **Lista de miembros (P-150)**: todo miembro (Admin, Miembro o Miembro lite) ve la lista completa; solo el Admin la modifica. Los demás la ven en solo lectura, sin "Invitar", sin cambiar roles y sin quitar a nadie.
- **Sin exportar la lista (P-166)** y **sin unión automática por dominio de email (P-152)**: quedan fuera del MVP (ver "Fuera del alcance del MVP").
- **Seguridad (P-144)**: la página muestra solo lo que funciona: el estado de la verificación en dos pasos de cada miembro y sus sesiones abiertas. No se muestran funciones Enterprise (SSO, SCIM, dominios, grupos) ni "Contactar ventas".
- **Exigir verificación en dos pasos (P-171, P-172)**: en plan **Completo** (feature `security.require_2fa`), un Admin puede exigir la verificación en dos pasos (TOTP + códigos de recuperación, P-172) a todos los miembros del workspace, Miembros lite y Admins incluidos. Cada persona la activa en su cuenta, desde "Mi cuenta → Verificación en dos pasos" (Fase 10); el Admin nunca la activa ni la desactiva por otro.
  - **Quién la prende**: solo un Admin que ya tiene la verificación activa. Antes de confirmar, un diálogo le dice cuántos miembros no la tienen.
  - **Aviso y gracia**: al prenderla, los miembros sin verificación reciben un aviso en la app y un email (evento `workspace.two_factor_required` de [[Spec - Notificaciones]], con la fecha límite) y tienen un período de gracia de `TWO_FACTOR_GRACE_DAYS` (recomendado: 7 días). Un día antes del fin se repite el aviso (`workspace.two_factor_reminder`). Durante la gracia ven un `Banner` "Tu workspace exige verificación en dos pasos. Actívala antes del {fecha}." con "Activar ahora".
  - **Al vencer la gracia**: un miembro sin verificación que entra al workspace va directo a "Mi cuenta → Verificación en dos pasos" y no puede usar el workspace hasta activarla: toda llamada a un recurso del workspace da 403 `TWO_FACTOR_REQUIRED`. Mi cuenta, cerrar sesión y salir del workspace siguen disponibles. La audiencia de sus sesiones en vivo no se ve afectada (no son miembros), y sus otros workspaces tampoco.
  - **Invitados nuevos**: la página de invitación y la de unirse con un link avisan "Este workspace exige verificación en dos pasos" antes de aceptar. Si la gracia ya venció, al aceptar van directo a activarla; si sigue corriendo, tienen el resto del plazo.
  - **Desactivar la propia verificación** con la exigencia vigente bloquea el acceso en el acto, sin gracia nueva (Mi cuenta lo advierte, Fase 10).
  - **Si el plan baja de Completo**, la exigencia se **suspende** (no se borra): nadie queda bloqueado y los Admins reciben `workspace.two_factor_requirement_suspended`. Si el workspace vuelve a Completo, la exigencia se reanuda con un período de gracia nuevo para quien no la tenga.
  - **Auditoría**: prender, apagar, suspender y reanudar quedan en `workspaceAuditEvent`.
- **Preferencias de notificaciones (P-165)**: "Mi cuenta → Notificaciones" muestra solo las categorías de [[Spec - Notificaciones]] (NOT.4). No se suman interruptores propios de esta fase; si falta un tipo, se agrega como categoría en esa spec.

**F9.7 — Unirse al workspace con un link (P-151).**
- **Quién**: solo un Admin, desde Configuración → Permisos → "Link de invitación". Vale aunque "Quién puede invitar al workspace" esté en "Todos los miembros": el link es siempre de Admin.
- **Apagado por defecto**: un workspace nuevo no tiene link. Al encenderlo se genera un token y el Admin elige con qué rol entra la gente: **Miembro** o **Miembro lite** (nunca Admin).
- **Token**: 32 bytes aleatorios en base64url, en la URL `/invite/workspace/{token}`. Se guarda **hasheado** (SHA-256) para buscarlo y **cifrado** con la clave de la app para que el Admin pueda volver a copiarlo. Nunca va en logs ni en métricas.
- **Vencimiento**: 30 días desde que se generó. Al vencer, el Admin ve "Venció el {fecha}" y "Generar link nuevo".
- **Regenerar**: crea un token nuevo con 30 días más y el anterior deja de servir en el acto. Apagar el link también lo invalida; volver a encenderlo genera siempre uno nuevo (un token apagado nunca revive).
- **Unirse**:
  - Con sesión: `/invite/workspace/{token}` muestra una tarjeta con el logo y el nombre del workspace y el botón "Unirte a «{workspace}»". Abrir el link **no cambia nada** (los antivirus de correo y las vistas previas de chat abren links); se une al tocar el botón.
  - Sin sesión: la tarjeta con el `AuthModal` (Google, Microsoft, email). Una cuenta nueva creada desde el link queda unida al terminar el registro y después hace el onboarding (Fase 10); una cuenta existente vuelve a la tarjeta y confirma.
  - Al unirse, el workspace queda como activo y se ve el `Toast` "Ya eres parte de «{workspace}»".
  - Si ya era miembro, entra directo sin cambios ni registro nuevo.
  - Si el rol del link no tiene lugar (licencias de Miembro o `workspace.member_lite` agotados): "Este workspace no tiene lugares disponibles. Avísale a un administrador." y no se crea la membresía.
- **Auditoría**: encender, apagar, regenerar, cambiar el rol del link y cada unión quedan en `workspaceAuditEvent` (quién, qué, cuándo; nunca el token).

**F9.8 — Temas compartidos con el workspace (P-153).** El botón para compartir vive en el panel Temas de la [[Spec - Biblioteca, plantillas, temas y onboarding|Fase 10]]; esta fase define el lado del workspace:
- **Requisito**: el workspace tiene el entitlement `themes.share_workspace` (solo Completo). Sin él, compartir da el paywall.
- **Quién comparte**: el creador del tema, si es miembro del workspace (Admin o Miembro; un Miembro lite no, porque tiene funciones Free).
- **Quién lo ve**: todos los miembros del workspace, Miembro lite incluido. Lo aplican desde el panel Temas, pero no lo editan ni lo borran (solo el creador).
- **Dónde se gestiona**: Configuración → General → "Temas compartidos", con la lista de temas compartidos.
- **"Dejar de compartir"**: lo pueden hacer quien lo compartió y cualquier Admin. Las presentaciones que ya lo usan **lo conservan**; solo deja de ofrecerse para aplicarlo de nuevo.
- **Si quien lo compartió se va del workspace** (F9-46): el tema pasa al Admin que lo quitó y sigue compartido.
- **Si el workspace pierde el entitlement**: los temas compartidos dejan de ofrecerse para aplicar y las presentaciones que los usan los conservan.
- **Tema por defecto del workspace**: después del MVP (P-153).

### Pantallas en detalle

Relevamiento del 27-nov (ver [[Relevamiento detallado - App (home, biblioteca, resultados, cuenta)]], secciones 2, 7, 15 y 16 y el panel de notificaciones, y [[Relevamiento detallado - Editor]], secciones 4, 5.1, 8.1 y 8.6). Se toma el comportamiento y la estructura de la referencia; estilos y motion salen de [[Sistema de diseño y biblioteca de componentes]]. El diálogo "Compartir con participantes" (link, QR, código y su vencimiento) es de la Fase 3 y no se repite acá.

#### P9.1 — Zona de colaboración del encabezado del editor

**Mapa de zonas**: a la derecha del encabezado del editor (Fase 2), antes de "Vista previa" y "Presentar", en este orden:
- **`AvatarStack`** de quienes tienen la presentación abierta: hasta 3 avatares de 32 px y "+N". Es la presencia de F9.5.
- **`IconButton` "+"** con el tooltip "Invitar a colaborar".
- **`IconButton` "Compartir con participantes"**, que lleva a la Fase 3.
- **Para quien no es dueño**: un `Badge` de rol a la izquierda del grupo, "Solo ver", "Puede comentar" o "Puede editar" (F9-22).
- **Presencia por slide**: sobre cada miniatura del rail, hasta 2 avatares de 16 px en la esquina superior derecha y "+N".
- **Móvil**: el editor no es objetivo en móvil; la zona se reduce al "+" y al `Badge`.

**Tabla de controles**

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Avatar de presencia | Encabezado | `AvatarStack` | normal, hover (`Tooltip` "{Nombre} · editando la slide N") | Clic | Salta a la slide donde está esa persona | — |
| "+N" | Encabezado | `AvatarStack` (+N) | normal, hover, focus | Clic | `Popover` con la lista completa de quienes están conectados | Esc |
| Invitar a colaborar | Encabezado | `IconButton` con tooltip | normal, hover, focus; oculto para VIEW y COMMENT (F9-10) | Clic | Abre el diálogo P9.2 | — |
| Presencia en la miniatura | Rail izquierdo | `AvatarStack` tamaño xs | normal, hover (`Tooltip` "{Nombre} está en esta slide") | — | — | — |
| `Badge` de rol | Encabezado | `Badge` estado | — | — | Cambia sin recargar si cambia el rol (F9-28) | — |

**Estados**:
- **Sin permiso**: al revocar el acceso se ve `AccessRevokedOverlay` con "Ya no tienes acceso a esta presentación." y el botón "Ir a Mis presentaciones" (F9-27).
- **Sin conexión**: `ConnectionBanner` (Fase 1); los avatares de presencia se atenúan.

#### P9.2 — Diálogo "Colaborar en esta presentación"

**Mapa de zonas**: `Dialog` de 520 px de ancho y alto según contenido (máximo 85 % del viewport, con scroll interno en la lista). En móvil ocupa la pantalla completa. De arriba hacia abajo:
1. **Encabezado**: título "Colaborar en esta presentación" e `IconButton` cerrar.
2. **Banner del plan** (solo sin `collab.edit`): fondo `success` suave, el texto de F9.1 y un `Button` sm "Ver planes", que abre `UpgradeDialog`.
3. **Fila de invitación**: campo de emails a lo ancho.
4. **Bloque que se despliega al enfocar el campo o al haber un chip** (altura animada `motion.duration.base`):
   - el campo se angosta y a su derecha aparece el `Select` de rol (140 px);
   - debajo, `Textarea` "Agrega un mensaje (opcional)" de 4 líneas, con `CharCounterRing` (500);
   - una fila de `Chip` con frases sugeridas: "¿Me das una mano revisando?", "Mira esto 👀", "¿Qué te parece?";
   - el pie con "Cancelar" (ghost) y "Enviar" (primary).
5. **Acceso**:
   - "N personas tienen acceso" y, si el límite no es infinito, "N de M colaboradores de tu plan" en `fg-muted`;
   - la lista: `Avatar`, nombre, email y, a la derecha, "Propietario" (texto fijo) o el `Select` de rol de cada uno;
   - cada pendiente con avatar punteado y `Badge` "Invitación pendiente";
   - un rebote con `Badge` `danger` "No pudimos entregar el email" y "Copiar link de invitación" (F9-15).
6. **Workspace (P-24)**: la fila "Personas de «{workspace}»" con un `Select`: "Sin acceso" (por defecto), "Pueden ver", "Pueden comentar" o "Pueden editar".

**Tabla de controles**

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Campo de emails | Fila de invitación | `Combobox` con `EmailChip` | normal, focus, con chips, error (chip inválido en rojo con `Tooltip` "Email no válido"), disabled (límite alcanzado) | Escribir o pegar | Cada email se vuelve chip (F9-02); a partir de 2 letras sugiere hasta 8 miembros del workspace (F9-59) | Enter, coma, espacio o Tab crean el chip; Backspace con el campo vacío borra el último; ↑ / ↓ / Enter en las sugerencias |
| Rol de la invitación | A la derecha del campo | `Select` | normal, hover, focus, abierto; "Puede editar" con `PaidFeatureBadge` y deshabilitado sin `collab.edit` (F9-04) | Elegir | Rol de todos los chips. Por defecto, el mayor rol disponible (P-149): "Puede editar" con `collab.edit` y, si no, "Puede comentar" | ↑ / ↓ / Enter |
| Mensaje | Bloque desplegado | `Textarea` + `CharCounterRing` | normal, focus, warning (≤ 50 caracteres), límite | Escribir | Máximo 500; no deja pasar del límite | — |
| Frase sugerida | Debajo del mensaje | `Chip` neutral | normal, hover, focus | Clic | Con el mensaje vacío, lo reemplaza; si no, la agrega al final, separada por un espacio | Enter |
| "Cancelar" | Pie del bloque | `Button` ghost | normal, hover, focus | Clic | Limpia chips y mensaje y repliega el bloque (no cierra el diálogo) | Esc con el foco en el campo |
| "Enviar" | Pie del bloque | `Button` primary | disabled (sin chips válidos), normal, hover, focus, cargando | Clic | `POST /collaborators` con los chips válidos; `Toast` "Invitación enviada" o "Invitaciones enviadas a N personas"; los pendientes entran a la lista con `PopIn` | ⌘Enter / Ctrl+Enter |
| Rol de un colaborador | Lista | `Select` (`menuitemradio`) | normal, hover, focus, abierto | Elegir | `PATCH` del rol (F9-52 para pendientes) y `Toast` "Rol actualizado" | ↑ / ↓ / Enter |
| "Reenviar invitación" | Menú del rol, solo pendientes | Ítem de `Menu` | normal, hover, focus, cargando | Clic | Token nuevo y email (F9-08); `Toast` "Invitación reenviada" | — |
| "Quitar acceso" / "Cancelar invitación" | Menú del rol, en `danger`, tras un separador | Ítem de `Menu` | normal, hover, focus | Clic → `ConfirmDialog` de un paso ("¿Quitar el acceso a {Nombre}?") | `DELETE` del share; la fila sale con fade `fast` | — |
| "Copiar link de invitación" | Fila con rebote | `Button` ghost sm | normal, hover, focus, cargando | Clic | Genera un token nuevo, lo copia y muestra el `Toast` "Link copiado" (F9-15) | — |
| Acceso del workspace | Pie | `Select` | normal, hover, focus, abierto | Elegir | `PUT /workspace-share` (P-24) y `Toast` "Acceso del workspace actualizado" | — |
| "Ver planes" | Banner | `Button` sm de upgrade | normal, hover, focus | Clic | Abre `UpgradeDialog` | — |
| Cerrar | Encabezado | `IconButton` | normal, hover, focus | Clic | Cierra y devuelve el foco al "+" | Esc |

**Estados de la pantalla**

| Estado | Qué se ve | Texto |
|---|---|---|
| Cargando la lista | `Skeleton` de 3 filas | — |
| Solo el dueño | La lista con una sola fila | "Solo tú tienes acceso" |
| Error al enviar | Error inline sobre el pie; los chips se conservan | "No pudimos enviar las invitaciones. Inténtalo de nuevo." |
| Reenvío limitado (429) | `Toast` error | "Ya reenviaste esta invitación 3 veces hoy. Inténtalo mañana." |
| Email que ya tiene acceso | El chip queda en `warning` con `Tooltip` | "{email} ya tiene acceso. Cambia su rol en la lista." (F9-06) |
| Invitarse a sí mismo | Chip en error | "No puedes invitarte a ti mismo." (F9-07) |
| Límite del plan (P-21) | Campo deshabilitado y mensaje con "Ver planes" | "Alcanzaste el límite de {M} colaboradores de tu plan." |
| Sin permiso | VIEW y COMMENT no ven el "+"; por API, 403 (F9-10) | — |

#### P9.3 — Página de invitación (`/invite/{token}`)

**Mapa de zonas**: de fondo, la presentación en solo lectura. Al centro, el `AuthModal` (no se cierra sin elegir una opción):
- **Arriba**: `Avatar` de quien invita y el texto "{Nombre} te invitó a {comentar en / ver / editar} «{presentación}»".
- **Centro**: "Continuar con Google", "Continuar con Microsoft" (P-26) y "Continuar con email".
- **Abajo**: alterna entre "Crea tu cuenta gratis" e "Inicia sesión".
- **Móvil**: el modal ocupa la pantalla completa, sin fondo.

**Estados**:
- **Cargando**: `Skeleton` del modal.
- **Token vencido, consumido o revocado**: página completa con `EmptyState`, título "Esta invitación ya no es válida", texto "Pídele a {Nombre} que te invite de nuevo." y acción "Ir al inicio" (F9-19, F9-20).
- **Rate limit**: "Demasiados intentos. Espera un minuto e inténtalo de nuevo." (F9-21).
- **Con sesión**: no hay modal; se acepta y entra con el `Badge` de rol.

#### P9.4 — Panel "Comentarios" del editor

**Mapa de zonas**
- **Entrada**: el ícono de burbuja del rail derecho, dentro del grupo superior (Asistente, Editar, Comentarios). Lleva un `Badge` con los hilos no resueltos de **toda la presentación**, con tope "9+".
- **Panel**: `SidePanel` de 328 px a la derecha. Al abrirlo, el lienzo se corre con `motion.duration.moderate`/`standard`. Queda abierto al cambiar de slide y muestra los comentarios de la slide activa.
- **Arriba**: "Comentarios · Slide N"; a la derecha, `Toggle` "Mostrar resueltos" e `IconButton` cerrar.
- **Centro**: los hilos de la slide, del más viejo al más nuevo, con scroll propio.
  - Cada hilo: `Avatar` de 28 px, nombre, tiempo relativo (`Tooltip` con fecha y hora absolutas en el huso del usuario) y texto. Las menciones van resaltadas como `Chip` en línea.
  - Acciones del hilo: `IconButton` ✓ "Resolver" y `IconButton` ⋯ con "Editar" y "Eliminar", que solo ve el autor.
  - Las respuestas van con una sangría de 32 px y un "Responder" al pie del hilo.
- **Abajo, composer fijo**:
  - `Textarea` que crece de 1 a 6 líneas, con el placeholder "Escribe un comentario o menciona a alguien con @";
  - `CharCounterRing` cuando quedan 100 caracteres o menos;
  - "Cancelar" y "Comentar".
- **Autocompletado de @**: `Popover` sobre el composer con hasta 8 colaboradores de la presentación (`Avatar`, nombre y email).
- **Otra entrada**: "Agregar comentario" del menú contextual de la miniatura (F9-60).

**Tabla de controles**

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Ícono Comentarios | Rail derecho | `IconButton` + `Badge` | normal, hover, focus, seleccionado (panel abierto) | Clic | Abre o cierra el panel | — |
| Mostrar resueltos | Encabezado del panel | `Toggle` | on, off, focus | Clic | Muestra u oculta los hilos resueltos (F9-36) | Espacio |
| Composer | Pie del panel | `Textarea` + `CharCounterRing` | normal, focus, warning, límite (1.000, F9-30), disabled (enviando) | Escribir | — | ⌘Enter / Ctrl+Enter publica |
| "@" | Composer | `Popover` + lista (`Menu`) | abierto, ítem activo, sin resultados | Escribir "@" y letras | Filtra a los colaboradores (F9-31); al elegir, inserta "@Nombre" como mención | ↑ / ↓ / Enter / Esc |
| "Comentar" | Pie del composer | `Button` primary sm | disabled (vacío o solo espacios), normal, hover, focus, cargando | Clic | Publica (F9-34), limpia el composer y desplaza la lista al final | ⌘Enter |
| "Cancelar" | Pie del composer | `Button` ghost sm | normal, hover, focus | Clic | Limpia el composer | Esc |
| Resolver ✓ | Hilo | `IconButton` | normal, hover, focus; oculto para VIEW (F9-55) | Clic | El hilo colapsa y sale de la lista (F9-49); `Toast` "Comentario resuelto" con "Deshacer" | — |
| "Reabrir" | Hilo resuelto (con el filtro) | `Button` ghost sm | normal, hover, focus | Clic | Vuelve a abierto y suma al `Badge` | — |
| "Responder" | Pie del hilo | `Button` ghost sm | normal, hover, focus; oculto para VIEW | Clic | Abre un composer dentro del hilo | Esc cierra |
| Menú ⋯ del comentario | Hilo, solo el autor | `IconButton` + `Menu` | normal, hover, focus, abierto | Clic | "Editar" reemplaza el texto por un composer con "Guardar" y "Cancelar"; "Eliminar" pide confirmación | — |
| "Eliminar" | Menú ⋯ | Ítem `danger` → `ConfirmDialog` de un paso ("¿Eliminar el comentario?") | normal, hover, focus | Clic | Borra; con respuestas, deja "Comentario eliminado" (F9-37) | — |

**Estados de la pantalla**

| Estado | Qué se ve | Texto |
|---|---|---|
| Vacía | `EmptyState` con ilustración (F9-29) | "Escribe una nota o menciona a alguien con @" |
| Vacía con el filtro | `EmptyState` chico | "No hay comentarios resueltos en esta slide." |
| Cargando | `Skeleton` de 3 hilos | — |
| Error al cargar | `EmptyState` de error | "No pudimos cargar los comentarios." · "Reintentar" |
| Error al publicar | El comentario queda en la lista atenuado | "No se envió." · "Reintentar" (conserva el texto) |
| Sin permiso para escribir (VIEW) | La lista sin composer, sin "Responder" ni ✓ (F9-56) | Al pie: "Tienes acceso de solo lectura." |
| Mención sin resultados | El `Popover` con un solo renglón | "Nadie con ese nombre en esta presentación" |

#### P9.5 — Campana de notificaciones (lo que aporta esta fase)

La campana, la página `/app/notifications` y sus estados se definen en [[Spec - Notificaciones]] (NOT.3). Esta fase aporta las filas `comments.mention`, `comments.reply`, `collaboration.invitation` y `collaboration.invitation_accepted`. Cada fila lleva el `Avatar` del autor, un punto de no leída, un texto como "{Nombre} te mencionó en «{presentación}»" y el tiempo relativo. Al tocarla se abre el editor en la slide, con el panel de comentarios abierto y el hilo resaltado (NOT-22).

#### P9.6 — Compartidas conmigo

**Mapa de zonas**
- **Página**: entrada "Compartidas conmigo" de la barra lateral de la Fase 10. Arriba, el título "Compartidas conmigo" y la búsqueda.
- **Centro**: `DataTable` con "Nombre" (miniatura + título), "Propietario" (`Avatar` + nombre), "Tu rol" (`Badge`) y "Última edición", ordenada por "Última edición" descendente.
- **Móvil**: lista de `PresentationCard`.

**Controles**:
- Clic en la fila: abre la presentación en el modo de su rol (F9-45).
- Encabezado de columna: ordena (Enter o Espacio).

**Estados**:
- **Vacía**: `EmptyState` con ilustración, "Todavía no hay nada aquí" y "Las presentaciones que otras personas compartan contigo aparecerán aquí."
- **Cargando**: `Skeleton` de filas.
- **Error**: "No pudimos cargar las presentaciones." · "Reintentar".

#### P9.7 — Configuración → Miembros del workspace

**Mapa de zonas**
- **Layout de configuración** (el de la [[Spec - Biblioteca, plantillas, temas y onboarding|Fase 10]]): barra lateral propia con "← Volver al inicio".
  - Grupo "Mi cuenta": Cuenta y Notificaciones. Notificaciones es la página de preferencias por categoría de [[Spec - Notificaciones]] (NOT.4), sin interruptores propios de esta fase (P-165).
  - Grupo "Workspace": General, Permisos, Seguridad (F9-58) y Miembros; además, Plan y facturación (Fase 8). Todo miembro ve "Miembros" (P-150); General, Permisos y Seguridad solo los ve un Admin.
  - Contenido centrado de 880 px como máximo.
- **Arriba**: título "Miembros" y, a la derecha, "Invitar" (`Button` dark, solo Admin). No hay "Exportar" (P-166).
- **Filtros**: búsqueda "Buscar por nombre o email" y `Select` "Rol" (Todos, Admin, Miembro, Miembro lite, Pendientes).
- **Centro**: `DataTable` con "Nombre" (`Avatar`, con una corona en el dueño del workspace; nombre y email), "Presentaciones" (cantidad), "Última actividad", "Rol" (`Select` para Admin, texto para los demás) y ⋯.
- **Móvil**: lista de filas con nombre, rol y ⋯; "Invitar" pasa a un `IconButton`.

**Tabla de controles**

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| "Invitar" | Arriba, derecha | `Button` dark | normal, hover, focus; oculto si no es Admin (F9-44) | Clic | Abre el diálogo "Invitar al workspace" | — |
| Emails (diálogo) | Diálogo de 560 px | `Combobox` con `EmailChip` | igual que P9.2 | Escribir o pegar | Chips; placeholder "Separa los emails con espacio o coma" | Enter, coma o espacio crean el chip |
| Rol (diálogo) | A la derecha de los emails | `Select` | normal, focus, abierto; "Miembro lite" deshabilitado con `PaidFeatureBadge` si `workspace.member_lite` está agotado | Elegir | "Admin", "Miembro" o "Miembro lite", con el contador "Miembros lite: N de M" | ↑ / ↓ / Enter |
| "Invitar" (diálogo) | Pie del diálogo | `Button` primary | disabled (sin chips válidos), normal, hover, focus, cargando | Clic | Envía las invitaciones; `Toast` "Invitaciones enviadas"; las filas aparecen como pendientes | ⌘Enter |
| Rol de un miembro | Tabla | `Select` | normal, hover, focus, abierto; deshabilitado en la fila del dueño | Elegir | Cambia el rol; `Toast` "Rol actualizado" | — |
| ⋯ de un miembro | Tabla | `IconButton` + `Menu` | normal, hover, focus, abierto | Clic | "Reenviar invitación" y "Cancelar invitación" para los pendientes; "Quitar del workspace" (`danger`) para los activos | — |
| "Quitar del workspace" | Menú ⋯ | `ConfirmDialog` de dos pasos | — | Clic | Paso 1: tabla "Presentaciones que pasan a ti: N" y "Accesos compartidos que pierde: M". Paso 2: "Quitar" (`destructive`). Aplica F9-46 | — |

**Estados de la pantalla**

| Estado | Qué se ve | Texto |
|---|---|---|
| Solo el dueño | `EmptyState` debajo de su fila | "Todavía estás solo en este workspace." · acción "Invitar" (solo Admin) |
| Cargando | `Skeleton` de filas | — |
| Error | `EmptyState` de error | "No pudimos cargar los miembros." · "Reintentar" |
| Solo lectura (Miembro o Miembro lite, P-150) | La tabla completa en solo lectura, con búsqueda y filtro, sin "Invitar", sin `Select` de rol y sin ⋯ (F9-84, F9-91) | — |
| Límite del plan | Opción "Miembro lite" deshabilitada con estrella | "Alcanzaste el límite de miembros lite de tu plan." · "Ver planes" |

#### P9.8 — Configuración → Ajustes del workspace (F9-58)

**Mapa de zonas**: el mismo layout de configuración de P9.7. Tiene tres páginas: General, Permisos y Seguridad. Cada una lista sus secciones una debajo de otra, separadas por divisores.

**General**:
- "Nombre del workspace": `Input` con "Guardar" y "Deshacer", deshabilitados hasta que haya un cambio.
- "Logo del workspace": zona para arrastrar o elegir un archivo.
- "Temas compartidos" (P-153, F9.8): lista con miniatura del tema, nombre, "Compartido por {Nombre}" y fecha, y un ⋯ con "Dejar de compartir". Sin temas: "Todavía no hay temas compartidos. Compártelos desde el panel Temas de una presentación." Sin `themes.share_workspace`: la sección muestra `PaidFeatureBadge` y "Ver planes".

**Permisos**:
- "Quién puede invitar al workspace": `Select` con "Solo Admin" (por defecto) o "Todos los miembros".
- "Acceso del workspace por defecto en presentaciones nuevas": `Select` igual al de P9.2.
- "Link de invitación" (P-151, F9.7): `Switch` "Permitir unirse con un link", apagado por defecto. Encendido, muestra:
  - el `Select` "Entran como": "Miembro" (por defecto) o "Miembro lite";
  - una fila con el link (`Input` readonly con ícono de enlace) y "Copiar";
  - "Vence el {fecha}" en `fg-muted` (o "Venció el {fecha}" en `danger`, con "Generar link nuevo");
  - "Regenerar link" (`Button` ghost sm).

**Seguridad** (P-144): solo lo que funciona; sin SSO, SCIM, dominios, grupos ni "Contactar ventas".
- Arriba, el resumen "Verificación en dos pasos: N de M miembros la tienen activada".
- Una `DataTable` con "Nombre" (`Avatar`, nombre y email), "Verificación en dos pasos" (`Badge` "Activada" en `success` o "Desactivada" neutral), "Sesiones abiertas" (cantidad, con `Tooltip` que lista dispositivo, navegador y última actividad de cada una) y ⋯ con "Cerrar sesiones" (`danger`).
- Arriba de la tabla, la sección "Exigir verificación en dos pasos a todos los miembros" con un `Switch` (P-171; solo con `security.require_2fa`, si no, `PaidFeatureBadge`). Debajo del interruptor, una línea de estado: "Período de gracia hasta el {fecha}: faltan N miembros", "Exigida desde el {fecha}" o, si el plan bajó, "Suspendida: tu plan ya no la incluye" en `warning` con "Ver planes".
- Cada persona activa la verificación en dos pasos desde "Mi cuenta → Verificación en dos pasos" (Fase 10, P-171); el Admin ve el estado de cada uno y puede exigirla, pero no activarla ni desactivarla por otro. Con la exigencia vigente, el `Badge` de un miembro sin verificación dice "Pendiente · hasta el {fecha}" (`warning`) durante la gracia y "Bloqueado" (`danger`) después.

**Tabla de controles** (lo nuevo de P-144, P-151 y P-153)

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| "Permitir unirse con un link" | Permisos | `Switch` | off (por defecto), on, focus, cargando | Clic | Encendido: genera el token (F9-94) y muestra el link; apagado: lo invalida (F9-99). `Toast` "Link activado" / "Link desactivado" | Espacio |
| "Entran como" | Permisos, link encendido | `Select` | normal, hover, focus, abierto; "Miembro lite" deshabilitado con `PaidFeatureBadge` si `workspace.member_lite` es 0 | Elegir | Cambia el rol del link sin regenerarlo; `Toast` "Cambios guardados" | ↑ / ↓ / Enter |
| "Copiar" | Fila del link | `Button` sm | normal, hover, focus | Clic | Copia el link y muestra el `Toast` "Link copiado" | — |
| "Regenerar link" / "Generar link nuevo" | Bajo el link | `Button` ghost sm → `ConfirmDialog` de un paso ("¿Regenerar el link? Quien tenga el anterior ya no podrá unirse.") | normal, hover, focus, cargando | Clic | Token nuevo con 30 días; el anterior da `INVITE_LINK_INVALID` (F9-97) | — |
| "Dejar de compartir" | ⋯ de un tema compartido | Ítem `danger` → `ConfirmDialog` ("¿Dejar de compartir «{tema}»? Las presentaciones que ya lo usan lo conservan.") | normal, hover, focus; solo quien lo compartió y Admin | Clic | `DELETE /themes/:id/workspace-share`; la fila sale con fade `fast` (F9-110) | — |
| "Exigir verificación en dos pasos a todos los miembros" | Seguridad, arriba | `Switch` → `ConfirmDialog` | off (por defecto), on, focus, cargando; deshabilitado con `Tooltip` "Activa primero la verificación en dos pasos en tu cuenta" si el Admin no la tiene; sin `security.require_2fa`: `PaidFeatureBadge` y el clic abre `UpgradeDialog`; suspendido por plan: on deshabilitado + línea `warning` | Clic | Al prender: `ConfirmDialog` "¿Exigir verificación en dos pasos? {N} miembros no la tienen activa. Les avisaremos y tendrán {TWO_FACTOR_GRACE_DAYS} días para activarla; después no podrán usar el workspace hasta hacerlo." → "Exigir". Al apagar: `ConfirmDialog` "¿Dejar de exigirla? Los miembros bloqueados vuelven a entrar." `Toast` "Cambios guardados" (F9-112 a F9-121) | Espacio |
| "Activar ahora" | `Banner` de la app durante la gracia | `Button` sm | normal, hover, focus | Clic | Abre "Mi cuenta → Verificación en dos pasos" (Fase 10) | — |
| "Cerrar sesiones" | ⋯ de un miembro en Seguridad | Ítem `danger` → `ConfirmDialog` ("¿Cerrar todas las sesiones de {Nombre}? Tendrá que volver a iniciar sesión.") | normal, hover, focus, cargando; deshabilitado en la fila del dueño del workspace salvo para él mismo | Clic | Revoca todas sus sesiones (F9-106); `Toast` "Sesiones cerradas" | — |

**Estados**:
- **Guardando**: el botón en estado cargando.
- **Guardado**: `Toast` "Cambios guardados".
- **Error**: "No pudimos guardar los cambios. Inténtalo de nuevo."
- **Sin permiso**: un Miembro recibe 403 y ve "Solo los administradores pueden cambiar los ajustes del workspace."
- **Límite del plan**: "Temas compartidos" sin `themes.share_workspace` muestra la estrella y "Ver planes".

#### P9.9 — Página para unirse al workspace (`/invite/workspace/{token}`, P-151)

**Mapa de zonas**: página centrada sin la barra lateral de la app, con una `Card` de 440 px:
- **Arriba**: logo del workspace (o su inicial) y "Te invitaron a unirte a «{workspace}»".
- **Centro**: "Entrarás como {Miembro / Miembro lite}" en `fg-muted`.
- **Abajo**: con sesión, "Unirte a «{workspace}»" (`Button` primary a lo ancho) y "Entraste como {email}. ¿No eres tú? Cambia de cuenta"; sin sesión, el `AuthModal` de P9.3 dentro de la tarjeta.
- **Móvil**: la tarjeta ocupa el ancho con 16 px de margen.

**Estados**:
- **Cargando**: `Skeleton` de la tarjeta.
- **Link vencido, regenerado o apagado** (410 `INVITE_LINK_INVALID`): `EmptyState` "Este link ya no es válido" con "Pídele un link nuevo a un administrador del workspace." y "Ir al inicio". No revela el nombre del workspace.
- **Sin lugares** (409 `NO_SEATS_AVAILABLE`): "Este workspace no tiene lugares disponibles. Avísale a un administrador."
- **Ya es miembro**: no muestra la tarjeta; redirige a la home del workspace.
- **Rate limit** (429 `TOO_MANY_ATTEMPTS`): "Demasiados intentos. Espera un minuto e inténtalo de nuevo."

### Criterios de aceptación

Niveles: U unitario · C contrato · I integración · E E2E · NF no funcional.

#### F9.1 — Invitar

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F9-01 | El dueño | Invita a un email con "Puede comentar" | Se crea el share PENDING con el token hasheado y el evento en el outbox **en la misma transacción**; la lista lo muestra como pendiente | I | `invite.int › comentar` |
| F9-02 | Varios emails pegados separados por coma o espacio | Se pegan | Se convierten en chips; los inválidos se marcan en rojo y no se envían | U, E | `email-chips.spec` |
| F9-03 | 21 emails en una sola invitación | Se envía | 400 (máximo 20) | U | `contracts › InviteRequest` |
| F9-04 | "Puede editar" sin `collab.edit` | Se intenta | La opción aparece con estrella y deshabilitada; por API, 402 | E, I | `invite.int › edit entitlement` |
| F9-05 | Free con 3 colaboradores entre ACTIVE y PENDING (sin contar al dueño) | Se invita a un 4.º | 402 `UPGRADE_REQUIRED` con `feature='collab.collaborators_per_presentation'` y el paywall (P-21) | I | `invite.int › límite` |
| F9-06 | Un email que ya tiene acceso | Se invita de nuevo | No se duplica; se ofrece cambiar el rol | I | `invite.int › duplicado` |
| F9-07 | Invitarse a sí mismo | Se intenta | 400 | I | `invite.int › propio` |
| F9-08 | Un invitado pendiente con 3 reenvíos hoy | Se elige "Reenviar invitación" por 4.ª vez | 429 `TOO_MANY_ATTEMPTS`. En los 3 primeros: token nuevo (el anterior queda inválido) y otro email | I | `invite.int › reenviar` |
| F9-09 | Un invitado pendiente | Se elige "Cancelar invitación" | El token queda inválido; abrir el link da "Esta invitación ya no es válida" | I, E | `invite.int › cancelar` |
| F9-10 | Un usuario con "Puede ver" o "Puede comentar" | Intenta invitar | No ve el botón; por API, 403 (solo dueño y editores comparten) | I | `access-policy.spec › share` |

#### F9.2 — Email

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F9-11 | Un invitado con cuenta en inglés | Se envía el email | Asunto y cuerpo en inglés (si su perfil está en "Automático", en el último idioma detectado); si no tiene cuenta, en el idioma de quien invita | I | `invitation-email.int › idioma` |
| F9-12 | El email | Se renderiza | Tiene HTML y texto plano, el rol correcto, el mensaje opcional escapado (sin HTML inyectado) y el pie de seguridad | U | `invitation-email.spec` |
| F9-13 | Los adapters SMTP+Mailpit e in-memory | Corre la suite de contrato de `Mailer` | Pasan envío, reply-to, texto plano y rebote tipado | C | `mailer.contract` |
| F9-14 | El dispatcher que reintenta el evento de invitación | Se reintenta | Llega un solo email | I | `invite.int › un email` |
| F9-15 | Un rebote del proveedor | Llega | Se marca el share con "No pudimos entregar el email" y se ofrece "Copiar link de invitación". Como el token se guarda hasheado, copiar genera un token nuevo (invalida el anterior, no envía email y cuenta como un reenvío de F9-08) | I | `mailer-bounce.int` |

#### F9.3 — Aceptar

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F9-16 | El link, sin sesión | Se abre | La presentación de fondo en solo lectura con el modal "Crea tu cuenta gratis o inicia sesión" | E | `accept.e2e › sin sesión` |
| F9-17 | Una cuenta nueva desde el link | Se registra | Pasa por el onboarding (Fase 10) y vuelve a la presentación con el rol | E | `accept.e2e › cuenta nueva` |
| F9-18 | Una sesión iniciada con **otro email** | Acepta | El acceso queda vinculado a esa cuenta y el token se consume | I | `accept.int › otro email` |
| F9-19 | Un token ya consumido | Se usa de nuevo | 410 | I | `accept.int › consumido` |
| F9-20 | Un token de 14 días y 1 minuto | Se usa | 410 "Esta invitación ya no es válida. Pídele a {Nombre}…" | I | `accept.int › vencido` |
| F9-21 | 5 tokens inválidos desde la misma IP en el último minuto | Se intenta el 6.º | 429 `TOO_MANY_ATTEMPTS` con `Retry-After` y log WARN | I | `accept.int › rate limit` |
| F9-22 | Al aceptar | Se mira el header | Badge "Solo ver" / "Puede comentar" / "Puede editar" según el rol | E | `accept.e2e › badge` |

#### F9.4 — Permisos por rol

**Matriz de acceso** (fuente única de `PresentationAccessPolicy`):

| Rol | Acciones | Lo que habilita en Resultados (Fase 7, P-148) |
|---|---|---|
| OWNER | VIEW, COMMENT, EDIT, PRESENT, SHARE, DELETE | Ver, exportar, borrar resultados y compartir el resumen |
| EDIT | VIEW, COMMENT, EDIT, PRESENT, SHARE | Ver, exportar, borrar resultados y compartir el resumen |
| COMMENT | VIEW, COMMENT | Ver y exportar |
| VIEW | VIEW | Ver y exportar |

- DELETE solo OWNER.
- **Resultados (P-148)**: borrar resultados (F7.4) requiere EDIT y compartir el resumen (F7.3) requiere SHARE; en la práctica, las dos son de "Puede editar" y del dueño. No hay acciones nuevas en la matriz: Fase 7 consulta `PresentationAccessPolicy` con EDIT y SHARE.
- Sin el entitlement `collab.edit`, EDIT se degrada a COMMENT.
- Sin share: 404 `NOT_FOUND` (no se revela que existe). Con share pero sin la acción: 403 `FORBIDDEN`.
- **Workspace privado por defecto (P-24)**: un miembro del workspace sin share no ve las presentaciones de otros, salvo que el dueño elija "Compartir con el workspace" con un rol.
- **Colaboradores (P-21)**: Free 3, Básico 10, Pro ∞. Cuentan los shares ACTIVE + PENDING, sin el dueño.

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F9-23 | Los 4 roles × 6 acciones (VIEW, COMMENT, EDIT, PRESENT, SHARE, DELETE) × `collab.edit` sí/no | Se evalúa `PresentationAccessPolicy` | Las 48 combinaciones coinciden con la matriz de F9.4 | U | `access-policy.spec › matriz` |
| F9-24 | Rol "Puede comentar" | Llama a cualquier endpoint de edición (slides, preguntas, diseño, orden) | 403 | I | `access.int › comentar no edita` |
| F9-25 | Rol "Puede ver" | Intenta comentar | 403; en la UI no aparece el campo | I, E | `access.int › ver no comenta` |
| F9-26 | Rol "Puede editar" | Intenta borrar la presentación | 403 (solo el dueño borra) | I | `access.int › editar no borra` |
| F9-27 | Un colaborador con la presentación abierta | Le quitan el acceso | Recibe `access.revoked`, ve "Ya no tienes acceso a esta presentación" y sale del canal | I, E | `revoke.e2e` |
| F9-28 | Un cambio de rol de "editar" a "comentar" con el editor abierto | Ocurre | La UI pasa a solo lectura sin recargar | E | `role-change.e2e` |

#### F9.5 — Comentarios

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F9-29 | El panel vacío | Se abre | Ilustración y "Escribe una nota o menciona a alguien con @" | E | `comments.e2e › vacío` |
| F9-30 | Un comentario de 1.000 caracteres | Se publica | Se acepta; con 1.001, el textarea no deja seguir y la API devuelve 400 | E, I | `comments.int › largo` |
| F9-31 | "@" | Se escribe | Autocompleta solo con colaboradores de la presentación | E | `comments.e2e › mención` |
| F9-32 | Una mención a alguien que no es colaborador o a un email suelto | Se publica | Se guarda como texto, sin notificar | U | `mention-parser.spec` |
| F9-33 | Un comentario con @Ana | Se publica | Ana recibe exactamente un email y una notificación en la app, aunque el job se reintente | I | `comments.int › notifica una vez` |
| F9-34 | Un comentario nuevo | Se publica | Aparece en < 1 s en los paneles abiertos y el badge de no resueltos sube | E | `comments.e2e › vivo` |
| F9-35 | Una respuesta a un comentario | Se publica | Queda dentro del hilo (un nivel; responder una respuesta cuelga del mismo hilo) | I | `comments.int › hilo` |
| F9-36 | ✓ Resolver | Se toca | El hilo pasa a resuelto, sale del badge para todos en < 1 s y se ve con el filtro "Mostrar resueltos"; se puede reabrir | I, E | `comments.int › resolver` |
| F9-37 | Editar o borrar un comentario | Lo intenta el autor | Puede; otros no (403). Borrar un comentario con respuestas deja "Comentario eliminado" | I | `comments.int › autor` |
| F9-38 | La campana de notificaciones | Se abre | Lista las menciones y "Marcar todo como leído" pone el contador en 0 | E | `notifications.e2e` |

#### F9.6 — Edición simultánea

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F9-39 | Dos editores en la misma presentación | Se mira | Cada uno ve el avatar del otro en el header y sobre la miniatura donde está | E | `presence.e2e` |
| F9-40 | Un editor que cierra la pestaña | Pasan 30 s | Su presencia desaparece (TTL + heartbeat) | I | `presence.int › ttl` |
| F9-41 | A y B editando el mismo título | B guarda después | Queda el texto de B; A lo ve actualizado en vivo con el aviso "{B} cambió este texto" | E | `concurrent-edit.e2e` |
| F9-42 | A editando una opción y B otra de la misma slide | Guardan | Se conservan las dos ediciones (se actualiza por campo, no la slide entera) | I | `concurrent-edit.int › campos distintos` |

#### F9.7 — Workspace

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F9-43 | Un Admin del workspace | Invita a un miembro como "Miembro lite" | Entra sin consumir licencia paga y con funciones Free; respeta el límite `workspace.member_lite` | I | `workspace.int › lite` |
| F9-44 | Un Miembro (no Admin), con "Quién puede invitar" en "Solo Admin" (por defecto) | Intenta invitar al workspace | 403. Con "Todos los miembros", puede invitar con rol Miembro o Miembro lite, nunca Admin; el link de invitación sigue siendo solo de Admin (F9-93) | I | `workspace.int › permisos` |
| F9-45 | "Compartidas conmigo" | Se abre | Lista las presentaciones con share ACTIVE para el usuario, con el rol y el dueño | E | `shared-with-me.e2e` |
| F9-46 | Un miembro que se va del workspace | Se lo quita | Pierde el acceso a las presentaciones del workspace; las suyas pasan al Admin que lo quitó (no se borran) | I | `workspace.int › baja` |


#### Motion y comportamiento visual

Valores de [[Sistema de diseño y biblioteca de componentes]]: las tolerancias son ±10 % salvo que se indique otra cosa. Con `prefers-reduced-motion`, todo pasa a fade ≤ 150 ms (DS-08).

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F9-47 | Emails en el diálogo de invitación | Se agregan | Cada chip entra con `PopIn` reducido (pico 1,05, `motion.duration.base`) y sale con fade `motion.duration.fast` | E | `invite.motion.e2e › chips` |
| F9-48 | Un comentario nuevo de otra persona | Llega | Entra con fade + translateY 8 px en `motion.duration.layout`; el badge de no resueltos cambia con `OdometerNumber` | E | `comments.motion.e2e` |
| F9-49 | Resolver un hilo | Se resuelve | Colapsa en 250 ms y desaparece de la lista (salvo con el filtro "Mostrar resueltos") | E | `comments.motion.e2e › resolver` |
| F9-50 | Presencia de otro editor | Entra o sale | Su avatar entra al `AvatarStack` con `PopIn` y sale con fade 150 ms | E | `presence.motion.e2e` |


#### F9.8 — Correcciones y cobertura de la revisión del 27-nov

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F9-51 | Un usuario sin share de la presentación | Pide la conexión de tiempo real del editor | No recibe `presentation.{id}.editor`; un intento de suscribirse se rechaza | I | `realtime-connection.int › editor sin share` |
| F9-52 | Una invitación PENDING como VIEW | El dueño le cambia el rol a EDIT | La invitación queda con EDIT y, al aceptar, el share nace con EDIT | I | `invite.int › rol pendiente` |
| F9-53 | Un share ACTIVE | Se intenta "Reenviar invitación" | 409 `INVITATION_ALREADY_ACCEPTED` | I | `invite.int › reenviar activa` |
| F9-54 | Un usuario con share COMMENT | Acepta una invitación EDIT a la misma presentación | Queda con el rol mayor (EDIT); nunca baja | I | `accept.int › rol mayor` |
| F9-55 | Un comentario abierto | COMMENT, EDIT u OWNER lo resuelven; VIEW lo intenta | Los tres primeros lo resuelven; VIEW → 403 `FORBIDDEN` | I | `comments.int › resolver por rol` |
| F9-56 | Un usuario con VIEW | Abre el panel de comentarios | Ve los comentarios, sin el campo para escribir | I, E | `comments.e2e › view` |
| F9-57 | Un miembro del workspace sin share | Lista o abre una presentación de otro | No la ve (404). Si el dueño activó "Compartir con el workspace" con COMMENT, la ve y comenta (P-24) | I | `workspace.int › privado por defecto` |
| F9-58 | Un Admin del workspace | Abre Ajustes del workspace | Ve General (nombre, logo), Permisos (quién puede invitar, compartir con el workspace por defecto) y Seguridad; un Miembro → 403 `FORBIDDEN` | I, E | `workspace-settings.int` |
| F9-59 | El diálogo de invitación | Se escriben 2 letras | El autocompletado sugiere hasta 8 miembros del propio workspace, nunca de otro | I, E | `invite.e2e › autocompletar` |
| F9-60 | La miniatura de una slide | Se elige "Agregar comentario" | Se abre el panel de comentarios de esa slide con el foco en el campo | E | `comments.e2e › desde miniatura` |
| F9-61 | El autor de un comentario | Lo edita o lo borra | Se guarda o se borra y se publica `comment.updated` / `comment.deleted`; otro usuario → 403 | I | `comments.int › editar borrar` |


#### F9.9 — Pantallas en detalle (relevamiento 27-nov)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F9-62 | El diálogo "Colaborar" recién abierto | Se enfoca el campo de emails | Se despliega el bloque con el selector de rol, el mensaje, las frases sugeridas y "Cancelar" / "Enviar" (altura animada en `motion.duration.base`); "Cancelar" lo repliega sin cerrar el diálogo | E | `invite.e2e › despliegue` |
| F9-63 | Un dueño con `collab.edit` / sin `collab.edit` | Abre el diálogo | El rol por defecto es el mayor disponible (P-149): "Puede editar" / "Puede comentar"; sin `collab.edit`, se ve el banner del plan y "Puede editar" lleva estrella y está deshabilitado | U, E | `invite.e2e › rol por defecto` |
| F9-64 | El mensaje vacío / con texto | Se toca la frase "Mira esto 👀" | El mensaje pasa a ser la frase / la frase se agrega al final, separada por un espacio | U, E | `invite.e2e › frases` |
| F9-65 | El campo de emails | Se escribe un email y se presiona Enter, coma, espacio o Tab; después Backspace con el campo vacío | Cada tecla crea el chip; Backspace borra el último chip; "Enviar" se habilita solo con un chip válido o más, y los inválidos no se envían | E | `email-chips.e2e › teclado` |
| F9-66 | Dos chips válidos | Se presiona ⌘Enter (Ctrl+Enter) | Se envía igual que con "Enviar": `Toast` "Invitaciones enviadas a 2 personas", se limpian los chips y entran 2 filas pendientes con `PopIn`; el contador "N personas tienen acceso" sube a N+2 | E | `invite.e2e › enviar` |
| F9-67 | Free con 3 colaboradores (P-21) | Abre el diálogo | El campo está deshabilitado con "Alcanzaste el límite de 3 colaboradores de tu plan." y "Ver planes", sin tener que esperar el 402 | E | `invite.e2e › límite` |
| F9-68 | Un email que ya tiene acceso / el propio email | Se agrega como chip | Chip en `warning` con "{email} ya tiene acceso. Cambia su rol en la lista." / chip en error con "No puedes invitarte a ti mismo."; ninguno de los dos se envía | E | `email-chips.e2e › duplicado y propio` |
| F9-69 | La fila del dueño en la lista | Un editor la mira | Muestra "Propietario" como texto, sin menú: el rol del dueño no se cambia ni se quita; por API, 403 | I, E | `invite.int › dueño intocable` |
| F9-70 | "Quitar acceso" de un colaborador | Se elige | Pide confirmación "¿Quitar el acceso a {Nombre}?"; al confirmar, la fila sale con fade `fast` y se publica `access.revoked` (F9-27) | E | `invite.e2e › quitar` |
| F9-71 | El `Select` "Personas de «{workspace}»" en "Sin acceso" | Se elige "Pueden comentar" | `PUT /workspace-share`, `Toast` "Acceso del workspace actualizado"; los miembros ven y comentan la presentación (F9-57) | I, E | `workspace-share.e2e` |
| F9-72 | Una fila con rebote | Se toca "Copiar link de invitación" | Se genera un token nuevo (el anterior da "Esta invitación ya no es válida"), el link se copia, se ve el `Toast` "Link copiado" y no sale ningún email; cuenta para el límite de F9-08 | I, E | `mailer-bounce.int › copiar link` |
| F9-73 | El diálogo en un ancho de 375 px | Se abre | Ocupa la pantalla completa, sin scroll horizontal; el selector de rol baja debajo del campo | E | `invite.e2e › móvil` |
| F9-74 | El panel de comentarios abierto en la slide 2 | Se pasa a la slide 3 | El panel sigue abierto, el título dice "Comentarios · Slide 3" y muestra los hilos de la slide 3 | E | `comments.e2e › cambio de slide` |
| F9-75 | 12 hilos no resueltos en la presentación | Se mira el ícono del rail | El `Badge` dice "9+"; con 3, dice "3"; con 0, no hay badge | U, E | `comments-badge.spec` |
| F9-76 | El composer vacío o solo con espacios | Se mira "Comentar" y se presiona ⌘Enter | "Comentar" está deshabilitado y ⌘Enter no publica; con texto, ⌘Enter publica y Esc limpia el composer | E | `comments.e2e › composer` |
| F9-77 | El autocompletado de "@" abierto | Se usan ↑ / ↓ y Enter; luego "@zz" | Enter inserta "@Nombre" como mención resaltada; con "@zz" se ve "Nadie con ese nombre en esta presentación"; Esc cierra la lista sin borrar el texto | E | `comments.e2e › autocompletar` |
| F9-78 | Un comentario de hace 3 minutos | Se pasa el mouse por el tiempo | Dice "hace 3 min" y el `Tooltip` muestra la fecha y la hora absolutas en el huso del perfil; el texto relativo se actualiza cada minuto sin recargar | U, E | `relative-time.spec` |
| F9-79 | El autor de un comentario | Elige "Editar" y guarda | El texto se reemplaza por un composer con "Guardar" y "Cancelar"; al guardar, el comentario muestra "(editado)" y se publica `comment.updated` | E | `comments.e2e › editar` |
| F9-80 | Un hilo resuelto | Se toca "Deshacer" en el `Toast` antes de 5 s | El hilo vuelve a abierto (igual que "Reabrir") y vuelve a contar en el `Badge` | E | `comments.e2e › deshacer resolver` |
| F9-81 | El filtro "Mostrar resueltos" encendido | Se mira un hilo resuelto | Aparece atenuado con "Resuelto por {Nombre}" y "Reabrir"; sin resueltos en la slide se ve "No hay comentarios resueltos en esta slide." | E | `comments.e2e › filtro` |
| F9-82 | Sin conexión | Se publica un comentario | El comentario queda en la lista atenuado con "No se envió." y "Reintentar", que lo reenvía sin perder el texto | E | `comments.e2e › sin conexión` |
| F9-83 | "Compartidas conmigo" sin presentaciones | Se abre | `EmptyState` "Todavía no hay nada aquí" con "Las presentaciones que otras personas compartan contigo aparecerán aquí." | E | `shared-with-me.e2e › vacío` |
| F9-84 | Configuración → Miembros como Miembro (no Admin) | Se abre | Ve la tabla sin "Invitar", sin `Select` de rol y sin ⋯ | E | `members.e2e › solo lectura` |
| F9-85 | Un Admin y `workspace.member_lite` agotado | Abre "Invitar al workspace" | "Miembro lite" está deshabilitado con estrella y el contador "Miembros lite: N de N"; "Invitar" está deshabilitado sin chips válidos | E | `members.e2e › invitar` |
| F9-86 | "Quitar del workspace" a un miembro con 4 presentaciones | Se abre la confirmación | El paso 1 muestra "Presentaciones que pasan a ti: 4"; el paso 2 confirma con "Quitar" y aplica F9-46 | E | `members.e2e › quitar` |
| F9-87 | "Nombre del workspace" sin cambios | Se edita y se toca "Deshacer" | "Guardar" y "Deshacer" se habilitan solo con cambios; "Deshacer" restaura el valor guardado y los vuelve a deshabilitar | E | `workspace-settings.e2e › general` |
| F9-88 | A editando un título que B cambia | Llega `slide.updated` | El aviso "{B} cambió este texto" aparece anclado al campo durante 4 s, con `aria-live="polite"` (F9-41) | E | `concurrent-edit.e2e › aviso` |
| F9-89 | 4 editores en la misma slide | Se mira la miniatura | Muestra 2 avatares y "+2"; el `Tooltip` lista los 4 nombres; tocar un avatar del encabezado salta a la slide de esa persona | E | `presence.e2e › miniatura` |


#### F9.10 — Decisiones del 27-nov (P-144 a P-166)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F9-90 | Una presentación con resultados (P-148) | "Puede editar" borra los resultados de una sesión y crea el link del resumen; después lo intentan COMMENT y VIEW | EDIT: 200 en los dos. COMMENT y VIEW: 403 `FORBIDDEN` y no ven ni el menú de borrar ni "Compartir resumen" (F7-56). EDIT sin `collab.edit` se degrada a COMMENT y también recibe 403 | I | `results-access.int › matriz P-148` |
| F9-91 | Un Miembro lite (P-150) | Abre Configuración → Miembros y llama a la API | `GET /api/workspace/members` devuelve 200 con todos los miembros (nombre, email, rol, presentaciones, última actividad); `PATCH` del rol y `DELETE` dan 403 `FORBIDDEN`; la tabla no tiene "Invitar", `Select` ni ⋯ | I, E | `members.int › solo lectura` |
| F9-92 | Un workspace recién creado (P-151) | Un Admin abre Permisos | "Permitir unirse con un link" está apagado; `GET /api/workspace/invite-link` devuelve `enabled: false` sin link; no existe ningún token | I, E | `invite-link.int › apagado por defecto` |
| F9-93 | Un Miembro, aun con "Quién puede invitar" en "Todos los miembros" | Llama a `PUT /api/workspace/invite-link` o a `/regenerate` | 403 `FORBIDDEN`; no ve la página Permisos | I | `invite-link.int › solo admin` |
| F9-94 | Un Admin | Enciende el link con "Miembro lite" | Se guarda un token de 32 bytes como SHA-256 (búsqueda) y cifrado (para copiarlo de nuevo), con `expiresAt` = ahora + 30 días; la UI muestra el link y "Vence el {fecha}"; el token no aparece en logs | U, I | `invite-link.int › generar` |
| F9-95 | Una persona con sesión y un link válido | Abre `/invite/workspace/{token}` y después toca "Unirte" | Abrir el link no crea nada (`GET` sin efectos); al tocar "Unirte" queda como Miembro lite, el workspace queda activo, ve "Ya eres parte de «{workspace}»" y se registra `member.joined_via_link`. Si ya era miembro, redirige sin cambios ni evento nuevo | I, E | `join-workspace.e2e › con sesión` |
| F9-96 | Una persona sin cuenta y un link válido | Crea su cuenta desde `/invite/workspace/{token}` | Al terminar el registro queda unida con el rol del link y después hace el onboarding (Fase 10); con una cuenta existente, inicia sesión y vuelve a la tarjeta para confirmar | E | `join-workspace.e2e › cuenta nueva` |
| F9-97 | Un link activo | El Admin elige "Regenerar link" y confirma | Nace un token nuevo con 30 días; el anterior da 410 `INVITE_LINK_INVALID` con "Este link ya no es válido", sin revelar el nombre del workspace | I, E | `invite-link.int › regenerar` |
| F9-98 | Un link generado hace 30 días y 1 minuto | Alguien lo usa | 410 `INVITE_LINK_INVALID`; el Admin ve "Venció el {fecha}" y "Generar link nuevo" | I (FakeClock) | `invite-link.int › vencido` |
| F9-99 | Un link activo | El Admin lo apaga y lo vuelve a encender | Al apagarlo, el token da 410; al encenderlo, se genera un token distinto y el viejo sigue dando 410 | I | `invite-link.int › apagar` |
| F9-100 | Un link con "Miembro lite" y `workspace.member_lite` agotado / un `PUT` con rol `ADMIN` | Alguien toca "Unirte" / el Admin guarda | 409 `NO_SEATS_AVAILABLE` con "Este workspace no tiene lugares disponibles. Avísale a un administrador." y sin membresía / 400 `VALIDATION_ERROR` (el link solo admite `MEMBER` y `MEMBER_LITE`) | I | `join-workspace.int › sin lugares` |
| F9-101 | 5 tokens de link inválidos desde la misma IP en el último minuto | Se intenta el 6.º | 429 `TOO_MANY_ATTEMPTS` con `Retry-After` y log WARN (el mismo limitador de F9-21) | I | `join-workspace.int › rate limit` |
| F9-102 | Encender, cambiar el rol, regenerar y apagar el link, y una unión | Ocurren | Cada uno deja una fila en `workspaceAuditEvent` (`invite_link.enabled`, `invite_link.role_changed`, `invite_link.regenerated`, `invite_link.disabled`, `member.joined_via_link`) con `actorId` y fecha, sin el token | I | `workspace-audit.int` |
| F9-103 | Una persona con el mismo dominio de email que el workspace (P-152) / la página Miembros (P-166) | Inicia sesión sin invitación ni link / un Admin busca cómo exportar | No ve ni se une al workspace / no hay "Exportar" ni endpoint de exportación de miembros | I, E | `workspace.int › fuera del mvp` |
| F9-104 | Un Admin (P-144) | Abre Configuración → Seguridad | Ve solo "Exigir verificación en dos pasos a todos los miembros" (P-171), el estado de la verificación de cada miembro y "Sesiones abiertas"; no hay SSO, SCIM, dominios, grupos, badges Enterprise ni "Contactar ventas". Un Miembro → 403 `FORBIDDEN` | E, I | `workspace-security.e2e › contenido` |
| F9-105 | 5 miembros, 2 con verificación en dos pasos activa | Un Admin mira Seguridad | El resumen dice "2 de 5 miembros" y cada fila tiene su `Badge`; el Admin no puede activarla ni desactivarla por otro: solo verla y, en Completo, exigirla (F9-112) | I, E | `workspace-security.int › 2fa` |
| F9-106 | Lucas, Miembro, con 3 sesiones abiertas y el editor abierto | Un Admin elige "Cerrar sesiones" y confirma | Se revocan las 3; la siguiente llamada de Lucas da 401 `UNAUTHENTICATED` y su pestaña vuelve al login; queda `member.sessions_revoked` en `workspaceAuditEvent`. Sobre el dueño del workspace (si no es él mismo) → 403 | I, E | `workspace-security.int › cerrar sesiones` |
| F9-107 | Cualquier cuenta (P-165) | Abre Mi cuenta → Notificaciones | Ve exactamente las categorías del catálogo de [[Spec - Notificaciones]] (NOT-10), sin interruptores extra por tipo | E | `preferences.e2e › solo categorías` |
| F9-108 | Ana, Miembro, con `themes.share_workspace` (P-153) | Comparte su tema «Marca UNSAM» desde el panel Temas | `PUT /api/themes/:id/workspace-share` da 200; el tema aparece para todos los miembros (Miembro lite incluido) en el panel Temas y en General → "Temas compartidos"; otro miembro lo aplica, pero editarlo o borrarlo da 403 | I, E | `theme-share.int › compartir` |
| F9-109 | Un workspace sin `themes.share_workspace` / un Miembro lite | Intenta compartir un tema | 402 `UPGRADE_REQUIRED` con `feature='themes.share_workspace'` y el paywall / 403 `FORBIDDEN` | I | `theme-share.int › permisos` |
| F9-110 | Un tema compartido usado en 3 presentaciones | Un Admin (o quien lo compartió) elige "Dejar de compartir" y confirma; otro Miembro lo intenta | Deja de ofrecerse en el panel Temas y en la lista; las 3 presentaciones lo conservan aplicado. El otro Miembro recibe 403 | I, E | `theme-share.int › dejar de compartir` |
| F9-111 | Ana compartió un tema | Un Admin la quita del workspace (F9-46) | El tema pasa a ese Admin y sigue compartido; las presentaciones que lo usan no cambian | I | `theme-share.int › baja de quien compartió` |


#### Decisiones 27-nov (P-171 a P-177)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F9-112 | Un Admin con 2FA activa en un workspace Completo y 3 de 8 miembros sin ella (P-171) | Prende "Exigir verificación en dos pasos a todos los miembros" | Ve un `ConfirmDialog` que dice "3 miembros no la tienen activa"; al confirmar, `PUT` da 200, `status = GRACE` y `graceEndsAt` = ahora + `TWO_FACTOR_GRACE_DAYS` días | I, E | `workspace-2fa-requirement.int › prender` |
| F9-113 | Un Admin **sin** 2FA activa | Intenta prender la exigencia | El `Switch` está deshabilitado con el `Tooltip` "Activa primero la verificación en dos pasos en tu cuenta"; por API, 409 `ADMIN_TWO_FACTOR_REQUIRED` y nada cambia | I, E | `workspace-2fa-requirement.int › admin sin 2fa` |
| F9-114 | Un workspace Gratis (sin `security.require_2fa`) / un Miembro | Intenta prender la exigencia | 402 `UPGRADE_REQUIRED` con `feature='security.require_2fa'` y el clic abre `UpgradeDialog` / 403 `FORBIDDEN` | I, E | `workspace-2fa-requirement.int › permisos` |
| F9-115 | La exigencia recién prendida | Se confirma | Los 3 miembros sin 2FA reciben `workspace.two_factor_required` (aviso en la app y email, con la fecha límite); los que ya la tienen no reciben nada; un día antes del fin, los que siguen sin ella reciben `workspace.two_factor_reminder` | I (FakeClock) | `workspace-2fa-requirement.int › avisos` |
| F9-116 | Lucas, Miembro sin 2FA, durante la gracia | Usa el workspace | Puede trabajar normalmente y ve el `Banner` con la fecha y "Activar ahora", que lo lleva a "Mi cuenta → Verificación en dos pasos" | E | `workspace-2fa-requirement.e2e › gracia` |
| F9-117 | La gracia vencida y Lucas todavía sin 2FA | Abre el workspace o llama a cualquier recurso del workspace | 403 `TWO_FACTOR_REQUIRED` y la app lo lleva a "Mi cuenta → Verificación en dos pasos"; Mi cuenta, cerrar sesión y salir del workspace siguen funcionando; sus otros workspaces y la audiencia de sus sesiones no se ven afectados. Al activar TOTP y guardar los códigos de recuperación (P-172), entra sin volver a iniciar sesión | I (FakeClock), E | `workspace-2fa-requirement.int › bloqueo` |
| F9-118 | La exigencia vigente con la gracia vencida | Ana acepta una invitación o se une con un link | La página de invitación muestra "Este workspace exige verificación en dos pasos"; al aceptar, Ana va directo a activarla y hasta entonces recibe `TWO_FACTOR_REQUIRED`. Si la gracia sigue corriendo, tiene el resto del plazo | I, E | `workspace-2fa-requirement.int › invitados` |
| F9-119 | La exigencia vigente y Lucas con 2FA activa | Lucas la desactiva en Mi cuenta | Queda bloqueado en el acto (sin gracia nueva): la siguiente llamada al workspace da 403 `TWO_FACTOR_REQUIRED` | I | `workspace-2fa-requirement.int › desactivar propia` |
| F9-120 | La exigencia vigente en un workspace Completo | El plan baja a Gratis y después vuelve a Completo | Al bajar: `status = SUSPENDED_BY_PLAN`, `requireTwoFactor` se conserva, nadie queda bloqueado, Seguridad muestra "Suspendida: tu plan ya no la incluye" y los Admins reciben `workspace.two_factor_requirement_suspended`. Al volver: `status = GRACE` con un `graceEndsAt` nuevo para quien no la tenga | I (FakeClock) | `workspace-2fa-requirement.int › plan` |
| F9-121 | Prender, apagar, suspender por plan y reanudar la exigencia | Ocurren | Cada uno deja una fila en `workspaceAuditEvent` (`security.two_factor_required_enabled`, `…_disabled`, `…_suspended`, `…_resumed`) con `actorId` (nulo si lo hizo el sistema), fecha y la cantidad de miembros sin 2FA; al apagarla, los bloqueados vuelven a entrar | I | `workspace-audit.int › 2fa` |

## Patrones de diseño usados

- **Specification**: `PresentationAccessPolicy.can(actor, action, presentation)`, con `action ∈ { VIEW, COMMENT, EDIT, PRESENT, SHARE, DELETE }`. Combina el rol del share, el rol en el workspace y el entitlement (`collab.edit`). Todo endpoint de presentación pasa por este guard. Reemplaza el chequeo simple de dueño de las Fases 1 y 2.
- **Ports & Adapters, puerto nuevo**: `Mailer`, con `send(message: LocalizedEmail)`. El default es `SmtpMailer` (Mailpit en desarrollo) y los externos previstos son `ResendMailer` y `SesMailer`. Tiene suite de contrato (envía, respeta reply-to y texto plano, y reporta los rebotes como error tipado). Las plantillas se escriben con **React Email** dentro de `apps/api`, así se renderizan igual con cualquier adapter.
- **Transactional Outbox (reutiliza la Fase 7)**: `InvitationCreated` y `CommentMentioned` se guardan en el outbox. `SendInvitationEmail` y `SendMentionEmail` son consumidores idempotentes (`eventId`).
- **Observer en tiempo real (reutiliza la Fase 1)**: canal `presentation.{id}.editor` con eventos `comment.*`, `slide.updated`, `presence.updated` y `access.revoked`. La presencia por slide vive en `KeyValueStore` con TTL de 30 s y heartbeat.
- **Token de un solo uso**: `InvitationToken` es un VO con 32 bytes aleatorios. Se guarda **hasheado** (SHA-256) y vence a los 14 días.
- **Token reutilizable del workspace**: `WorkspaceInviteLinkToken` reutiliza la generación y el hash de `InvitationToken`, pero no se consume al usarse, vence a los 30 días y además se guarda cifrado para que el Admin pueda volver a copiarlo. La política de quién puede unirse vive en `WorkspaceJoinPolicy` (rol del link, lugares disponibles, membresía previa).

## Contratos

```ts
export const ShareRole = z.enum(['VIEW', 'COMMENT', 'EDIT'])
export const InviteRequest = z.object({ emails: z.array(z.string().email()).min(1).max(20), role: ShareRole, message: z.string().max(500).optional() })
export const CollaboratorDto = z.object({ id: z.string().uuid(), email: z.string().email(), name: z.string().nullable(), role: z.union([ShareRole, z.literal('OWNER')]), status: z.enum(['PENDING', 'ACTIVE']) })
export const CommentDto = z.object({ id: z.string().uuid(), slideId: z.string().uuid(), parentId: z.string().uuid().nullable(), author: UserMiniDto, body: z.string().max(1000), mentions: z.array(z.string().uuid()), resolved: z.boolean(), createdAt: z.string().datetime() })
export const WorkspaceInviteLinkDto = z.object({ enabled: z.boolean(), role: z.enum(['MEMBER', 'MEMBER_LITE']).nullable(), url: z.string().url().nullable(), expiresAt: z.string().datetime().nullable() })
export const UpdateInviteLinkRequest = z.object({ enabled: z.boolean(), role: z.enum(['MEMBER', 'MEMBER_LITE']).optional() })
export const WorkspaceSecurityMemberDto = z.object({ userId: z.string().uuid(), name: z.string(), email: z.string().email(), twoFactorEnabled: z.boolean(), twoFactorStatus: z.enum(['ACTIVE', 'PENDING', 'BLOCKED', 'NOT_REQUIRED']), openSessions: z.array(z.object({ id: z.string(), device: z.string(), browser: z.string(), lastActiveAt: z.string().datetime() })) })
export const TwoFactorRequirementDto = z.object({ required: z.boolean(), status: z.enum(['OFF', 'GRACE', 'ENFORCED', 'SUSPENDED_BY_PLAN']), graceEndsAt: z.string().datetime().nullable(), membersWithoutTwoFactor: z.number().int() })
export const UpdateTwoFactorRequirementRequest = z.object({ required: z.boolean() })
export const SharedThemeDto = z.object({ themeId: z.string().uuid(), name: z.string(), sharedBy: UserMiniDto, sharedAt: z.string().datetime() })
export const EditorEvents = { 'comment.created': CommentDto, 'comment.resolved': z.object({ id: z.string().uuid() }), 'slide.updated': SlideUpdatedPayload, 'presence.updated': PresencePayload, 'access.revoked': z.object({ userId: z.string().uuid() }) }
```

## Backend

### Schema (migración `0009_collaboration`)

```ts
presentationShare: id uuid pk, presentationId → presentation (cascade), userId → user null, email varchar(254), role varchar(8), status varchar(8), tokenHash char(64) unique null, tokenExpiresAt null, invitedBy → user, invitedAt, acceptedAt null
                   unique (presentationId, userId) where userId is not null
comment:           id uuid pk, slideId → slide (cascade), parentId → comment null, authorId → user, body varchar(1000), resolved boolean default false, resolvedBy → user null, createdAt
commentMention:    commentId → comment (cascade), userId → user; pk (commentId, userId)
notification:      id uuid pk, userId → user, type varchar(30), payload jsonb, readAt null, createdAt
workspaceInviteLink: workspaceId → organization pk, tokenHash char(64) unique, tokenCiphertext text, role varchar(12), expiresAt, createdBy → user, createdAt
                   (apagar el link borra la fila)
workspaceAuditEvent: id uuid pk, workspaceId → organization, actorId → user null, type varchar(40), payload jsonb, createdAt
                   index (workspaceId, createdAt desc)
workspaceSecurityPolicy: workspaceId → organization pk, requireTwoFactor boolean default false, graceEndsAt null, suspendedByPlan boolean default false, updatedBy → user, updatedAt
                   (vigente = requireTwoFactor y no suspendedByPlan; bloquea solo si ahora > graceEndsAt)
themeWorkspaceShare: themeId → theme (cascade) pk, workspaceId → organization, sharedBy → user, sharedAt
```

`workspaceAuditEvent` no tiene pantalla en el MVP: queda para soporte y se consulta desde la consola (Fase 8.2). Se guarda 1 año.

Better Auth ya provee `organization`, `member` (con rol) e `invitation` para el workspace. Los roles `admin`, `member` y `member_lite` se configuran en su plugin de organizaciones.

### Endpoints

| Método | Ruta | Use case |
|---|---|---|
| GET / POST | `/api/presentations/:id/collaborators` | `ListCollaborators`, `InviteCollaborators` |
| PATCH / DELETE | `/api/presentations/:id/collaborators/:shareId` | `ChangeCollaboratorRole`, `RemoveCollaborator` |
| POST | `/api/presentations/:id/collaborators/:shareId/resend` | `ResendInvitation` |
| GET / POST | `/api/invitations/:token` · `/accept` | `GetInvitation`, `AcceptInvitation` |
| GET / POST | `/api/slides/:id/comments` | `ListComments`, `CreateComment` (parsea las @menciones) |
| POST | `/api/comments/:id/resolve` · `/reopen` | `ResolveComment`, `ReopenComment` |
| PATCH / DELETE | `/api/comments/:id` | `EditComment`, `DeleteComment` (solo el autor; publica `comment.updated` / `comment.deleted`) |
| PUT | `/api/presentations/:id/workspace-share` | `ShareWithWorkspace` (P-24) |
| GET / PATCH | `/api/workspace/settings` | `GetWorkspaceSettings`, `UpdateWorkspaceSettings` (solo Admin) |
| GET | `/api/workspace/members/search?q=` | `SearchWorkspaceMembers` (máximo 8) |
| GET | `/api/notifications` · POST `/read` | `ListNotifications`, `MarkNotificationsRead` |
| GET | `/api/shared-with-me` | `ListSharedWithMe` |
| GET | `/api/workspace/members` | `ListWorkspaceMembers` (todo miembro, solo lectura salvo Admin; P-150) |
| GET / PUT | `/api/workspace/invite-link` | `GetWorkspaceInviteLink`, `UpdateWorkspaceInviteLink` (solo Admin; encender, apagar, rol) |
| POST | `/api/workspace/invite-link/regenerate` | `RegenerateWorkspaceInviteLink` (solo Admin) |
| GET / POST | `/api/workspace-invites/:token` · `/join` | `GetWorkspaceInvitePreview` (sin efectos), `JoinWorkspaceWithLink` |
| GET | `/api/workspace/security` | `GetWorkspaceSecurityOverview` (solo Admin; P-144) |
| GET / PUT | `/api/workspace/security/two-factor-requirement` | `GetTwoFactorRequirement`, `UpdateTwoFactorRequirement` (solo Admin con 2FA activa; `security.require_2fa`; P-171) |
| DELETE | `/api/workspace/members/:userId/sessions` | `RevokeMemberSessions` (solo Admin) |
| GET | `/api/workspace/shared-themes` | `ListWorkspaceSharedThemes` |
| PUT / DELETE | `/api/themes/:id/workspace-share` | `ShareThemeWithWorkspace`, `UnshareThemeFromWorkspace` (P-153; el botón está en la Fase 10) |

## Frontend

- **Editor**:
  - `CollaboratorAvatars` + `InviteDialog` (chips de email con validación zod, `RoleSelect` con estrella, frases sugeridas, lista con estado y menú);
  - `CommentsPanel` (hilos, @menciones con autocompletado, resolver/reabrir, filtro);
  - `PresenceDots` sobre las miniaturas;
  - `AccessRevokedOverlay`.
- **`(app)/invite/[token]`**: fondo de solo lectura + `AuthModal`; después de aceptar redirige a la presentación con el rol.
- **Modos de la vista** según el rol: `VIEW` es solo lectura, sin panel de edición; `COMMENT` es solo lectura con el panel de comentarios.
- **Notificaciones**: campana en el header (que ya existe en el layout de la Fase 10) con la lista y "marcar como leídas".
- **Configuración del workspace**: `InviteLinkSection` (Permisos), `WorkspaceSecurityPage`, `SharedThemesSection` (General) y la ruta `(app)/join/[token]` con `JoinWorkspaceCard`.

## Observabilidad

- **Logs INFO**: `invitation.created` / `accepted` / `revoked` (con `presentationId` y rol, **sin el email en claro**: se loguea un hash) y `mail.sent` (adapter, plantilla, idioma y latencia).
- **Logs WARN**: rebote de email, token inválido o vencido usado más de 5 veces desde la misma IP (invitaciones y link del workspace).
- **Logs INFO del workspace**: `workspace.invite_link.*`, `workspace.member.joined_via_link` y `workspace.member.sessions_revoked`, con `workspaceId` y `actorId`, nunca el token.
- **Exigencia de 2FA**: logs INFO `workspace.two_factor_requirement.*` (enabled, disabled, suspended, resumed) y métrica `tribu.workspace.two_factor_blocked` (rechazos `TWO_FACTOR_REQUIRED` por workspace) para ver si la gracia alcanza.
- **Métricas**:
  - `tribu.mail.sent` / `tribu.mail.failed` (por adapter);
  - `tribu.invitations.acceptance_rate` (aceptadas ÷ enviadas, semanal);
  - `tribu.editor.presence` (gauge).

## Tests

- **Unitarios**:
  - `PresentationAccessPolicy`: matriz rol × acción × entitlement;
  - `InvitationToken`: hash, vencimiento y uso único;
  - el parser de @menciones (ignora emails y menciones a no colaboradores).
- **Contrato**: `mailerContract` contra `SmtpMailer` + Mailpit (Testcontainers) y contra `InMemoryMailer`; Resend en el job nocturno.
- **Integración**:
  - una invitación crea el share y el evento en el outbox en la misma transacción (CA1);
  - aceptar con otro email (CA2);
  - "comentar" recibe 403 al editar (CA3);
  - una mención reintentada envía un solo email (CA5);
  - quitar el acceso publica `access.revoked` (CA7).
- **E2E**: el dueño invita con "Puede comentar" y el invitado abre el link desde Mailpit, crea su cuenta, comenta mencionando al dueño; el dueño ve el badge y lo resuelve.

## Verificación

- [ ] Los emails en Mailpit se ven bien en es y en en, con texto plano.
- [ ] Dos navegadores editando la misma slide: los cambios y la presencia se ven en vivo.
- [ ] Quitar el acceso con la presentación abierta del otro lado.

## Fuera del alcance del MVP

- **Unión automática por dominio de email** (descubrimiento del workspace, con o sin aprobación de un Admin): requiere verificar el dominio; se evalúa con el plan institucional (P-152).
- **Exportar la lista de miembros** (P-166).
- **Grupos de miembros, SSO del workspace y de participantes, SCIM y control de dominio**: no se muestran ni como teaser (P-144).
- **Tema por defecto del workspace** (P-153).
- **Edición colaborativa carácter por carácter (CRDT)** (F9.5).

## Visto en la referencia, sin decidir

Todo lo relevado quedó decidido el 27-nov:

- **Link de invitación al workspace**: Decidido: P-151 (F9.7).
- **Exportar la lista de miembros**: Decidido: P-166 (fuera del MVP).
- **Descubrimiento del workspace por dominio de email**: Decidido: P-152 (fuera del MVP).
- **Grupos, SSO, SCIM y control de dominio; contenido de "Seguridad"**: Decidido: P-144 (P9.8).
- **Tema por defecto del workspace y temas compartidos**: Decidido: P-153 (F9.8; el tema por defecto, después).
- **Interruptores de notificaciones por tipo en la cuenta**: Decidido: P-165 (solo las categorías de [[Spec - Notificaciones]]).
- **Exigir verificación en dos pasos a los miembros del workspace**: Decidido: P-171 y P-172 (F9.6; solo Completo, `security.require_2fa`).
