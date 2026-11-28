---
proyecto: tribu
tipo: spec técnica
estado: diseño
rama base: develop
---

# Spec — Sesión en vivo y unión por código (Fase 1)

Plan: [[Plan de implementación - Tribu MVP]] · Arquitectura: [[Arquitectura - Monolito modular hexagonal]] · Índice: [[Indice]]

## Depende de

Nada: es la primera fase. Crea el monorepo, la autenticación del presentador y los puertos transversales `RealtimeGateway`, `RealtimeTokenIssuer`, `RealtimeClient`, `KeyValueStore`, `RateLimiter`, `Clock`, `IdGenerator`, `Telemetry` e `IdentityProvider`, cada uno con su adapter propio y su suite de contrato. También crea `packages/i18n` con los catálogos `es-419` y `en` (ver [[Spec - Multilenguaje (i18n)]]).

**Queda sin resolver al terminar**: la presentación tiene una sola slide de texto, sin preguntas (Fase 2) y sin navegación entre slides (Fase 3).

## Flujos de usuario

**F1.1 — Registro e ingreso del presentador.** Se registra con email y contraseña, con Google o con Microsoft (P-26). Si olvidó la contraseña, la recupera por email. Entra a `/app`, que en esta fase es una lista simple con "Nueva presentación". Al registrarse se le crea un workspace personal (organización de Better Auth).

**F1.2 — Crear y presentar.** "Nueva presentación" crea una presentación llamada "Presentación sin título" **sin slides** (P-20): el editor muestra el estado vacío "¿Qué quieres crear?" con "Empezar de cero", que agrega una slide de texto (solo el título, editable en línea). "Presentar" queda deshabilitado mientras no haya slides. Con "Presentar" se abre la vista de pantalla completa en **lobby**: Desde la Fase 2, "Empezar de cero" abre el catálogo de tipos de slide en vez de agregar una slide de texto (F2-79).
- el título de la slide;
- "Entra en tribu.app/join con el código" y el código en grupos de 4 ("7755 5238");
- un QR que apunta a `/v/{voteKey}?source=qr` (P-105);
- el contador "N conectados" ("Esperando participantes" con 0) y los avatares de quienes van entrando.

**F1.3 — Unirse como participante (celular).**
1. En `/join` hay un único campo numérico: "Ingresa el código que ves en la pantalla".
2. Con un código válido, pasa a `/v/{voteKey}?source=code`. Cada camino de entrada marca su canal en `source` (código, QR, link o embebido) y el canal queda en el evento de producto `participant_joined` (P-105, R1.14).
3. Ahí aparecen un avatar y un nombre aleatorio ya cargados (máximo 30 caracteres), editables. Toca "Entrar", o "Saltar" para entrar como **anónimo** con el avatar elegido y sin nombre (P-102). El nombre es obligatorio solo en el quiz (lo pide la [[Spec - Quiz competitivo|Fase 4]] al empezar), con "Pedir nombre" activo (F3-42) y con `accountRequired` (Fase 12); en esos casos no se ofrece "Saltar".
4. Queda en "Ya estás adentro, {nombre}. Mira la pantalla" ("Ya estás adentro. Mira la pantalla" si entró como anónimo).
5. Si recarga el navegador, sigue adentro con el mismo nombre y avatar.
6. Si la sesión tiene `accountRequired` (evaluación en vivo, Fase 12), la unión redirige a ingresar y vuelve a la sesión; el nombre es el de la cuenta (F12-50).

**F1.4 — Errores.**
- Código inexistente o vencido: el mensaje repite el código escrito, "No encontramos el código 1234 5678. Revisa los números" (P-103). Con el campo vacío o incompleto, "Continuar" queda deshabilitado y no hay mensaje.
- Sesión terminada: "Esta presentación ya terminó" (mismo texto en F1-20 y F3-36).
- Demasiados intentos con códigos inválidos: "Espera un momento antes de volver a intentarlo".
- Pérdida de conexión: aparece el banner "Reconectando…" y la app se recupera sola.

**Presentador ausente (P-106).** Si el presentador sale de la vista de presentación (Salir, Esc, cierra la pestaña o pierde la conexión), la sesión sigue igual (R1.12) y los participantes pueden seguir respondiendo. Pasados 10 s sin que vuelva, el celular muestra un aviso suave arriba del contenido: "El presentador no está en este momento" / "Tus respuestas igual se guardan". El aviso no bloquea nada y se va solo cuando el presentador vuelve (R1.13).

**Mi cuenta (esta spec es la dueña del contenido).** Qué datos de la cuenta existen y cómo se cambian se define acá; las demás specs suman campos o dibujan la pantalla y referencian esta lista.
- **Esta fase** (F1-81, `GET/PATCH /api/me`, P-170): nombre (de 1 a 80 caracteres, recortado); email (manda un link de verificación y el email viejo sigue vigente hasta confirmar); contraseña (pide la actual, 400 `WRONG_CURRENT_PASSWORD`; reglas de R1.9); idioma, con "Automático (idioma del navegador)" por defecto (P-33); huso horario (P-47).
- **Pantalla mínima en esta fase (P-170)**: `/app/settings/account` con Nombre, Email, Contraseña e Idioma y huso horario, a la que se llega desde el menú del avatar de `/app` ("Mi cuenta" y "Salir"). Es lo que necesita R0b para F1-81 (ver P1.5). La 2FA de usuarios no se activa acá: la activación (TOTP + 10 códigos de recuperación, P-171/P-172) vive en "Mi cuenta" de la Fase 10, y la exigencia por workspace, en Seguridad de la Fase 9.
- **Tus datos (R2b, con C15)**: "Descargar mis datos" (exportación de `PersonalDataContributor`, flujo de datos personales de R2b) y **"Eliminar cuenta"** (P-163, R1.17). Se suman a la pantalla mínima en R2b, porque la baja es un derecho de la Ley 25.326 y no puede esperar a la Fase 10 (R4a).
- **Cerrar sesión en los demás dispositivos** (P-163, R1.16): use case y endpoint de esta spec; el botón lo dibuja la Fase 10.
- **Apariencia** (P-162, R1.18): "Según el sistema" (por defecto), "Claro" u "Oscuro"; se guarda en el perfil y la dibuja la Fase 10.
- **Lo suma la [[Spec - Biblioteca, plantillas, temas y onboarding|Fase 10]]**: imagen de perfil y "Reducir movimiento" (F10-100, F10-101), el selector de Apariencia, el botón "Cerrar sesión en los demás dispositivos" y la pantalla completa `/app/settings/account` (layout de configuración con secciones plegables), que reemplaza a la mínima y reusa su diálogo "Eliminar cuenta".
- **Lo suma [[Spec - Notificaciones]]**: la sección "Notificaciones" (NOT.4) y los avisos de seguridad al cambiar email o contraseña.

### Pantallas en detalle

Fuente: [[Relevamiento detallado - En vivo]] (partes A1, B1, B10 y D), medido el 27-nov. Las medidas de la referencia solo fijan proporciones; los estilos salen de los tokens y componentes de [[Sistema de diseño y biblioteca de componentes]]. Los textos son propios. La navegación entre slides, la barra de presentación y los estados del participante durante la presentación están en [[Spec - Modo presentación]] (pantallas P3.1 a P3.10).

#### P1.1 — Ingreso del código (`/join`)

**Mapa de zonas**

| Zona | Posición y tamaño | Contenido |
|---|---|---|
| Arriba | Barra de 56 px, ancho completo | Logo de Tribu (centrado en el celular, a la izquierda en escritorio) |
| Centro | Columna de 400 px máx. En escritorio (≥ 768 px), centrada en vertical; en el celular, con márgenes laterales de 24 px y arrancando a 96 px del borde superior, para que el teclado virtual no tape el botón | Título "Ingresa el código que ves en la pantalla" (24 px, `font-body`); campo de código (alto 52 px, `font-mono` 24 px); mensaje de error debajo del campo; botón "Continuar" (ancho completo en el celular, 160 px en escritorio, centrado) |
| Abajo | Pie, separado 48 px del contenido | "¿Quieres crear tus propias presentaciones?" + "Crear cuenta" (F1-84). Es el único lugar de la pantalla con "Crear cuenta": la barra superior no lleva enlaces (P-104); franja `surface-sunken` con "Al usar Tribu aceptas los Términos y la Política de privacidad" (links) |

Sin scroll horizontal en ningún ancho desde 320 px.

**Controles**

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Campo de código | Centro | Componente nuevo: `JoinCodeInput` (sobre `Input`; hace falta porque agrupa "#### ####" mientras se escribe, filtra no dígitos y normaliza lo pegado; `Input` no tiene máscara) | normal, hover, focus (borde 2 px `primary`), error (borde `danger`), disabled (mientras valida) | Escribir o pegar | Solo entran dígitos; se agrupa solo como "1234 5678"; máximo 8 dígitos; autofoco al cargar; `inputmode=numeric`, `autocomplete=off` | Enter envía si hay 8 dígitos |
| Continuar | Bajo el campo | `Button` primary lg | disabled (menos de 8 dígitos o esperando `Retry-After`), normal, hover, focus, cargando (spinner, ancho fijo) | Clic o Enter | `GET /api/join/:joinCode` → 200 navega a `/v/{voteKey}?source=code` (P-105); error → mensaje bajo el campo, foco al campo con el texto seleccionado | Enter |
| Mensaje de error | Bajo el campo, 8 px | Texto `danger` 14 px, `role=alert`, enlazado con `aria-describedby` | oculto, visible | — | Desaparece al editar el campo | — |
| Crear cuenta | Pie | `Button` ghost sm | normal, hover, focus | Clic | Va a `/signup` | — |
| Términos / Privacidad | Franja legal | Link | normal, hover, focus | Clic | Abre la página en la misma pestaña | — |

**Estados de la pantalla**

| Estado | Qué se ve | Texto |
|---|---|---|
| Vacía | Campo vacío con autofoco y "Continuar" deshabilitado | Placeholder "1234 5678" |
| Cargando | "Continuar" con spinner y campo en solo lectura | — |
| Error: código inexistente o vencido (404, 410 `JOIN_CODE_EXPIRED`) | Campo con borde `danger`; el mensaje repite el código tal como se envió, con formato "#### ####" (P-103) | "No encontramos el código {código}. Revisa los números" |
| Error: sesión terminada (410 `SESSION_ENDED`) | Igual | "Esta presentación ya terminó" |
| Error: demasiados intentos (429) | "Continuar" deshabilitado con cuenta regresiva según `retryAfterSeconds` | "Espera un momento antes de volver a intentarlo" y, en el botón, "Vuelve a intentarlo en N s" |
| Error: sin red | Campo conserva lo escrito | "No hay conexión. Revisa tu internet y vuelve a intentarlo" |
| Participación cerrada (409 `PARTICIPATION_DISABLED`, Fase 3) | Igual que un error | "La participación está cerrada" |
| Sin permiso | No aplica: `/join` es público | — |
| Límite del plan | No aplica: los participantes son ilimitados en todos los planes (P-4) | — |

#### P1.2 — Nombre y avatar (`/v/{voteKey}`, primera vez)

**Mapa de zonas**

| Zona | Posición y tamaño | Contenido |
|---|---|---|
| Arriba | `ParticipantShell`: barra de 56 px con el logo | — |
| Centro | Columna de 480 px máx. (márgenes de 24 px en el celular) | Título "¿Cómo quieres que te vean?" (24 px); avatar de 120 px, tocable, con un ícono de lápiz de 32 px abajo a la derecha; etiqueta "Tu nombre"; campo con el nombre propuesto y `CharCounterRing` de 30; botón "Entrar"; debajo, "Saltar" con la ayuda "Entrarás como anónimo" (14 px, `fg-muted`) (P-102) |
| Abajo | Pie de `ParticipantShell` | "Crea tu propia presentación" |
| Hoja inferior | `Sheet` al tocar el avatar | Grilla de avatares de 4 columnas (64 px cada uno) con el elegido marcado con anillo `primary` |

En escritorio la columna queda centrada en vertical; la hoja inferior pasa a `Dialog` de 400 px.

**Controles**

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Avatar | Centro | `Avatar` dentro de un `IconButton` filled con `aria-label` "Cambiar avatar" | normal, hover, focus, pressed | Tocar | Abre el selector de avatares | Enter o Space |
| Selector de avatares | Hoja inferior | Componente nuevo: `AvatarPicker` (grilla accesible con flechas y selección única; no hay otro selector de imagen en el catálogo) dentro de `Sheet` | normal, hover, focus, seleccionado | Tocar un avatar | Cambia el avatar y cierra la hoja; arrastrar hacia abajo o Esc cierra sin cambios | Flechas, Enter, Esc |
| Campo "Tu nombre" | Centro | `Input` + `CharCounterRing` | normal, focus (al enfocar se selecciona todo el texto propuesto), error, disabled (mientras se une) | Escribir | Valida R1.3 en el cliente al confirmar | Enter confirma |
| Entrar | Bajo el campo | `Button` primary lg, ancho completo en el celular | normal, hover, focus, disabled (campo vacío), cargando | Tocar o Enter | `POST /api/v/:voteKey/participants` → pasa a P1.3 | Enter |
| Saltar | Bajo "Entrar", 12 px | `Button` ghost lg, ancho completo en el celular | normal, hover, focus, disabled (mientras se une), cargando; no se muestra con "Pedir nombre" (F3-42) ni con `accountRequired` (confirmado, P-175) | Tocar | `POST /api/v/:voteKey/participants` con `nickname: null` y el avatar elegido → pasa a P1.3 como anónimo (P-102, F1-103) | — |

**Estados de la pantalla**

| Estado | Qué se ve | Texto |
|---|---|---|
| Cargando | `Skeleton` del avatar y del campo mientras se resuelve el `voteKey` | — |
| Nombre vacío | "Entrar" deshabilitado | — |
| Nombre inválido (400 `INVALID_NICKNAME`) | Campo con borde `danger` y mensaje debajo | Vacío o solo espacios: "Escribe un nombre"; más de 30: "Usa hasta 30 caracteres"; caracteres de control: "Ese nombre tiene caracteres no permitidos" |
| `voteKey` inexistente (404) | `EmptyState` con botón "Ingresar un código" que lleva a `/join` | "No encontramos esa presentación. Revisa el link" |
| Sesión terminada (410) | `EmptyState` | "Esta presentación ya terminó" |
| Sin red | `ConnectionBanner` y "Entrar" deshabilitado | "Reconectando…" |
| Sin permiso | Con `accountRequired` (Fase 12), redirige a ingresar y vuelve (F1.3, paso 6) | — |
| Límite del plan | No aplica (P-4). Con "Pedir nombre" activo (Fase 3, F3-42), el campo arranca vacío, sin propuesta y sin "Saltar" | — |

#### P1.3 — Espera: "Ya estás adentro"

**Mapa de zonas**

| Zona | Posición y tamaño | Contenido |
|---|---|---|
| Arriba | `ParticipantShell` (desde la Fase 3 suma la barra de progreso superior y el menú) | Logo |
| Avisos | Debajo de la barra, ancho completo | `ConnectionBanner` y el aviso de presentador ausente (`InlineNotice` informativo, P-106) |
| Centro | Columna de 480 px máx., centrada en vertical | Avatar de 96 px con `PopIn`; "Ya estás adentro, {nombre}" (24 px; "Ya estás adentro" si es anónimo); "Mira la pantalla" (16 px, `fg-muted`); botón "Cambiar nombre o avatar" ("Ponerte un nombre" si es anónimo) |
| Abajo | Pie | "Compartir código" (desde la Fase 3, F3-72) y "Crea tu propia presentación" |

**Controles**

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Cambiar nombre o avatar | Centro, bajo el texto | `Button` ghost sm | normal, hover, focus | Tocar | Vuelve a P1.2 con los datos actuales, en modo edición ("Guardar" y "Cancelar") | — |
| Guardar (modo edición) | Como "Entrar" en P1.2 | `Button` primary lg | normal, disabled, cargando | Tocar | `PATCH /api/v/:voteKey/participants/me` y vuelve a la espera con el nombre nuevo (F1-38) | Enter |
| Cancelar (modo edición) | Debajo de Guardar | `Button` ghost | normal, hover, focus | Tocar | Vuelve a la espera sin cambios | Esc |
| Crea tu propia presentación | Pie | `Button` ghost sm | normal, hover, focus | Tocar | Abre el registro en una pestaña nueva, para no perder la sesión | — |

**Estados de la pantalla**

| Estado | Qué se ve | Texto |
|---|---|---|
| Normal | Avatar y textos | "Ya estás adentro, {nombre}" / "Mira la pantalla" |
| Anónimo (P-102) | Avatar y textos sin nombre | "Ya estás adentro" / "Mira la pantalla" |
| Presentador ausente (R1.13) | `InlineNotice` informativo arriba del contenido, con fade `base`; se va solo al volver el presentador | "El presentador no está en este momento" / "Tus respuestas igual se guardan" |
| Sin red | `ConnectionBanner` superior (aparece al pasar 1 s desconectado, DS-22); al volver, se pide el snapshot y se resincroniza | "Reconectando…" |
| Sesión terminada | El contenido se reemplaza por un `EmptyState` | "Esta presentación ya terminó" + "Crea tu propia presentación" |
| Token vencido o de otra sesión (401) | Vuelve a P1.2 con un aviso arriba del formulario | "Tu sesión en esta presentación venció. Vuelve a ingresar tu nombre" |
| Sin permiso / límite del plan | No aplica | — |

#### P1.4 — Lobby del presentador (`/app/p/{presentationKey}/present`, estado `LOBBY`)

**Mapa de zonas** (escritorio; la vista está pensada para proyectar en 16:9)

| Zona | Posición y tamaño | Contenido |
|---|---|---|
| Fondo | Toda la ventana, color de fondo del tema | La slide 16:9 centrada (letterbox) |
| Arriba a la izquierda | Margen de 16 px | "Salir" (×) |
| Arriba a la derecha | Margen de 16 px | "Terminar" |
| Centro-izquierda | ≈ 75 % del ancho útil | Título de la slide con `AutoFitText` (`font-display`); debajo, la grilla de avatares de los unidos (56 px con el nombre debajo en 14 px; los anónimos dicen "Anónimo", P-102), hasta 3 filas; lo que no entra se resume en "+N" |
| Derecha | Panel de 280 px (≈ 18 % del ancho), `surface`, `radius-lg` | "Entra en tribu.app/join"; código "#### ####" en `font-mono` 48 px; QR de 220 px sobre blanco con `radius-sm`; debajo, la tarjeta de estado con el contador de unidos |
| Ancho < 1024 px | — | El QR baja a 160 px y el código a 32 px; el panel nunca tapa el título |

**Controles**

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Salir | Arriba a la izquierda | `IconButton` ghost con tooltip "Salir (Esc)" | normal, hover, focus | Clic | Vuelve al editor; la sesión sigue en `LOBBY` (R1.12) | Esc |
| Terminar | Arriba a la derecha | `Button` ghost sm | normal, hover, focus, cargando | Clic | Abre la confirmación "¿Terminar la presentación?" (P-107) | — |
| Confirmar terminar | `Dialog` | `Button` destructive "Terminar" y ghost "Cancelar" | normal, cargando | Clic | `POST …/end` → `ENDED` (F1-20); el presentador vuelve al editor | Enter confirma, Esc cancela |
| Renovar código | Panel derecho, solo con el código vencido | `Button` secondary sm | normal, hover, focus, cargando | Clic | `POST …/join-code/renew` → código nuevo en el panel (F1-21) | — |
| Contador de unidos | Tarjeta de estado | `OdometerNumber` | — | — | Sube en vivo (F1-40) | — |
| Avatares | Centro | `Avatar` + `PopIn`; "+N" con `Chip` | — | — | Entran con `PopIn` (F1-64) | — |

**Estados de la pantalla**

| Estado | Qué se ve | Texto |
|---|---|---|
| Vacía (0 unidos) | Panel con QR y código; grilla vacía | Tarjeta de estado: "Esperando participantes" |
| Con unidos | Grilla de avatares | "1 conectado" / "N conectados" (plural con ICU) |
| Cargando | `Skeleton` del panel mientras se crea o retoma la sesión | — |
| Error al iniciar (503 `JOIN_CODE_EXHAUSTED`) | `EmptyState` con "Reintentar" | "No pudimos generar un código. Vuelve a intentarlo" |
| Código vencido | Aviso en el panel en lugar del código, con "Renovar" (F1-22) | "El código venció" |
| Sin red | `ConnectionBanner` (F1-49) | "Reconectando…" |
| Sin permiso | 404 (F1-15, F1-70) | "No encontramos esta presentación" |
| Límite del plan | No aplica (P-4) | — |

#### P1.5 — "Mi cuenta" mínima (`/app/settings/account`, P-170)

**Mapa de zonas** (escritorio y móvil):
- **Arriba**: la misma barra superior de `/app` en esta fase: logo a la izquierda y, a la derecha, el `Avatar` de 40 px con un `Menu` de dos ítems, "Mi cuenta" y "Salir" (Salir en texto `danger`, tras un separador). La Fase 10 reemplaza esta barra por el `AppShell`.
- **Centro**: columna de hasta 560 px centrada, margen superior de 48 px. "← Volver" (link a `/app`), título "Mi cuenta" en `font-display` 28 px y, debajo, una tarjeta (`surface`, `radius-md`, borde `border`) por sección, separadas 24 px: Nombre, Email, Contraseña, Idioma y huso horario y, desde R2b, Tus datos.
- **Responsive**: < 640 px la columna ocupa todo el ancho con márgenes de 16 px y los botones de cada tarjeta pasan a ancho completo.

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| "Mi cuenta" | Menú del avatar | `Menu` item | normal, hover, focus | Clic | Va a `/app/settings/account` | ↑/↓ y Enter |
| "Salir" | Menú del avatar | `Menu` item destructivo | normal, hover, focus | Clic | Cierra la sesión actual y va al login | ↑/↓ y Enter |
| Nombre | Tarjeta Nombre | `Input` + `CharCounterRing` (80) | normal, focus, error, límite | Escribir | Validación al guardar: vacío → "Escribe tu nombre" | — |
| "Guardar" (nombre) | Tarjeta Nombre, abajo a la derecha | `Button` primary sm | disabled (sin cambios o vacío), normal, hover, focus, cargando | Clic | `PATCH /api/me`; `Toast` "Cambios guardados" | Enter en el campo |
| Email | Tarjeta Email | `Input` type email + `Badge` "Sin verificar" si corresponde | normal, focus, error | Escribir | Formato inválido → "Ingresa un email válido" | — |
| "Cambiar email" | Tarjeta Email | `Button` secondary sm | disabled (igual al actual), normal, cargando | Clic | Manda el link a la dirección nueva; la tarjeta muestra el `InlineNotice` "Te mandamos un link a {nuevo}. Hasta que lo confirmes, sigues entrando con {actual}" + "Reenviar" (F1-81) | — |
| Contraseña actual y nueva | Tarjeta Contraseña | `Input` type password con el ojo (F1-82) | normal, focus, error | Escribir | La nueva se valida con R1.9 al salir del campo | — |
| "Cambiar contraseña" | Tarjeta Contraseña | `Button` secondary sm | disabled (algún campo vacío), normal, cargando | Clic | Error inline "La contraseña actual no es correcta" (`WRONG_CURRENT_PASSWORD`); si sale bien, `Toast` "Contraseña actualizada" y los campos se vacían | — |
| "Crear una contraseña" | Tarjeta Contraseña, solo en cuentas que entran con Google o Microsoft | `Button` secondary sm | normal, cargando | Clic | Manda el link de R1.11 a su email; `Toast` "Te mandamos un link para crear tu contraseña" | — |
| Idioma | Tarjeta Idioma y huso horario | `Select` con "Automático (idioma del navegador)" primero (P-33) | normal, focus, cargando | Elegir | Se guarda al elegir y la interfaz cambia sin recargar | ↑/↓ y Enter |
| Huso horario | Tarjeta Idioma y huso horario | `Combobox` con búsqueda (P-47) | normal, focus, cargando | Elegir | Se guarda al elegir | ↑/↓ y Enter |
| "Descargar mis datos" (R2b) | Tarjeta Tus datos | `Button` secondary sm | normal, cargando | Clic | Inicia la exportación de C15; el archivo llega por email (flujo de datos personales de R2b) | — |
| "Eliminar cuenta" (R2b) | Tarjeta Tus datos, abajo | `Button` destructive sm | normal, hover, focus | Clic | Abre el diálogo "Eliminar cuenta" | — |

**Diálogo "Eliminar cuenta"** (`ConfirmDialog` de 560 px; lo reusa la pantalla completa de la Fase 10):
- **Paso 1**: título "¿Eliminar tu cuenta?"; texto "Vamos a borrar tus presentaciones, sus resultados y tus datos personales. Tienes 30 días para arrepentirte: si vuelves a ingresar en ese plazo, puedes recuperar todo."; link "Descargar mis datos antes" (C15); "Cancelar" (ghost) y "Continuar" (destructive).
- **Paso 2**: con contraseña, el campo "Escribe tu contraseña para confirmar" (`Input` password); en cuentas de Google o Microsoft, el botón "Confirmar con Google" (o Microsoft), que vuelve a autenticar. "Eliminar cuenta" (destructive) queda deshabilitado hasta completar la confirmación.
- **Errores en el diálogo**: contraseña incorrecta → "La contraseña actual no es correcta" bajo el campo (`WRONG_CURRENT_PASSWORD`); 409 `SOLE_WORKSPACE_ADMIN` → "Eres la única persona que administra «{workspace}». Pasa la administración a otra persona o quita a los demás miembros antes de eliminar tu cuenta" + link "Ir a Miembros"; 409 `ACTIVE_SUBSCRIPTION` → "Tienes un plan pago activo. Cancélalo antes de eliminar tu cuenta" + link "Ir a Facturación"; 403 `REAUTH_REQUIRED` → "Por seguridad, vuelve a confirmar con {proveedor}".
- **Al confirmar**: se cierra la sesión y se ve P1.6.

**Estados de la pantalla**: cargando → `Skeleton` de 4 tarjetas; error al cargar → "No pudimos cargar tu cuenta" + "Reintentar"; error al guardar → mensaje bajo el campo y la tarjeta conserva lo escrito; sin sesión → login con `continue=/app/settings/account`; sin permiso y límite del plan → no aplican.

#### P1.6 — Cuenta en eliminación ("Tu cuenta se va a eliminar")

**Mapa de zonas**: pantalla completa sin barra lateral; columna de 480 px centrada con ilustración propia, título "Tu cuenta se va a eliminar el {fecha}", texto "Si cambiaste de idea, puedes recuperarla con todo su contenido." y dos botones apilados: "Recuperar mi cuenta" (primary) y "Salir" (ghost). Se ve justo después de confirmar la baja y cada vez que la persona ingresa durante los 30 días de gracia; ninguna otra ruta de `/app` responde mientras tanto (redirigen acá).

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| "Recuperar mi cuenta" | Centro | `Button` primary lg | normal, hover, focus, cargando | Clic | `DELETE /api/me/deletion`; va a `/app` con `Toast` "Recuperaste tu cuenta" (R1.17) | Enter |
| "Salir" | Centro, debajo | `Button` ghost | normal, hover, focus | Clic | Cierra la sesión y va al login | — |

**Estados**: justo después de confirmar (sin sesión) → la misma pantalla sin "Recuperar mi cuenta" y con el texto "Para recuperarla, vuelve a ingresar antes del {fecha}"; error al recuperar → `Toast` de error "No pudimos recuperar tu cuenta. Intenta de nuevo".

#### Sincronía presentador ↔ participante en esta fase

| Acción | Lado | Qué ve el otro lado | Latencia esperada (p95) |
|---|---|---|---|
| Unirse | Participante | Avatar en el lobby y contador +1 | < 1 s (F1-40, F1-63) |
| Cambiar nombre o avatar | Participante | Avatar y nombre actualizados en el lobby | < 1 s (F1-38) |
| Terminar | Presentador | "Esta presentación ya terminó" | < 1 s (F1-99) |
| Renovar o extender el código | Presentador | Nada: los unidos siguen adentro (R1.10) | — |
| Salir de la vista (Esc, Salir o cerrar la pestaña) | Presentador | La sesión sigue (R1.12); a los 10 s, el aviso "El presentador no está en este momento" (R1.13) | 10 s ± 1 s después de salir |
| Perder la conexión | Presentador | El mismo aviso, cuando vence el latido | ≤ 30 s |
| Volver a la vista | Presentador | El aviso se va | < 1 s |

La referencia midió ≈ 1 s entre unirse y aparecer en la pantalla del presentador, con el overhead de la herramienta de medición incluido.

### Reglas que fijan estos criterios

Las reglas R1.7 a R1.10 las propuse yo para poder escribir criterios verificables; Gabriel las confirmó el 27-nov-2026.

- **R1.1**: El `joinCode` tiene 8 dígitos y no empieza con 0. Es único entre las sesiones no terminadas. **Vencimiento configurable (P-19)**: 1, 2 (por defecto), 7 o 30 días desde que se crea o renueva; "Extender" suma el mismo plazo elegido sin cambiar el código.
- **R1.2**: El `voteKey` tiene 12 caracteres base32 en minúsculas, es único para siempre y no vence: el link o el QR siguen uniendo aunque el código numérico haya vencido (P-19).
- **R1.3**: El nickname se recorta, tiene de 1 a 30 caracteres y no admite caracteres de control. Los emojis valen 1 carácter cada uno (se cuentan grafemas).
- **R1.4**: El rate limit de búsqueda de código es de 10 intentos fallidos por IP por minuto.
- **R1.5**: El token de participante dura 24 h y vale para una sola sesión.
- **R1.6**: Se puede unir en `LOBBY` y en `LIVE`, nunca en `ENDED`.
- **R1.7**: Hay **una sola sesión no terminada por presentación**. Volver a presentar retoma la sesión activa en vez de crear otra.
- **R1.8**: El contador "N conectados" muestra **participantes unidos** a la sesión, no conexiones abiertas en ese momento. La presencia real se usa recién en el quiz (Fase 4).
- **R1.9**: La contraseña tiene un mínimo de 8 caracteres y no puede estar en la lista de las 10.000 más comunes.
- **R1.10**: Renovar el código invalida el anterior en el acto. Los participantes ya unidos siguen adentro.
- **R1.11**: Recuperar contraseña: link de un solo uso que vence a la hora; la respuesta es la misma exista o no el email; al cambiarla se cierran las demás sesiones del usuario.
- **R1.12**: Salir de la vista de presentación (botón o Esc) **no** termina la sesión; solo "Terminar" la termina.
- **R1.13** (P-106): **Presencia del presentador.** La vista de presentación (y la "Vista del presentador" de la Fase 3) manda un latido cada 5 s; la presencia vive en `KeyValueStore` (`presenter:{sessionId}`, TTL 15 s). Salir, Esc o cerrar la pestaña (`navigator.sendBeacon`) la borran en el acto. Cada cambio publica `presenter.presence` en `session.{id}`; el celular muestra el aviso cuando la ausencia dura 10 s y lo quita al recibir `present: true`. Recargar la vista en menos de 10 s no muestra nada. El aviso nunca bloquea respuestas.
- **R1.14** (P-105): **Canal de unión.** `source` ∈ `code`, `qr`, `link`, `embed`. `/join` agrega `code`; el QR lleva `qr`; "Copiar link" lleva `link`; el código para embeber lleva `embed`. Sin `source` o con un valor desconocido se registra `link` (nunca se rechaza la unión por esto). El valor va al evento de producto `participant_joined` (C12), no al log de aplicación; después de unirse, el parámetro se quita de la URL con `history.replaceState`.
- **R1.15** (P-102): **Anónimos.** "Saltar" crea un participante con `nickname = null`. Cuenta como unido (R1.8) y se muestra como "Anónimo". Puede ponerse un nombre después con "Cambiar nombre o avatar". Con "Pedir nombre" (F3-42) o `accountRequired` (confirmado, P-175), el nombre es obligatorio y `nickname = null` da 400 `NICKNAME_REQUIRED`. El quiz pide nombre a los anónimos al empezar (Fase 4).
- **R1.16** (P-163): **Cerrar sesión en los demás dispositivos.** Revoca todas las sesiones de Better Auth del usuario salvo la actual. Los otros dispositivos reciben 401 en su próximo pedido y vuelven al login con el aviso "Tu sesión se cerró. Vuelve a ingresar"; sus conexiones de tiempo real se cierran al vencer el JWT de conexión y no se renuevan. Una sesión en vivo abierta desde otro dispositivo **no** termina (R1.12). Se registra en el log `account.sessions_revoked` (cantidad, sin datos personales).
- **R1.17** (P-163): **Eliminar cuenta.** Se pide desde "Mi cuenta" con confirmación de dos pasos y reautenticación (contraseña, o volver a ingresar con Google o Microsoft en los últimos 5 minutos).
  1. **Bloqueos**: si es la única Admin de un workspace con otros miembros → 409 `SOLE_WORKSPACE_ADMIN`; si su workspace tiene un plan pago que renueva → 409 `ACTIVE_SUBSCRIPTION` (primero lo cancela, Fase 8).
  2. **Pedido** (`POST /api/me/deletion`, 202): `user.deletionScheduledAt = ahora + 30 días`; se revocan todas sus sesiones; se terminan sus sesiones en vivo no terminadas (los participantes ven "Esta presentación ya terminó"); sus presentaciones quedan ocultas como si estuvieran en la papelera (los colaboradores y los links de participantes reciben 404). Sale un email a la cuenta con la fecha y cómo recuperarla.
  3. **Gracia de 30 días**: ingresar lleva a P1.6; "Recuperar mi cuenta" (`DELETE /api/me/deletion`) borra la fecha y todo vuelve como estaba. El email sigue tomado: registrarse con él da 409 `EMAIL_TAKEN`.
  4. **Borrado** (job diario `purge-deleted-accounts`): el use case `EraseAccount` recorre el registro de `PersonalDataContributor` (C15) y llama a `erase(userId)` en cada módulo: las presentaciones propias se borran con sus slides, resultados y respuestas (P-13); los comentarios en presentaciones de otros quedan con el autor "Cuenta eliminada"; sus workspaces sin otros miembros se borran; los registros que la ley obliga a conservar (comprobantes fiscales, notas de evaluaciones dentro de la retención, R12.17) los retiene su contribuidor, seudonimizados. Al final se borran `user`, `account` y `session`, y el email queda libre.
  5. **Datos**: antes de confirmar, el diálogo ofrece "Descargar mis datos" (exportación de C15). Se apoya en la Ley 25.326 (derecho de supresión); el texto legal final lo valida un abogado (H-03).
- **R1.18** (P-162): **Apariencia de la app.** `appearance` ∈ `SYSTEM` (por defecto), `LIGHT`, `DARK`; vive en el perfil (`userProfile`, Fase 10), así que se conserva entre dispositivos. `SYSTEM` sigue `prefers-color-scheme` y cambia en vivo si cambia el sistema. Solo afecta la app del presentador; la apariencia del participante sigue fuera del MVP.

### Criterios de aceptación

**Niveles de test**:

| Sigla | Nivel | Herramienta |
|---|---|---|
| U | Unitario | Vitest, sin framework |
| C | Contrato de puerto | Suite reutilizable que corre contra cada adapter |
| I | Integración | NestJS + Testcontainers |
| E | E2E | Playwright, dos contextos |
| NF | No funcional | Carga, performance, SEO |

**Nombres de test**: `archivo › caso`.

#### F1.1 — Registro, ingreso y salida del presentador

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F1-01 | Un visitante sin cuenta | Se registra con email válido y una contraseña que cumple R1.9 | Se crea la cuenta y su workspace personal, queda logueado con cookie HttpOnly + Secure + SameSite=Lax y llega a `/app` | I, E | `auth.e2e › registro con email` |
| F1-02 | Un email ya registrado | Alguien intenta registrarse con ese email | 409 `EMAIL_TAKEN`, mensaje "Ya existe una cuenta con ese email" y link a ingresar. No se revela nada más | I | `auth.int › email duplicado` |
| F1-03 | Una contraseña de 7 caracteres o de la lista de comunes | Se intenta registrar | 400 `WEAK_PASSWORD`, con el motivo en el formulario y sin crear la cuenta | U, I | `password-policy.spec`, `auth.int › contraseña débil` |
| F1-04 | Una cuenta existente | Ingresa con la contraseña correcta | Queda logueado y llega a `/app` | E | `auth.e2e › login` |
| F1-05 | Una cuenta existente | Ingresa con contraseña incorrecta o con un email inexistente | Mismo mensaje en los dos casos ("Email o contraseña incorrectos"), 401 `INVALID_CREDENTIALS` y diferencia de medianas de latencia < 50 ms en 20 intentos de cada caso | I | `auth.int › credenciales inválidas indistinguibles` |
| F1-06 | Un visitante | Ingresa con Google por primera vez | Se crea la cuenta (vinculada a `google_sub`) y el workspace personal | I (IdentityProvider fake), E manual | `auth.int › alta con google` |
| F1-07 | Una cuenta creada con email | Ingresa con Google con el mismo email verificado | Se vinculan las dos credenciales a la misma cuenta, sin duplicarla | I | `auth.int › vincula google a cuenta existente` |
| F1-08 | Un usuario logueado | Cierra sesión | La cookie se invalida en el servidor y `/app` redirige a `/login` | E | `auth.e2e › logout` |
| F1-09 | Un visitante sin sesión | Entra a `/app` o `/app/p/x/present` | Redirige a `/login?continue=…` y al ingresar vuelve a la ruta original | E | `auth.e2e › ruta protegida redirige y vuelve` |
| F1-10 | Un parámetro `continue=https://otro.sitio` | Ingresa | Se ignora y va a `/app` (protección de open redirect) | U | `safe-redirect.spec` |
| F1-11 | Más de 5 intentos de login fallidos para el mismo email en 15 minutos | Se intenta de nuevo | 429 `TOO_MANY_ATTEMPTS` con header `Retry-After` y `retryAfterSeconds` en el cuerpo | I | `auth.int › rate limit login` |

#### F1.2 — Crear, renombrar y presentar

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F1-12 | Un presentador logueado | Toca "Nueva presentación" | Se crea "Presentación sin título" **sin slides** y se abre el editor en el estado vacío "¿Qué quieres crear?" con "Empezar de cero"; "Presentar" está deshabilitado (P-20) | I, E | `presentation.int › crear` |
| F1-13 | Una presentación propia | Renombra en línea con 1 a 150 caracteres | Se guarda y se ve en la lista | I | `presentation.int › renombrar` |
| F1-14 | Un nombre vacío o de más de 150 caracteres | Intenta guardarlo | 400 `VALIDATION_ERROR` con `issues[].path=['name']` y el texto inline "El nombre debe tener entre 1 y 150 caracteres". Se conserva el nombre anterior | U, I | `contracts › RenamePresentation` |
| F1-15 | La presentación de otro usuario | Intenta renombrarla, presentarla o verla | 404 (no 403, para no revelar que existe) | I | `presentation.int › acceso ajeno` |
| F1-16 | Una presentación sin sesión activa | El dueño toca "Presentar" | Se crea una sesión `LOBBY` con un `voteKey` (R1.2) y un `joinCode` (R1.1) que vence a los 2 días exactos según el `Clock` (plazo por defecto, P-19) | U, I | `start-live-session.spec`, `live.int › iniciar` |
| F1-17 | Una presentación con sesión `LOBBY` o `LIVE` | El dueño vuelve a tocar "Presentar" | Se retoma la misma sesión, con el mismo código (R1.7) | I | `live.int › retomar sesión activa` |
| F1-18 | Un código generado que ya está en uso en otra sesión activa | Se inicia una sesión | Se reintenta hasta 5 veces. Si las 5 colisionan, 503 `JOIN_CODE_EXHAUSTED` y log WARN `join_code.exhausted` | U, I | `start-live-session.spec › colisiones` |
| F1-19 | Una sesión en lobby | Se mira la pantalla | Se ven el título de la slide, "tribu.app/join", el código como "#### ####", un QR que decodifica a `/v/{voteKey}?source=qr` (P-105) y, con 0 unidos, "Esperando participantes" en la tarjeta de estado (con N ≥ 1, "N conectados") | E | `lobby.e2e › contenido` |
| F1-20 | Una sesión activa | El dueño la termina | Pasa a `ENDED` con `endedAt`, se publica `session.state` y los participantes ven "Esta presentación ya terminó" | I, E | `live.int › terminar` |
| F1-21 | Una sesión activa con plazo elegido de N días | El dueño renueva el código | Hay un código nuevo con vencimiento a N días; el anterior da 404 al instante y los participantes unidos siguen adentro (R1.10) | I | `live.int › renovar código` |
| F1-22 | Una sesión con código vencido | El dueño mira el lobby | Ve el aviso "El código venció" y el botón "Renovar" | E | `lobby.e2e › código vencido` |

#### F1.3 — Unirse como participante

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F1-23 | Una sesión `LOBBY` | Un visitante escribe su código en `/join` (con o sin espacio) | Llega a `/v/{voteKey}` | E | `join.e2e › código válido` |
| F1-24 | `/join` | Escribe menos de 8 dígitos | El botón queda deshabilitado y no se hace la petición; las letras y los símbolos no llegan a escribirse (se filtran) | E | `join.e2e › validación local` |
| F1-25 | Un código inexistente | Se envía "1234 5678" | 404 y, bajo el campo, "No encontramos el código 1234 5678. Revisa los números": el mensaje repite el código enviado con formato "#### ####" (P-103) | I, E | `join.int › código inexistente` |
| F1-26 | Un código vencido | Lo envía | 410 `JOIN_CODE_EXPIRED` y el mismo mensaje de F1-25, con el código enviado (P-103) | I | `join.int › código vencido` |
| F1-27 | Una sesión `ENDED` | Se busca su código o se abre su `/v/{voteKey}` | 410 `SESSION_ENDED` y "Esta presentación ya terminó" | I, E | `join.int › sesión terminada` |
| F1-28 | Una IP con 10 códigos fallidos en el último minuto | Intenta el 11.º, válido o no | 429 `TOO_MANY_ATTEMPTS`, "Espera un momento antes de volver a intentarlo", `Retry-After` y `retryAfterSeconds`. Un código válido desde **la misma IP** también da 429; desde otra IP no se ve afectado | I | `join.int › rate limit por ip` |
| F1-29 | `/v/{voteKey}` sin token guardado | Se abre | Se proponen un avatar y un nombre aleatorios (por ejemplo "Carpincho Veloz"), editables | E | `join.e2e › propuesta aleatoria` |
| F1-30 | La pantalla de nombre | Confirma un nombre válido (R1.3) | Se crea el participante, se guarda el token en `localStorage` y aparece "Ya estás adentro, {nombre}" | I, E | `join.e2e › entrar` |
| F1-31 | Un nombre vacío, de solo espacios, de 31 caracteres o con caracteres de control | Intenta entrar | 400 `INVALID_NICKNAME` con el motivo, sin crear el participante | U, I | `nickname.spec`, `join.int › nombre inválido` |
| F1-32 | Un nombre de 30 emojis | Lo confirma | Se acepta (se cuentan grafemas, R1.3) | U | `nickname.spec › emojis` |
| F1-33 | Un participante unido | Recarga la página | Sigue adentro con el mismo nombre y avatar, y el contador del lobby no cambia | E | `join.e2e › recarga conserva identidad` |
| F1-34 | Un participante unido | Abre el mismo link en otra pestaña del mismo navegador | Es el mismo participante (no se cuenta dos veces) | E | `join.e2e › otra pestaña` |
| F1-35 | Un navegador que bloquea `localStorage` | Se une | Funciona con el token en memoria; al recargar se le pide el nombre de nuevo | E | `join.e2e › sin storage` |
| F1-36 | Un token de participante de la sesión A | Se usa contra la sesión B | 401 y se le pide que entre de nuevo | I | `participant-token.int › otra sesión` |
| F1-37 | Un token vencido (más de 24 h) | El participante vuelve | Se le pide el nombre de nuevo y se crea un participante nuevo | I | `participant-token.int › vencido` |
| F1-38 | Un participante unido | Cambia su nombre o su avatar | Se guarda, se publica `participant.updated` y el lobby actualiza el avatar en menos de 1 s | I, E | `join.int › renombrar` |
| F1-39 | Una sesión `LIVE` | Se une un participante tarde | Puede unirse (R1.6) | I | `join.int › unirse en live` |

#### F1.4 — Tiempo real, resincronización y plug and play

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F1-40 | Un lobby abierto | Se une un participante | El avatar aparece y el contador sube en menos de 1 s, sin recargar | E | `lobby.e2e › aparece en vivo` |
| F1-41 | Un use case que hace rollback después de emitir `ParticipantJoined` | Termina la transacción | No se publica ningún evento | I | `realtime-relay.int › rollback no publica` |
| F1-42 | Un commit exitoso | Termina la transacción | Se publica exactamente un evento con `seq = seq anterior + 1` | I | `realtime-relay.int › publica tras commit` |
| F1-43 | Un participante | Pide `GET /api/realtime/connection` | Recibe solo `session.{id}` (y, desde la Fase 4, `session.{id}.p.{participantId}`) | I | `realtime-connection.int › canales participante` |
| F1-44 | El presentador | Pide la conexión | Recibe `session.{id}`, `session.{id}.host` y, desde la Fase 7, `user.{userId}` | I | `realtime-connection.int › canales host` |
| F1-45 | Un token de conexión | Se suscribe a un canal que no está en el token | Se rechaza la suscripción | C | `realtime-gateway.contract › rechaza canal ajeno` |
| F1-46 | Dos suscriptores en canales distintos | Se publica en uno | Solo lo recibe el suscriptor de ese canal | C | `realtime-gateway.contract › aislamiento` |
| F1-47 | 100 eventos publicados en un canal | Los recibe un suscriptor | Llegan en orden de `seq` | C | `realtime-gateway.contract › orden` |
| F1-48 | Un cliente que recibe `seq` 5 y después 8 | Detecta el hueco | Pide el snapshot, reemplaza su estado y no aplica el evento 8 dos veces | U (hook), E | `use-seq-guard.spec`, `lobby.e2e › hueco de seq` |
| F1-49 | El presentador sin red durante 10 s mientras se unen 3 participantes | Recupera la red | Ve el banner "Reconectando…" y después el lobby con los 3, sin recargar | E | `lobby.e2e › reconexión` |
| F1-50 | Un evento que no cumple el esquema zod del contrato | Llega al cliente | Se descarta, se loguea WARN en el cliente y la UI no se rompe | U | `use-live-channel.spec › payload inválido` |
| F1-51 | El snapshot pedido por el host | Responde | Incluye estado, `seq`, contador y lista de participantes | I | `snapshot.int › host` |
| F1-52 | El snapshot pedido por un participante | Responde | Incluye estado, `seq` y su propio participante, **sin la lista de los demás** | I | `snapshot.int › participante` |
| F1-53 | `TRIBU_REALTIME_PROVIDER=memory` y `TRIBU_KV_PROVIDER=memory` | Corre toda la suite de use cases | Pasa igual que con Socket.IO + Redis | I | `ci › matriz de providers` |
| F1-54 | Los adapters Socket.IO+Redis e in-memory | Corren las suites de contrato de `RealtimeGateway`, `KeyValueStore` y `RateLimiter` | Pasan todas | C | `*.contract` |
| F1-55 | Dos instancias de api con el adapter de Redis | Un participante se conecta a la instancia A y el host a la B | El host recibe `participant.joined` | I (2 apps en el test) | `realtime-scale.int › dos instancias` |

#### F1.5 — Idioma, SEO, salud y observabilidad

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F1-56 | Un navegador con `Accept-Language: en` y sin cookie de idioma | Abre `/join` o `/v/x`, y abre `/` | `/join` y `/v/x` salen en inglés (con cualquier otro idioma no soportado, en español `es-419`; con cookie `NEXT_LOCALE`, gana la cookie, detalle en I18N-12). `/` no redirige: sale en español con un banner "View in English" que lleva a `/en` (P-44) | E | `i18n.e2e` |
| F1-57 | El código fuente de `apps/web`, `packages/ui` y las plantillas de email de `apps/api` | Se corre el lint | No hay strings visibles hardcodeados (regla de ESLint para i18n, I18N-07) | U (lint) | `lint › i18n` |
| F1-58 | `/` y `/join` | Se piden sin JavaScript | El HTML ya trae `<title>`, descripción y Open Graph (SSR) | E | `seo.e2e › ssr` |
| F1-59 | `/app/*` y `/v/*` | Se piden | Incluyen `noindex` en el meta tag y en el header | E | `seo.e2e › noindex` |
| F1-60 | La home `/` | Corre Lighthouse | SEO ≥ 90 y accesibilidad ≥ 90 | NF | `lighthouse-ci` |
| F1-61 | Postgres o Redis caídos | Se consulta `/health` | 503 con el componente caído identificado | I | `health.int` |
| F1-62 | Un participante que se une | Se escriben los logs | El log `participant.joined` tiene `sessionId` y `participantId`, **no** el nickname | I | `logging.int › sin datos personales` |
| F1-63 | 200 participantes uniéndose en 10 s | Se mide | El p95 entre el commit y el evento recibido en el lobby es menor a 1 s, y no hay errores 5xx | NF | `load › join-burst-200` |


#### Motion y comportamiento visual

Valores de [[Sistema de diseño y biblioteca de componentes]]: las tolerancias son ±10 % salvo que se indique otra cosa. Con `prefers-reduced-motion`, todo pasa a fade ≤ 150 ms (DS-08).

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F1-64 | Un lobby abierto | Se une un participante | Su avatar entra con `PopIn` (pico 1,15–1,20 a 250–320 ms, asentado antes de 950 ms) y el contador cambia con `OdometerNumber` (400 ms) | E | `lobby.motion.e2e › avatar pop` |
| F1-65 | El celular en `/join` | Pasa de código a nombre y de nombre a "Ya estás adentro" | Cada paso entra con fade `base` (250 ms) en `ParticipantShell`; el avatar propuesto usa `PopIn` | E | `join.motion.e2e` |
| F1-66 | Una reconexión | Aparece y desaparece el banner "Reconectando…" | Entra desde arriba con translateY 16 px `base`/`decelerate` y sale con fade `fast`; no desplaza el contenido (overlay) | E | `reconnect.motion.e2e` |
| F1-67 | La lista de presentaciones mientras carga | Se abre `/app` | Se ven `Skeleton` de tarjetas con el preset `fadeIn` (`motion.duration.base`) hasta que llegan los datos, sin saltos de layout (CLS < 0,1) | E, NF | `app-home.e2e › skeleton` |


#### F1.6 — Correcciones de la revisión del 27-nov

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F1-68 | Una sesión LIVE cuyo `joinCode` venció | Un participante entra por `/v/{voteKey}` (link o QR) | 201 y queda unido: el `voteKey` no vence (P-19) | I | `join.int › votekey con código vencido` |
| F1-69 | Un participante unido | Renombra con un nombre vacío, de 31 grafemas o con caracteres de control | 400 `VALIDATION_ERROR` con `issues[].path=['nickname']`; el nombre anterior se conserva | U, I | `join.int › renombrar inválido` |
| F1-70 | Una sesión de otro presentador | Se llama a end, renew, snapshot o `realtime/connection` sobre ella | 404 `NOT_FOUND` (no se revela que existe) | I | `live.int › sesión ajena` |
| F1-71 | Un anónimo o un token de participante | Llama a un endpoint de presentador | 401 `UNAUTHENTICATED` | I | `auth.int › endpoints de presentador` |
| F1-72 | Una sesión `ENDED` | El dueño la termina de nuevo | 200 idempotente; no se publica otro evento | I | `live.int › terminar idempotente` |
| F1-73 | Una sesión `ENDED` | El dueño intenta renovar el código | 410 `SESSION_ENDED` | I | `live.int › renovar en ended` |
| F1-74 | Una sesión LIVE | El presentador sale con el botón Salir o con Esc | La sesión sigue en LIVE y los participantes pueden seguir respondiendo (R1.12); a los 10 s ven el aviso de presentador ausente (R1.13, F1-109) | E | `present.e2e › salir no termina` |
| F1-75 | Una sesión con código | El dueño elige un vencimiento de 1, 2, 7 o 30 días | `joinCodeExpiresAt` = ahora + N días según el `Clock`; otro valor → 400 `VALIDATION_ERROR` | U, I | `live.int › vencimiento configurable` |
| F1-76 | Un código con 3 h restantes y plazo de 2 días | El dueño toca "Extender" | El mismo código vence 2 días después del vencimiento anterior; se publica `session.state` | I | `live.int › extender código` |
| F1-77 | Un visitante | Se registra o ingresa con Microsoft (P-26) | Se crea la cuenta (o se vincula si el email verificado ya existe) y llega a `/app`; el proveedor pasa por el puerto `IdentityProvider` | I, E | `auth.e2e › microsoft` |
| F1-78 | Un email registrado o no | Pide "¿Olvidaste tu contraseña?" | 202 con el mismo cuerpo y el texto "Si el email existe, te mandamos un link"; solo al registrado le llega el email con un link de un solo uso que vence en 1 h (R1.11) | I | `password-reset.int › pedido` |
| F1-79 | Un link de recuperación vigente | Fija una contraseña nueva que cumple R1.9 | Se guarda, el link queda usado y se cierran las demás sesiones del usuario | I, E | `password-reset.int › cambio` |
| F1-80 | Un link de recuperación vencido o ya usado | Se abre | 410 `RESET_LINK_EXPIRED` y "El link venció. Pide uno nuevo" | I | `password-reset.int › vencido` |
| F1-81 | Un presentador logueado | Abre "Mi cuenta" | Puede cambiar nombre, idioma (con "Automático (idioma del navegador)", por defecto) y huso horario; cambiar la contraseña pide la actual (si no coincide → 400 `WRONG_CURRENT_PASSWORD` "La contraseña actual no es correcta"); cambiar el email manda un link de verificación y el email viejo sigue vigente hasta confirmar | I, E | `account.e2e › perfil` |
| F1-82 | El formulario de login o registro | Toca el ícono del ojo | La contraseña se muestra y se oculta; el botón tiene `aria-label` "Mostrar contraseña" / "Ocultar contraseña" | E | `auth.e2e › ojo contraseña` |
| F1-83 | Un visitante nuevo | Abre cualquier página pública | Ve el aviso de cookies con "Aceptar" y "Rechazar" del mismo tamaño y peso, y links a Términos y Privacidad; rechazar no carga cookies no esenciales | E | `cookies.e2e › aviso` |
| F1-84 | Un visitante en `/join` | Mira la pantalla | Ve "Crear cuenta" solo en el pie, que lleva al registro; la barra superior no tiene "Crear cuenta" (P-104) | E | `join.e2e › crear cuenta` |


#### F1.7 — Pantallas en detalle (relevamiento 27-nov)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F1-85 | El campo de código de `/join` | Se escribe "12345678", se pega " 1234-5678 " o se escribe un noveno dígito | Se muestra "1234 5678" en los dos primeros casos (se quitan espacios, guiones y todo lo que no es dígito) y el noveno dígito se ignora | U | `join-code-input.spec › formato` |
| F1-86 | Un visitante | Abre `/join` | El foco está en el campo de código, que tiene `inputmode=numeric`, y "Continuar" está deshabilitado | E | `join.e2e › autofoco` |
| F1-87 | 8 dígitos escritos | Presiona Enter dos veces seguidas | Se hace una sola petición; el botón muestra el spinner y el campo queda en solo lectura hasta la respuesta | U, E | `join.e2e › enter` |
| F1-88 | Un código rechazado | Se muestra el error y después se edita el campo | El mensaje aparece bajo el campo con `role=alert` y `aria-describedby`, el borde pasa a `danger` y el foco vuelve al campo con el texto seleccionado; al editar, el mensaje y el borde de error desaparecen | E | `join.e2e › error inline` |
| F1-89 | Una respuesta 429 con `retryAfterSeconds=30` | Se mira el botón | Queda deshabilitado con "Vuelve a intentarlo en N s" contando hacia atrás; en 0 vuelve a "Continuar" habilitado | E | `join.e2e › espera rate limit` |
| F1-90 | Sin red | Se envía un código | "No hay conexión. Revisa tu internet y vuelve a intentarlo" y el campo conserva lo escrito | E | `join.e2e › sin red` |
| F1-91 | La pantalla de nombre con el nombre propuesto | Se enfoca el campo | Se selecciona todo el texto, así que escribir reemplaza el nombre propuesto | E | `join.e2e › reemplaza propuesta` |
| F1-92 | La pantalla de nombre | Se toca el avatar, se elige otro y después se vuelve a abrir y se cierra con Esc o arrastrando | El avatar elegido reemplaza al propuesto y la hoja se cierra; al cerrar sin elegir no cambia nada. La grilla se recorre con flechas y Enter | E | `avatar-picker.e2e` |
| F1-93 | La pantalla de nombre | Se confirma un nombre vacío, de 31 grafemas o con caracteres de control | El mensaje inline es "Escribe un nombre", "Usa hasta 30 caracteres" o "Ese nombre tiene caracteres no permitidos", respectivamente, sin crear el participante | U, E | `nickname-form.spec` |
| F1-94 | Un participante en la espera | Toca "Cambiar nombre o avatar", cambia el nombre y toca "Guardar"; otra vez, toca "Cancelar" | Con Guardar se hace el `PATCH` y vuelve a la espera con el nombre nuevo; con Cancelar vuelve sin cambios y sin petición | E | `join.e2e › editar desde espera` |
| F1-95 | Un participante en la espera | Pierde la red 5 s y la recupera | Al pasar 1 s aparece "Reconectando…"; al volver se pide el snapshot, el banner se va y la pantalla sigue igual. Si la sesión terminó mientras tanto, ve "Esta presentación ya terminó" | E | `participant.e2e › reconexión` |
| F1-96 | Un participante con token vencido o de otra sesión | Abre `/v/{voteKey}` | Ve la pantalla de nombre con el aviso "Tu sesión en esta presentación venció. Vuelve a ingresar tu nombre" | E | `join.e2e › token vencido` |
| F1-97 | Un `voteKey` inexistente | Se abre `/v/{voteKey}` | "No encontramos esa presentación. Revisa el link" con el botón "Ingresar un código", que lleva a `/join` | E | `join.e2e › votekey inexistente` |
| F1-98 | Un lobby con 60 unidos en una vista de 1280 × 720 | Se mira la grilla | Se ven los avatares que entran en 3 filas, en orden de llegada, y un chip "+N" con el resto; el contador dice "60 conectados" | E | `lobby.e2e › desborde` |
| F1-99 | Una sesión en lobby con 200 participantes | El presentador toca "Terminar" y confirma | Antes de confirmar se ve "¿Terminar la presentación?" (Cancelar no cambia nada); al confirmar, el p95 de participantes que ven "Esta presentación ya terminó" está por debajo de 1 s | E, NF | `lobby.e2e › terminar`, `load › end-fanout-200` |
| F1-100 | Un lobby en una vista de 1280 × 720 | Se mide el panel | El código mide al menos 40 px de alto y el QR al menos 220 px; con un ancho < 1024 px, el QR baja a 160 px y el código a 32 px sin tapar el título | E (visual) | `lobby.visual › legibilidad` |
| F1-101 | Un inicio de sesión que da 503 `JOIN_CODE_EXHAUSTED` | Se abre la vista de presentación | "No pudimos generar un código. Vuelve a intentarlo" con "Reintentar", que repite el pedido | E | `lobby.e2e › error al iniciar` |
| F1-102 | `/join` y la pantalla de nombre a 375 × 812 y a 1440 × 900 | Se renderizan | Sin scroll horizontal; en el celular hay márgenes de 24 px y el botón principal queda visible con el campo enfocado; en escritorio, la columna mide como máximo 400 px (480 px en la de nombre) y está centrada | E (visual) | `join.visual › responsive` |


#### F1.8 — Decisiones del 27-nov (P-102 a P-107)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F1-103 | La pantalla de nombre sin "Pedir nombre" ni `accountRequired` | Se toca "Saltar" | 201 con `nickname=null` y el avatar elegido; el celular muestra "Ya estás adentro" / "Mira la pantalla" sin nombre; en el lobby aparece el avatar con "Anónimo" y el contador sube 1 en < 1 s (P-102, R1.15) | I, E | `join.e2e › saltar nombre` |
| F1-104 | "Pedir nombre" activo (F3-42) o una sesión con `accountRequired` | Se abre la pantalla de nombre; aparte, se llama a la API con `nickname: null` | No se muestra "Saltar"; la API responde 400 `NICKNAME_REQUIRED` sin crear el participante (R1.15) | I, E | `join.int › nombre obligatorio` |
| F1-105 | Un participante anónimo en la espera | Toca "Ponerte un nombre", escribe "Ana" y guarda | `PATCH …/participants/me` con el nombre; el celular pasa a "Ya estás adentro, Ana" y el lobby cambia "Anónimo" por "Ana" en < 1 s | E | `join.e2e › anónimo se pone nombre` |
| F1-106 | Un anónimo unido | Recarga la página | Sigue adentro como anónimo, sin volver a la pantalla de nombre, y el contador no cambia | E | `join.e2e › recarga anónimo` |
| F1-107 | Los cuatro caminos de entrada: `/join` con código, el QR del lobby, el link copiado de "Compartir" y el código para embeber | Se une un participante por cada uno | El evento de producto `participant_joined` registra `source` = `code`, `qr`, `link` y `embed`, respectivamente, con `sessionId` y sin el nickname (R1.14, P-105) | I, E | `join.int › canal de unión` |
| F1-108 | `/v/{voteKey}` sin `source` o con `source=xyz` | Se une | La unión funciona igual y el evento registra `link`; después de unirse, la URL del navegador ya no tiene `?source=` (R1.14) | U, E | `join-source.spec`, `join.e2e › limpia source` |
| F1-109 | Una sesión con 3 participantes en la espera o respondiendo | El presentador sale con Esc y vuelve a los 30 s | A los 10 s ± 1 s cada celular muestra "El presentador no está en este momento" / "Tus respuestas igual se guardan" como `InlineNotice`; una respuesta enviada mientras tanto da 201; al volver el presentador, el aviso se va en < 1 s (P-106, R1.13) | I, E | `presenter-presence.e2e › sale y vuelve` |
| F1-110 | La vista de presentación abierta | El presentador pierde la red (sin beacon) durante 40 s | Al vencer el latido (TTL 15 s) se publica `presenter.presence` con `present: false` y los celulares muestran el aviso a más tardar a los 30 s del corte; al reconectar, se va en < 1 s | I (FakeClock), E | `presenter-presence.int › vence latido` |
| F1-111 | La vista de presentación abierta | El presentador la recarga y vuelve en 4 s | Los celulares no muestran el aviso | E | `presenter-presence.e2e › recarga` |
| F1-112 | Un presentador ausente desde hace 1 minuto | Se une un participante nuevo | El snapshot trae `presenterPresent: false` y el aviso se ve desde el primer momento, sin esperar 10 s | I, E | `snapshot.int › presentador ausente` |
| F1-113 | Dos instancias de api y un latido que vence | Las dos detectan el vencimiento | Se publica un solo `presenter.presence` con `present: false` (lock en `KeyValueStore`) | I | `presenter-presence.int › una vez` |


#### F1.9 — Mi cuenta mínima, sesiones y baja de cuenta (P-162, P-163, P-170)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F1-114 | Un presentador logueado en `/app` | Abre el menú del avatar y elige "Mi cuenta" | Llega a `/app/settings/account` con las tarjetas Nombre, Email, Contraseña e Idioma y huso horario, cada una con su valor actual (P-170) | E | `account-minimal.e2e › secciones` |
| F1-115 | La tarjeta Nombre | Se borra el nombre y se guarda; después se escribe "Ana Pérez" y se pulsa Enter | Vacío: "Escribe tu nombre" sin petición; con nombre: `PATCH /api/me`, `Toast` "Cambios guardados" y el avatar del menú muestra las iniciales nuevas sin recargar. Más de 80 caracteres → 400 `VALIDATION_ERROR` | U, E | `account-minimal.e2e › nombre` |
| F1-116 | Un pedido de cambio de email pendiente | Se mira la tarjeta Email | Muestra "Te mandamos un link a {nuevo}. Hasta que lo confirmes, sigues entrando con {actual}" y "Reenviar"; ingresar con el email actual sigue funcionando | E | `account-minimal.e2e › email pendiente` |
| F1-117 | Una cuenta que solo entra con Google | Abre la tarjeta Contraseña | No hay campos de contraseña: se ve "Entras con Google" y "Crear una contraseña", que manda el link de R1.11 y muestra `Toast` "Te mandamos un link para crear tu contraseña" | E | `account-minimal.e2e › cuenta social` |
| F1-118 | Un usuario con 3 sesiones abiertas (A, B y C) | Desde A llama a `POST /api/me/sessions/revoke-others` | 204; A sigue logueada; el próximo pedido de B y de C da 401 y su navegador va al login con "Tu sesión se cerró. Vuelve a ingresar"; una sesión en vivo abierta desde B no termina (R1.16) | I, E | `account-sessions.int › revocar otras` |
| F1-119 | Un usuario sin bloqueos | Confirma "Eliminar cuenta" con su contraseña | 202 con `deletionScheduledAt` = ahora + 30 días; se revocan todas sus sesiones; sus sesiones en vivo pasan a `ENDED`; sus presentaciones dan 404 a colaboradores y participantes; sale el email con la fecha; se ve P1.6 (R1.17) | I, E | `account-deletion.int › pedido` |
| F1-120 | El mismo pedido | La contraseña no coincide; o la cuenta es de Google y la última autenticación fue hace 10 minutos | 400 `WRONG_CURRENT_PASSWORD` sin cambios; 403 `REAUTH_REQUIRED` sin cambios | I | `account-deletion.int › reautenticación` |
| F1-121 | La única Admin de un workspace con 3 miembros; aparte, un usuario con Completo que renueva | Piden eliminar la cuenta | 409 `SOLE_WORKSPACE_ADMIN` y 409 `ACTIVE_SUBSCRIPTION`, respectivamente; el diálogo muestra el mensaje con el link a Miembros o a Facturación y no se programa nada (R1.17) | I, E | `account-deletion.int › bloqueos` |
| F1-122 | Una cuenta en gracia desde hace 10 días | Ingresa y toca "Recuperar mi cuenta" | Antes de recuperarla, cualquier ruta de `/app` redirige a P1.6; después, `deletionScheduledAt` vuelve a null, sus presentaciones vuelven a verse para colaboradores y participantes, y llega a `/app` con `Toast` "Recuperaste tu cuenta" | I, E | `account-deletion.e2e › recuperar` |
| F1-123 | Una cuenta en gracia, con 2 presentaciones con resultados, un comentario en la presentación de otra persona y un comprobante fiscal | Pasan 30 días y 1 minuto y corre `purge-deleted-accounts` (FakeClock) | Quedan 0 filas personales suyas en las tablas marcadas (test de C15); sus presentaciones se borraron con respuestas; el comentario dice "Cuenta eliminada"; el comprobante se conserva seudonimizado; registrarse con el mismo email funciona; correr el job dos veces no falla | I (FakeClock) | `account-deletion.int › borrado` |
| F1-124 | Una cuenta en gracia | Alguien intenta registrarse con su email | 409 `EMAIL_TAKEN`, igual que con cualquier cuenta existente (R1.17) | I | `account-deletion.int › email tomado` |

## Patrones de diseño usados

- **Monolito modular hexagonal** ([[Arquitectura - Monolito modular hexagonal]]). En esta fase nacen los módulos `identity`, `presentation` y `live`, y la capa `platform` con los puertos transversales.
- **Ports & Adapters + Abstract Factory por configuración**:
  - `RealtimeModule.forRoot()` elige `SocketIoRealtimeGateway` o `InMemoryRealtimeGateway`.
  - `KeyValueModule.forRoot()` elige `RedisKeyValueStore` o `InMemoryKeyValueStore`.
  - `IdentityModule` expone `IdentityProvider`, implementado con Better Auth.
- **Strategy en el navegador**: `createRealtimeClient(provider)` devuelve `SocketIoRealtimeClient`. Los componentes solo usan `useLiveChannel`.
- **Domain events + camino efímero**: los use cases emiten `ParticipantJoined` y `SessionStateChanged`. `AfterCommitRealtimeRelay` los publica al gateway solo si la transacción hizo commit (vía `transaction.afterCommit` del helper de Drizzle).
- **Value Objects**:
  - `JoinCode`: 8 dígitos, formato "#### ####", sin cero inicial.
  - `VoteKey`: 12 caracteres base32 en minúsculas.
  - `Nickname`: trim, de 1 a 30 caracteres, sin caracteres de control.
  - `SessionSeq`: contador monótono.

## Contratos (`packages/contracts`)

```ts
export const JoinCodeLookupResponse = z.object({ voteKey: z.string().length(12) })
export const JoinSource = z.enum(['code', 'qr', 'link', 'embed'])
export const JoinSessionRequest = z.object({ nickname: z.string().trim().min(1).max(30).nullable(), avatarKey: z.string(), source: z.string().optional() })
export const PresenterPresencePayload = z.object({ present: z.boolean(), changedAt: z.string().datetime() })
export const ParticipantTokenResponse = z.object({ token: z.string(), participant: ParticipantDto })
export const RealtimeConnection = z.object({ provider: z.enum(['socketio', 'ably', 'pusher']), url: z.string().url(), token: z.string(), channels: z.array(z.string()), expiresAt: z.string().datetime() })
export const RealtimeEnvelope = <T extends z.ZodTypeAny>(payload: T) => z.object({ type: z.string(), seq: z.number().int(), sessionId: z.string().uuid(), occurredAt: z.string().datetime(), payload })
export const LiveEvents = { 'session.state': SessionStatePayload, 'participant.joined': ParticipantJoinedPayload, 'participant.count': ParticipantCountPayload, 'presenter.presence': PresenterPresencePayload }
```

`ParticipantDto.nickname` es `string | null` (anónimo, R1.15). `source` se acepta como texto libre y el servidor lo normaliza a `JoinSource` (desconocido → `link`, R1.14). El snapshot del participante suma `presenterPresent: boolean`.

## Backend (`apps/api`)

### Schema Drizzle (migración `0001_live_foundation`)

Better Auth genera sus propias tablas (`user`, `session`, `account`, `organization`, `member`). A `user` se le suman `locale`, `detectedLocale`, `detectedLocaleTag` y `timeZone` (ver [[Spec - Multilenguaje (i18n)]]); en R2b, `deletionScheduledAt timestamptz null` (R1.17). La apariencia (R1.18) vive en `userProfile` (Fase 10). Las nuestras:

```ts
presentation: id uuid pk, presentationKey varchar(32) unique, organizationId → organization, ownerId → user, name varchar(150), createdAt, updatedAt
slide:        id uuid pk, presentationId → presentation (cascade), position int, type varchar(30), title varchar(250) default '', unique(presentationId, position) deferrable
liveSession:  id uuid pk, presentationId → presentation, voteKey varchar(12) unique, joinCode char(8), joinCodeExpiresAt, status varchar(10), currentSlideId → slide, seq bigint default 0, startedAt, endedAt, accountRequired boolean default false
              unique index (joinCode) where status <> 'ENDED'
participant:  id uuid pk, sessionId → liveSession (cascade), userId → user null, nickname varchar(30) null (null = anónimo, P-102), avatarKey varchar(40), joinedAt, lastSeenAt; index(sessionId)
```

### Endpoints (NestJS, validados con `ZodValidationPipe`)

| Método | Ruta | Actor | Use case |
|---|---|---|---|
| ALL | `/api/auth/*` | público | Handler de Better Auth (email, Google, organizaciones) |
| GET/PATCH | `/api/me` | presentador | `GetMyProfile`, `UpdateMyProfile` (nombre, idioma y huso horario) |
| POST | `/api/me/sessions/revoke-others` | presentador | `RevokeOtherSessions` (R1.16; Better Auth `revokeOtherSessions`) |
| POST / DELETE | `/api/me/deletion` | presentador (reautenticado) | `RequestAccountDeletion`, `CancelAccountDeletion` (R1.17; llegan en R2b con C15) |
| GET/POST | `/api/presentations` | presentador | `ListPresentations`, `CreatePresentation` |
| PATCH | `/api/presentations/:id` | dueño | `RenamePresentation` |
| POST | `/api/presentations/:id/sessions` | dueño | `StartLiveSession` |
| POST | `/api/live/sessions/:id/end` | dueño | `EndLiveSession` |
| POST | `/api/live/sessions/:id/join-code/renew` | dueño | `RenewJoinCode` |
| GET | `/api/join/:joinCode` | público (rate limit) | `LookupJoinCode` → 200 / 404 / 410 / 429 |
| POST | `/api/v/:voteKey/participants` | público | `JoinLiveSession` |
| PATCH | `/api/v/:voteKey/participants/me` | participante | `RenameParticipant` |
| GET | `/api/live/sessions/:id/snapshot` | presentador o participante | `GetLiveSnapshot` |
| GET | `/api/realtime/connection` | presentador o participante | `IssueRealtimeConnection` |
| PUT / DELETE | `/api/live/sessions/:id/presenter-presence` | dueño | `TrackPresenterPresence` (latido cada 5 s; DELETE al salir, también vía `sendBeacon`; R1.13) |

### Use cases

- **`StartLiveSession`**:
  1. genera el `VoteKey`;
  2. genera el `JoinCode` con `JoinCodeGenerator` (`crypto.randomInt`), con hasta 5 reintentos si hay colisión con el índice parcial;
  3. fija el vencimiento en `clock.now() + 2 días`;
  4. emite `SessionStateChanged`.
- **`JoinLiveSession`**:
  1. valida el estado y el vencimiento; si la sesión tiene `accountRequired` (Fase 12), exige sesión de Better Auth y crea o reutiliza el participante por `userId`;
  2. crea el participante y emite el token de participante (JWT HS256 con `sub`, `sid` y 24 h, firmado con `TRIBU_PARTICIPANT_SECRET`);
  3. guarda la presencia en `KeyValueStore` (`presence:{sessionId}`, set con TTL);
  4. emite `ParticipantJoined`;
  5. registra el evento de producto `participant_joined` con el `source` normalizado (R1.14).
- **`TrackPresenterPresence`** (R1.13): el latido renueva `presenter:{sessionId}` (TTL 15 s) y, si antes no estaba, publica `presenter.presence` con `present: true`; DELETE borra la clave y publica `present: false`. Un `PresenterPresenceSweeper` revisa cada 5 s las sesiones no terminadas con presencia marcada y clave vencida, y publica `present: false` una sola vez (lock con `incr` en `KeyValueStore`).
- **`GetLiveSnapshot`**: el host recibe la lista de participantes y el `seq`; el participante, su propio estado y el `seq`.
- **`IssueRealtimeConnection`**: delega en `RealtimeTokenIssuer.issue(subscriber, channels)`. Al host le da `session.{id}` y `session.{id}.host`; al participante, solo `session.{id}`.
- **Colaboradores**: `AvatarCatalog` (avatares propios y nombres aleatorios en el idioma resuelto del participante, del tipo "Carpincho Veloz" / "Swift Capybara"; una vez confirmado, el nombre no se vuelve a traducir, R-I18N.19) y `JoinAttemptLimiter`, sobre el puerto `RateLimiter`.

### Puertos y adapters de esta fase

```ts
interface RealtimeGateway { publish(channel: RealtimeChannel, event: RealtimeEnvelope): Promise<void> }
interface RealtimeTokenIssuer { issue(subscriber: Subscriber, channels: RealtimeChannel[]): Promise<RealtimeConnection> }
interface KeyValueStore { get(k): Promise<string|null>; set(k, v, ttlMs?): Promise<void>; incr(k, ttlMs?): Promise<number>; sadd(k, m, ttlMs?): Promise<void>; scard(k): Promise<number> }
interface RateLimiter { consume(key: string, limit: number, windowMs: number): Promise<{ allowed: boolean; retryAfterMs: number }> }
interface IdentityProvider { currentAccount(req): Promise<Account | null> }
```

- **`SocketIoRealtimeGateway`**: namespace `/live`; un canal es una room. El handshake valida el JWT de conexión y un `subscribe` a un canal que no está en el token se rechaza. El `@socket.io/redis-adapter` se activa con `TRIBU_REALTIME_REDIS_URL`.
- **`InMemoryRealtimeGateway`**: registra lo publicado; sirve para tests de use cases.
- **`RedisKeyValueStore`** (ioredis) e **`InMemoryKeyValueStore`**.

### Excepciones (mapeadas a códigos del contrato)

`JOIN_CODE_NOT_FOUND` (404), `SESSION_ENDED` (410), `JOIN_CODE_EXPIRED` (410), `TOO_MANY_ATTEMPTS` (429), `INVALID_NICKNAME` (400), `NICKNAME_REQUIRED` (400, R1.15), `WRONG_CURRENT_PASSWORD` (400, F1-81), `REAUTH_REQUIRED` (403, R1.17), `SOLE_WORKSPACE_ADMIN` (409, R1.17), `ACTIVE_SUBSCRIPTION` (409, R1.17). El front traduce el código con next-intl.

## Frontend (`apps/web`, Next.js App Router)

- **Grupos de rutas**:
  - `(marketing)/page.tsx`: landing SSR mínima con metadata.
  - `(join)/join/page.tsx` y `(join)/v/[voteKey]/page.tsx`: PWA del participante, `noindex`.
  - `(app)/app/page.tsx` y `(app)/app/p/[presentationKey]/present/page.tsx`: protegidas con el middleware de Better Auth, `noindex`.
- **`packages/realtime-client`**: interfaz `RealtimeClient`, `SocketIoRealtimeClient` y `createRealtimeClient(provider)`.
- **Hooks**:
  - `useLiveChannel(channel)`: suscribe, valida cada evento contra el contrato zod y descarta lo inválido con un log.
  - `useSeqGuard`: si ve un hueco de `seq`, invalida la query del snapshot.
  - `usePresenterPresence`: lee `presenterPresent` del snapshot y `presenter.presence`; muestra el aviso tras 10 s de ausencia (R1.13).
  - `usePresenterHeartbeat` (vista de presentación): latido cada 5 s y `sendBeacon` al salir.
- **Token del participante**: en `localStorage` con la clave `tribu.participant.{voteKey}` y try/catch. Si no se puede guardar, funciona en memoria.
- **Diseño**: el **sistema de diseño propio de Tribu** se define en el mockup de esta fase (tokens en variables CSS de Tailwind v4, tipografías de Google Fonts, paleta de 6 colores de opción, ✓/✗ que no dependen solo del color, botones píldora). Vive en `packages/ui` y se documenta en `Tribu - Sistema de diseño` antes de codificar.

## Observabilidad

- **Logs (pino, JSON)**:
  - `session.started` (`sessionId`, `presentationId`);
  - `participant.joined` (`sessionId`, `participantId`, **sin el nombre**, que es dato personal);
  - `session.ended` (duración y cantidad de participantes);
  - WARN `join_code.exhausted` tras 5 colisiones y WARN por rate limit superado.
- **Métricas OTel**:
  - `tribu.realtime.connections` (gauge por rol);
  - `tribu.realtime.published` (counter por tipo);
  - `tribu.realtime.publish.latency` (histograma);
  - `tribu.live.sessions.active` (gauge).
- **Health**: `/health` incluye Postgres, Redis y el adapter de tiempo real.

## Tests

- **Unitarios** (Vitest, sin Nest):
  - `JoinCode`: 7 o 9 dígitos y letras inválidos; sin cero inicial.
  - `Nickname`: trim, máximo 30, vacío inválido.
  - `JoinCodeGenerator`: 8 dígitos y sin cero inicial.
  - `StartLiveSession` con `FakeClock`: vencimiento exacto a los 2 días.
- **Contrato**:
  - `realtimeGatewayContract`: entrega en el canal, aislamiento entre canales, orden por `seq`, rechazo de canales fuera del token. Corre contra Socket.IO+Redis y contra la versión en memoria.
  - `keyValueStoreContract`: TTL, `incr` y sets. Corre contra Redis y contra la versión en memoria.
- **Integración** (Testcontainers Postgres + Redis):
  - unirse a una sesión `ENDED` da 410;
  - un código vencido da 410;
  - `ParticipantJoined` se publica solo después del commit, y un rollback no publica nada;
  - el snapshot del host lista participantes y el del participante no;
  - el rate limit devuelve 429 al intento 11.
- **E2E (Playwright)**: el presentador presenta y un participante se une desde otro contexto; el lobby muestra 1 conectado. Al recargar el participante, el contador sigue en 1.

## Verificación

- [ ] `pnpm turbo lint typecheck test` en verde y `pnpm --filter web build` sin errores.
- [ ] `docker compose up` levanta web, api, Postgres, Redis y Mailpit. Flujo manual en dos navegadores: presentar → unirse → ver el avatar sin recargar.
- [ ] Cortar la red del presentador 10 s y confirmar la resincronización.
- [ ] Cambiar `TRIBU_REALTIME_PROVIDER=memory` y confirmar que los tests de use cases siguen en verde (CA7).
- [ ] Lighthouse SEO ≥ 90 en `/`.

## Visto en la referencia, sin decidir

Para que Gabriel decida. No se agregó como funcionalidad.

1. **"Cambiar apariencia"** en el celular del participante (tema claro u oscuro).

Ya decididos (27-nov), aplicados en esta spec:
- Unirse sin pantalla de nombre: **Decidido: P-102** (pantalla con "Saltar", R1.15).
- Error con el código escrito: **Decidido: P-103** (F1-25, F1-26).
- "Crear cuenta" arriba en `/join`: **Decidido: P-104** (solo en el pie, F1-84).
- Origen de la unión (`?source=`): **Decidido: P-105** (R1.14).
- Dónde se dibuja "Mi cuenta": **Decidido: P-170** (versión mínima en esta fase, P1.5; la Fase 10 la completa).
- "Cerrar sesión en los demás dispositivos" y "Eliminar cuenta": **Decidido: P-163** (R1.16, R1.17).
- Apariencia de la app del presentador: **Decidido: P-162** (R1.18).
- Qué ve el participante cuando el presentador sale: **Decidido: P-106** (R1.13).
