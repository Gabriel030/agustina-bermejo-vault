---
proyecto: agustina-bermejo-app
tipo: spec funcional
estado: lista para implementar
épica: "[[Épica 9 - Gestión de personas]]"
spec técnica: "[[Spec técnica - Mi perfil]]"
---

# Spec funcional — Mi perfil

## Qué resuelve y para quién

Cualquier usuario autenticado (Alumno, Docente, Preceptor, Administrativo, Director) puede ver y editar su propia información: datos personales, contacto, domicilio, seguridad (cambio de contraseña + sesiones activas) y preferencias de notificación. También puede cambiar el tema visual de la interfaz sin necesidad de backend.

La pantalla es transversal a todos los roles — se accede desde el menú de usuario en el header, independientemente del rol.

## Flujos de usuario

### 1 — Ver el perfil
1. El usuario hace click en su avatar/nombre en el header.
2. El sistema navega a `/perfil` y muestra la pantalla con todas las secciones.
3. Los datos se cargan desde `GET /me` (datos personales, contacto, domicilio) y `GET /me/notification-preferences` (notificaciones).

### 2 — Editar datos personales / contacto / domicilio
1. El usuario edita uno o más campos en cualquiera de las tres secciones.
2. Hace click en "Guardar".
3. El sistema llama a `PUT /me` con los campos modificados.
4. Si el update es exitoso, los campos vuelven al estado de solo lectura con los datos actualizados.
5. Si el backend responde 400, se muestra el mensaje de error correspondiente.

**Campos por sección:**

| Sección | Editable | Solo lectura |
|---|---|---|
| Datos personales | DNI, Sexo/Género | Nombre, Apellido, Rol |
| Contacto | Email, Teléfono | — |
| Domicilio | Calle, Número, Piso, Ciudad, Provincia, CP, País | — |

### 3 — Cambiar contraseña
1. El usuario ingresa su contraseña actual y la nueva contraseña (con confirmación).
2. Hace click en "Cambiar contraseña".
3. El sistema llama a `PUT /me/password`.
4. Si es exitoso (204): el sistema cierra todas las sesiones activas (incluida la actual), limpia el token del almacenamiento local y redirige al login con el mensaje "Tu contraseña fue actualizada. Iniciá sesión nuevamente."
5. Si la contraseña actual es incorrecta (400): se muestra "La contraseña actual no es correcta."
6. Si la nueva contraseña no cumple la política (400): se muestra el mensaje de validación.

### 4 — Ver sesiones activas
1. El sistema carga `GET /me/sessions` y muestra la lista de sesiones no expiradas y no revocadas.
2. Cada fila muestra: fecha de inicio y fecha de expiración.
3. Hay un botón "Cerrar todas las sesiones".

### 5 — Cerrar todas las sesiones
1. El usuario hace click en "Cerrar todas las sesiones".
2. El sistema muestra un modal de confirmación: "Esto cerrará todas tus sesiones activas, incluyendo esta. Tendrás que volver a iniciar sesión."
3. Si el usuario confirma, el sistema llama a `DELETE /me/sessions`.
4. El sistema limpia el token del almacenamiento local y redirige al login.

### 6 — Configurar preferencias de notificación
1. El sistema carga `GET /me/notification-preferences` y muestra una tabla de eventos × canales (App / Email) con toggles.
2. WhatsApp aparece como columna deshabilitada con tooltip "Próximamente".
3. Cada toggle invoca `PUT /me/notification-preferences` con el estado actualizado completo.
4. Los cambios se guardan inmediatamente al cambiar cada toggle (sin botón Guardar separado).

**Eventos disponibles:**

| Evento | Descripción |
|---|---|
| Alta de cuenta | Bienvenida al sistema |
| Inscripción a materia | Confirmación de inscripción |
| Nota cargada | El docente cargó una calificación |
| Factura generada | Se emitió una nueva cuota |
| Vencimiento próximo | Cuota por vencer en los próximos 5 días |
| Mesa de examen | Inscripción confirmada a mesa |
| Aviso institucional | Comunicado de la institución |

### 7 — Cambiar tema
1. El usuario selecciona "Claro" u "Oscuro" en la sección Apariencia.
2. El cambio se aplica de forma inmediata sin recargar la página.
3. La preferencia se persiste en `localStorage` — no requiere backend.

## Reglas de negocio

- Nombre y Apellido son **siempre de solo lectura** — solo se modifican mediante flujos administrativos.
- El Rol también es de solo lectura.
- La nueva contraseña debe cumplir la misma política que ya aplica el backend para el registro (mínimo 8 caracteres, al menos una mayúscula, una minúscula y un dígito).
- Cambiar la contraseña **revoca todas las sesiones activas del usuario**, incluyendo la actual. El usuario queda deslogueado en todos sus dispositivos.
- "Cerrar todas las sesiones" también revoca todas las sesiones, incluyendo la actual.
- Las preferencias de notificación están habilitadas por defecto — si un usuario no tiene ninguna preferencia registrada, se asume que todas están activas.

## Criterios de aceptación

- **Dado** un usuario autenticado con cualquier rol, **cuando** navega a `/perfil`, **entonces** ve sus datos personales cargados desde el backend.
- **Dado** que el usuario edita el email, **cuando** guarda, **entonces** `PUT /me` se llama con el email nuevo y los demás campos sin cambios.
- **Dado** que el usuario ingresa su contraseña actual correcta y una nueva válida, **cuando** confirma el cambio, **entonces** recibe 204 del backend y es redirigido al login.
- **Dado** que el usuario ingresa una contraseña actual incorrecta, **cuando** intenta cambiar, **entonces** ve el mensaje "La contraseña actual no es correcta" y no es redirigido.
- **Dado** que el usuario confirma "Cerrar todas las sesiones", **cuando** el backend responde 204, **entonces** es redirigido al login.
- **Dado** que el usuario desactiva un toggle de notificación, **cuando** el PUT retorna 200, **entonces** el toggle queda en el estado actualizado sin necesidad de recargar.
- **Dado** que el usuario selecciona "Oscuro" en Apariencia, **entonces** el tema cambia de forma inmediata y se mantiene al recargar la página.

## Fuera de alcance

- **Foto de perfil**: requiere una decisión previa sobre la estrategia de almacenamiento de archivos (local vs S3). Queda como fase futura.
- **Métodos de login activos (local + Google simultáneamente)**: el esquema actual usa una sola columna `auth_provider`. Mostrar ambos a la vez requiere migrar a una tabla `person_auth_provider`. Queda diferido.
- **WhatsApp**: se muestra como columna deshabilitada con "Próximamente" — no implementado.
- **Notificaciones dentro de la app** (bell icon, feed de notificaciones): la tabla `notification_preference.channel = APP` persiste la preferencia, pero el mecanismo de delivery en tiempo real es de otra épica.

## Preguntas abiertas

- ¿El campo Sexo/Género debe ser texto libre o un select con opciones predefinidas? La entidad ya tiene `sex` como `VARCHAR` libre — ¿se mantiene así o se convierte a enum?
- ¿Qué política define "próximos 5 días" para el evento de vencimiento? (afecta solo al dispatch de notificaciones, no a esta pantalla)
