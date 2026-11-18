---
proyecto: agustina-bermejo-app
tipo: spec funcional
estado: lista para implementar
épica: "[[Épica 9 - Gestión de personas]]"
spec técnica: "[[Spec técnica - Gestión de personal]]"
---

# Spec funcional — Gestión de personal

## Qué resuelve y para quién

El Administrativo y el Director necesitan ver el listado del personal activo de la institución (Docentes y Preceptores), dar de alta nuevo personal, editar sus datos de contacto y domicilio, dar de baja con reversibilidad, y resetear su contraseña. El Director tiene además la capacidad de dar de alta Administrativos.

El Director puede ver todo y ejecutar todas las acciones. El Administrativo puede operar sobre Docentes y Preceptores, pero no sobre otros Administrativos.

## Flujos de usuario

### 1 — Ver el listado de personal

1. El usuario navega a la sección "Personal".
2. El sistema carga el listado con el tab **Activos** y sin filtro de rol (todos los roles activos visibles para el actor).
3. Cada fila muestra: nombre completo, DNI, email, teléfono, rol.
4. El listado se ordena por apellido ascendente por defecto.

**Qué ve cada rol:**
- **Administrativo**: ve Docentes y Preceptores activos. No ve otros Administrativos.
- **Director**: ve Docentes, Preceptores y Administrativos activos.

### 2 — Filtrar por rol

1. El usuario selecciona un rol en el filtro de columna "Rol" (Docente / Preceptor / todos).
2. El listado se filtra de forma reactiva.

### 3 — Cambiar entre tab Activos y tab Bajas

1. Tab **Activos**: personal con `status=ACTIVE`.
2. Tab **Bajas**: personal con `status=INACTIVE` (baja lógica reversible).
3. Las mismas restricciones por rol del actor aplican en ambos tabs.

### 4 — Alta de personal (modal)

1. El usuario hace click en "Nuevo personal".
2. Se abre un modal con formulario de alta:
   - Nombre, Apellido (requeridos)
   - Email (requerido)
   - DNI (requerido)
   - Rol: select con los roles que el actor puede crear
     - Administrativo → opciones: Docente, Preceptor
     - Director → opciones: Docente, Preceptor, Administrativo
   - Teléfono (opcional)
   - Domicilio completo (opcional en el alta — puede editarse después)
3. Al confirmar, el sistema llama `POST /staff`.
4. Si es exitoso: el modal se cierra, el listado se recarga, y el nuevo miembro del personal recibe el email para activar su contraseña.
5. Si el DNI ya existe: se muestra "El DNI ingresado ya está registrado."
6. Si el actor intenta crear un rol que no le corresponde (p.ej. Administrativo queriendo crear otro Administrativo), el backend responde 403.

### 5 — Ver legajo del personal

1. El usuario hace click en una fila del listado.
2. El sistema navega al legajo del miembro del personal.
3. El legajo muestra:
   - Datos personales: nombre, apellido, DNI, email, teléfono, rol.
   - Domicilio completo.
   - Tab Comisiones (placeholder — se completa en [[Épica 10 - Gestión académica]]).
4. Botones de acción visibles según rol del actor y estado del miembro:
   - "Editar" — siempre visible para quienes tienen permiso.
   - "Dar de baja" — visible si `status=ACTIVE`.
   - "Reactivar" — visible si `status=INACTIVE`.
   - "Resetear contraseña" — siempre visible.

### 6 — Editar datos del personal (modal)

1. El usuario hace click en "Editar" en el legajo.
2. Se abre un modal con los campos editables:
   - Email, Teléfono
   - Domicilio completo
3. **Nombre, Apellido, DNI y Rol son de solo lectura.**
4. Al guardar, el sistema llama `PUT /staff/{id}`.
5. Si es exitoso, el modal se cierra y el legajo muestra los datos actualizados.

### 7 — Dar de baja al personal (modal)

1. El usuario hace click en "Dar de baja".
2. Se abre un modal de confirmación: "¿Dar de baja a `{nombre apellido}`? El login será bloqueado inmediatamente. Esta acción es reversible."
3. Al confirmar, el sistema llama `POST /staff/{id}/withdraw`.
4. Si es exitoso: el personal pasa al tab "Bajas". El legajo muestra el estado "Inactivo" y el botón "Dar de baja" se reemplaza por "Reactivar".

### 8 — Reactivar al personal (modal)

1. El usuario abre el legajo de un miembro en estado Baja.
2. Hace click en "Reactivar".
3. Modal de confirmación: "¿Reactivar a `{nombre apellido}`? Volverá a poder iniciar sesión."
4. Al confirmar, el sistema llama `POST /staff/{id}/reactivate`.
5. Si es exitoso: el miembro pasa al tab "Activos".

### 9 — Resetear contraseña del personal (modal)

1. El usuario hace click en "Resetear contraseña".
2. Modal simple: "¿Enviar el link de recuperación de contraseña a `{email}`?"
3. Al confirmar, el sistema llama `POST /staff/{id}/reset-password`.
4. Toast de confirmación: "Email enviado a `{email}`."

## Reglas de negocio

- **Baja de personal es `INACTIVE`, no `DELETED`**: reversible. Un docente puede volver. Las FKs de comisiones se preservan — la historia académica queda intacta.
- El login se bloquea inmediatamente al dar de baja (el backend seteando `status=INACTIVE` impide el login — `AuthService` rechaza status != ACTIVE).
- **Nombre, Apellido, DNI y Rol son de solo lectura** después del alta. Cambios de estos datos requieren un proceso administrativo fuera de esta pantalla.
- Las **sesiones activas** del miembro no se invalidan automáticamente al dar de baja — deuda técnica documentada. El miembro podría seguir usando la app hasta que el token expire.
- El **Administrativo no puede operar sobre otros Administrativos** — el backend lo rechaza con 403. El frontend no debe mostrar la opción, pero el backend es el guardián real.
- Alta de Administrativo: solo el **Director** puede hacerlo. El backend ya aplica la política en `StaffRoleAssignmentPolicy` — el frontend solo ajusta las opciones del select de rol según el rol del actor.

## Criterios de aceptación

- **Dado** un Administrativo autenticado, **cuando** abre el listado de personal, **entonces** solo ve Docentes y Preceptores, no otros Administrativos.
- **Dado** un Director autenticado, **cuando** abre el listado de personal, **entonces** ve Docentes, Preceptores y Administrativos.
- **Dado** que el Administrativo abre el modal de alta, **cuando** despliega el select de rol, **entonces** ve solo "Docente" y "Preceptor" como opciones.
- **Dado** que el Director abre el modal de alta, **cuando** despliega el select de rol, **entonces** ve "Docente", "Preceptor" y "Administrativo".
- **Dado** que el usuario da de alta nuevo personal, **cuando** el backend responde 201, **entonces** el listado se recarga y el nuevo miembro aparece en tab Activos.
- **Dado** que el usuario confirma la baja, **cuando** el backend responde 204, **entonces** el miembro desaparece del tab "Activos" y aparece en el tab "Bajas".
- **Dado** que el usuario hace click en "Reactivar" en el legajo de un miembro en Baja, **cuando** el backend responde 204, **entonces** el miembro vuelve al tab "Activos".
- **Dado** que el Administrativo intenta dar de alta un Administrativo, **cuando** el backend responde 403, **entonces** el frontend muestra un mensaje de error.

## Fuera de alcance

- Reasignación de comisiones tras baja de docente: es de [[Épica 10 - Gestión académica]].
- Tab Comisiones en el legajo: placeholder en esta fase.
- Invalidación de sesiones activas al dar de baja: deuda técnica.
- Cambio de nombre, apellido, DNI o rol: no hay flujo en esta épica.
- Alta de Director: fuera de scope (require flujo de super-admin que no está diseñado).
