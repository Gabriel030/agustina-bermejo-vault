---
proyecto: agustina-bermejo-app
tipo: spec funcional
estado: lista para implementar
épica: "[[Épica 9 - Gestión de personas]]"
spec técnica: "[[Spec técnica - Alta de alumno]]"
---

# Spec funcional — Alta de alumno

## Qué resuelve y para quién

El sistema necesita dos formas de incorporar nuevos alumnos: que el propio interesado inicie su preinscripción desde una landing pública (sin estar logueado), y que un Preceptor o Administrativo lo dé de alta desde el panel interno cuando el alumno se presenta en persona.

Ambas entradas siguen el mismo flujo de 4 pasos (wizard), pero con diferencias en quién los completa y si se requiere verificación de email. Al final del proceso el alumno queda en estado CONFIRMADO y recibe por email el link para activar su contraseña.

## Dos entradas al mismo wizard

### Entrada 1 — Landing pública (el alumno inicia su preinscripción)

1. El alumno accede a la URL pública `/inscripcion` sin estar autenticado.
2. Ve el Step 1 del wizard: nombre, apellido, email, teléfono.
3. Al enviar el Step 1, el sistema crea el prospecto y envía un email de verificación de dirección.
4. El sistema muestra un mensaje: "Te enviamos un email de confirmación a `{email}`. Podés completar el resto del formulario ahora — el Preceptor lo revisará antes de finalizar tu alta."
5. El alumno **no completa el resto del wizard** por su cuenta — los pasos 2, 3 y 4 los completa el Preceptor/Administrativo desde el panel interno al revisar la preinscripción.
6. En el listado de Prospectos (Fase 9.2), la fila del alumno muestra un indicador de si su email fue verificado o no.

### Entrada 2 — Panel interno (el Preceptor da de alta desde mostrador)

1. El Preceptor o Administrativo hace click en "Nuevo alumno" desde el listado de alumnos.
2. Ve el wizard completo de 4 pasos y puede navegar libremente entre ellos.
3. No se envía verificación de email — la identidad del alumno ya fue validada con documentos físicos.

## Flujos del wizard (4 pasos)

### Step 1 — Datos básicos

**Campos:** Nombre, Apellido, Email, Teléfono (opcional).

- Al completar y avanzar:
  - Si es el **flujo landing**: el sistema llama `POST /prospects` y envía el email de verificación. El alumno ve el mensaje de confirmación y el wizard termina su parte (el resto lo completa el Preceptor).
  - Si es el **flujo panel**: el sistema llama `POST /prospects` sin enviar verificación. El wizard continúa al Step 2.
- Si el email ya existe en el sistema, se muestra: "Ya existe una cuenta con ese email."

### Step 2 — Documentos

**Campos:** DNI frente, DNI dorso, Analítico secundario.

- Cada documento se sube individualmente con `POST /prospects/{id}/documents`.
- Formatos aceptados: PDF, JPG, PNG. Tamaño máximo: 5 MB por archivo.
- Si un tipo de documento ya estaba subido, el nuevo reemplaza al anterior.
- Los tres documentos son opcionales en este paso — el Preceptor puede avanzar aunque no estén todos.
- Un ícono indica el estado de cada documento: pendiente / cargado.

### Step 3 — Datos de confirmación

**Campos:** DNI (número), Calle, Número, Piso (opcional), Ciudad, Provincia, Código Postal (opcional), País (opcional).

- El Preceptor completa los datos que le entregó el alumno en persona.
- Al guardar, el sistema llama `PUT /prospects/{id}` para persistir el borrador sin confirmar.
- Si el DNI ya pertenece a otro alumno, se muestra: "El DNI ingresado ya está registrado."

### Step 4 — Resumen y confirmación

- El sistema muestra un resumen de todos los datos ingresados en los pasos anteriores.
- Hay un botón "Confirmar alta" que abre un **modal de confirmación destructiva** antes de ejecutar.
- El modal dice: "¿Confirmar el alta de `{nombre apellido}`? Esta acción activará la cuenta y enviará al alumno el link para crear su contraseña. No se puede deshacer."
- Al confirmar, el sistema llama `POST /prospects/{id}/confirm`.
- Si es exitoso: se navega al legajo del alumno recién creado (Fase 9.2) con un toast "Alta completada. `{nombre}` recibió el email para activar su contraseña."
- El alumno queda en estado **Activo / Confirmado** en el listado.

## Verificación de email (flujo landing)

- Al crear el prospecto desde la landing, el sistema envía automáticamente el email de verificación.
- Si el Preceptor quiere reenviar el link (porque el alumno no lo recibió), puede hacer click en "Reenviar verificación" desde la fila en el listado de Prospectos. Esto llama `POST /prospects/{id}/send-verification`.
- El alumno hace click en el link del email → `GET /verify-email?token=` → su email queda marcado como verificado.
- El estado de verificación se muestra como indicador informativo en el wizard y en el listado de Prospectos. **No bloquea el avance del wizard ni la confirmación del alta**.

## Reglas de negocio

- El step del wizard muestra en **verde** cuando todos sus campos obligatorios están completos. En **azul** si está en curso. En **gris** si no fue iniciado.
- La navegación entre steps es libre — el Preceptor puede ir y volver.
- El wizard guarda el progreso en el backend (`PUT /prospects/{id}`) al avanzar de step, no solo al confirmar. Así, si el Preceptor cierra el tab y vuelve, los datos están guardados.
- `username` se asigna al alumno recién al confirmar el alta (`POST /prospects/{id}/confirm`) y es igual al DNI.
- La confirmación del alta dispara automáticamente el envío del email de activación de contraseña — el Preceptor no tiene que hacer nada extra.
- El email de verificación tiene una validez de 48 horas. Vencido el token, el Preceptor puede reenviar uno nuevo.
- Un prospecto ya confirmado no puede confirmarse de nuevo — el backend responde 409.

## Criterios de aceptación

- **Dado** un alumno anónimo en `/inscripcion`, **cuando** completa el Step 1 con datos válidos y envía, **entonces** el sistema crea el prospecto, envía el email de verificación, y muestra el mensaje de confirmación.
- **Dado** un email ya registrado, **cuando** el alumno intenta crear un prospecto, **entonces** ve el mensaje "Ya existe una cuenta con ese email" y no se crea ningún registro.
- **Dado** un Preceptor en el panel, **cuando** inicia "Nuevo alumno" y completa el Step 1, **entonces** el sistema crea el prospecto **sin** enviar email de verificación y avanza al Step 2.
- **Dado** que el Preceptor sube un documento en el Step 2, **cuando** sube el mismo tipo de documento de nuevo, **entonces** el nuevo reemplaza al anterior y el ícono queda en verde.
- **Dado** que el Preceptor cierra el tab en el Step 3 sin confirmar, **cuando** vuelve a abrir el wizard del mismo prospecto, **entonces** ve los datos del Step 3 que ya había ingresado.
- **Dado** que el Preceptor confirma el alta en el Step 4, **cuando** el backend responde 200, **entonces** se navega al legajo del alumno y aparece el toast de alta completada.
- **Dado** un prospecto ya confirmado, **cuando** se intenta confirmar de nuevo, **entonces** el backend responde 409 y el frontend muestra un error.
- **Dado** que el alumno hace click en el link de verificación de email, **cuando** el token es válido, **entonces** el email queda marcado como verificado y el indicador en el listado de Prospectos cambia.
- **Dado** que el Preceptor hace "Reenviar verificación" desde el listado, **cuando** el backend responde 204, **entonces** se muestra un toast "Email de verificación reenviado."

## Fuera de alcance

- **Preview de documentos en el wizard**: el Preceptor puede ver el nombre del archivo subido y su ícono, pero no previsualizar el PDF/imagen. El preview es de otra fase (decisión de storage).
- **Alta de Administrativo**: es RF-DI-04, solo para el Director, backend pendiente. Se cubre en Fase 9.5.
- **Edición de un prospecto ya confirmado**: fuera de esta fase.
- **Flujo de pago o inscripción a carrera**: el alta de alumno no incluye inscripción. Eso es de Épica 10.
- **Captura de DNI con cámara**: fuera de scope.

## Preguntas abiertas

- ¿La landing pública `/inscripcion` necesita un selector de institución? `CreateProspectRequest` tiene `institutionId` como campo requerido. En instalaciones multi-institución, el alumno debería poder elegir. En instalaciones single-institución, se podría precargar automáticamente. ¿Cómo se configura esto?
- ¿Qué pasa con un prospecto que nunca se confirma? ¿Hay un proceso de limpieza/expiración de prospectos huérfanos?
