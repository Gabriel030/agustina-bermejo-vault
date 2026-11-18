---
proyecto: agustina-bermejo-app
tipo: spec funcional
estado: lista para implementar
épica: "[[Épica 9 - Gestión de personas]]"
spec técnica: "[[Spec técnica - Acciones en el legajo]]"
depende de: "[[Fase 9.2 - Padrón de alumnos/Spec funcional - Padrón de alumnos]]"
---

# Spec funcional — Acciones en el legajo

## Qué resuelve y para quién

Agrega dos acciones al legajo del alumno (construido en Fase 9.2): dar de baja al alumno con motivo, y resetear su contraseña. Ambas se ejecutan desde modales que aparecen en el legajo. El Director solo puede ver el legajo, no puede ejecutar estas acciones.

Sin pantallas nuevas — esta fase extiende el legajo de 9.2.

## Flujo 1 — Dar de baja al alumno

1. El Preceptor o Administrativo abre el legajo de un alumno activo.
2. Hace click en el botón "Dar de baja" (visible solo a PRECEPTOR y ADMINISTRATIVO).
3. Se abre un modal con:
   - Select "Motivo": Abandono / Cambio de carrera / Otro (requerido).
   - Textarea "Detalle" (opcional, texto libre).
   - Dos botones: "Cancelar" y "Confirmar baja" (rojo, destructivo).
4. Al confirmar, el sistema llama `POST /students/{id}/withdraw`.
5. Si el backend responde 204: el modal se cierra, la query del legajo se invalida, y el botón "Dar de baja" desaparece. El alumno aparece en el tab "Bajas" del listado.
6. Si el backend responde error, se muestra el mensaje de error en el modal.

**Estado post-baja en el legajo:** el tab Datos personales muestra el motivo de baja y el detalle (ya contemplado en Fase 9.2). Los tabs del legajo quedan en modo lectura — no hay botones de acción.

## Flujo 2 — Resetear contraseña del alumno

1. El Preceptor o Administrativo abre el legajo de cualquier alumno (activo o prospecto).
2. Hace click en "Resetear contraseña".
3. Se abre un modal de confirmación simple: "¿Enviar el link de recuperación de contraseña a `{email}`?"
4. Al confirmar, el sistema llama `POST /students/{id}/reset-password`.
5. Si el backend responde 202: el modal se cierra con toast "Email enviado a `{email}`."
6. El sistema nunca expone la contraseña — solo envía el link de reset al email del alumno.

## Reglas de negocio

- Ambas acciones son **solo para PRECEPTOR y ADMINISTRATIVO**. El Director no ve los botones.
- No hay confirmación doble para el reset de contraseña — la acción es reversible (el alumno puede ignorar el email).
- La baja sí tiene confirmación destructiva con un botón rojo explícito.
- Un alumno dado de baja no puede darse de baja de nuevo — el botón "Dar de baja" no aparece si `status=DELETED`.
- El reset de contraseña se puede hacer aunque el alumno esté dado de baja — no hay restricción en el backend.
- Motivos de baja traducidos para el usuario: ABANDONO → "Abandono", CAMBIO_CARRERA → "Cambio de carrera", OTRO → "Otro".

## Criterios de aceptación

- **Dado** un PRECEPTOR en el legajo de un alumno activo, **cuando** hace click en "Dar de baja", **entonces** aparece el modal con el select de motivo.
- **Dado** que el motivo es requerido, **cuando** el usuario intenta confirmar sin elegir motivo, **entonces** el botón "Confirmar baja" está deshabilitado.
- **Dado** que el usuario confirma la baja, **cuando** el backend responde 204, **entonces** el modal se cierra y el alumno ya no aparece en el tab "Activos".
- **Dado** un alumno ya dado de baja, **cuando** el PRECEPTOR abre su legajo, **entonces** el botón "Dar de baja" no está visible.
- **Dado** un DIRECTOR en el legajo, **cuando** abre la pantalla, **entonces** los botones "Dar de baja" y "Resetear contraseña" no son visibles.
- **Dado** que el PRECEPTOR confirma el reset de contraseña, **cuando** el backend responde 202, **entonces** aparece el toast "Email enviado a {email}" y el modal se cierra.

## Fuera de alcance

- Reactivar un alumno dado de baja: no hay flujo de reversión en esta épica.
- Invalidar sesiones activas del alumno al darlo de baja: el backend actual no lo hace (ver spec técnica — deuda técnica).
- Alta de baja de personal: es Fase 9.5.
