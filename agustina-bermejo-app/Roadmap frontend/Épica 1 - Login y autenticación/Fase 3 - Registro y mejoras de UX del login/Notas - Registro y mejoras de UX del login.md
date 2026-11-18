---
proyecto: agustina-bermejo-app
tipo: notas (pendiente de convertir en spec)
estado: para especificar
rama base: develop
---

# Notas — Registro y mejoras de UX del login

Anotado durante la verificación manual de la Fase 1 (2026-08-27), a pedido del
usuario. **Todavía no es una spec ejecutable** — son 3 items detectados, cada uno
con distinto nivel de definición. Antes de tomar esta fase, convertir esto en una
spec real con la skill `spec-writing` (o al menos completar la sección de
decisiones/alcance de cada item de abajo).

## 1. Flujo de "Registrarse" — distinto del de "Ingresar"

Pedido del usuario: el login necesita un flujo de registro, separado del de
inicio de sesión (no un formulario mezclado en la misma pantalla).

**Contexto verificado que hay que resolver antes de diseñar esto**: hoy el
sistema **no tiene ningún endpoint público para que una persona se cree su
propia cuenta con usuario/contraseña**. Lo único público-sin-JWT además de
`/auth/**` es `POST /prospects` (`ProspectController.java:35`,
`CreateProspectRequest`: nombre, apellido, email, teléfono, institutionId) —
pero eso no crea una cuenta logueable, crea un **Student en estado prospecto**
que un Preceptor/Administrativo revisa, le sube documentos y recién ahí
confirma el alta (`POST /prospects/{id}/confirm`). El alta real de la `Person`
con usuario/contraseña ocurre en ese momento de confirmación por parte de
staff, no en el momento del formulario público — y dispara el flujo de
"contraseña provisoria" ya documentado (`PersonFactory.crearPersonBase` +
`requestPasswordReset`, ver [[Spec - Fundación técnica y login local]]).

**Pregunta abierta que bloquea diseñar esto** (preguntar al usuario, no asumir):
¿"Registrarse" en el login es literalmente este flujo de prospecto (un
candidato a alumno pide sumarse) redirigido/expuesto mejor en el frontend? ¿O
es un concepto nuevo (alguien que ya es una `Person` en el sistema —por ejemplo
dado de alta por Administrativo sin pasar por Secretaría— se autogestiona su
primer ingreso)? Son dos features completamente distintas con dueños de
decisión distintos (producto/admisión vs. autoservicio de cuenta).

## 2. Ojito para mostrar/ocultar contraseña

Pedido del usuario: en el campo de contraseña (Login, y cualquier otro campo de
password que se agregue después — reset de contraseña, cambio de contraseña en
Opciones), un ícono de ojo que al presionarlo alterna el input entre
`type="password"` y `type="text"`.

Este item **sí está completamente definido**, es chico y no tiene preguntas de
producto pendientes — es el primer candidato para implementar apenas se abra
esta fase (o incluso antes, como fast-follow de la Fase 1, si el usuario lo
pide suelto). Implementación: estado `mostrar` en el componente de contraseña
(candidato a subir a `components/ui/` como variante de `Input` si se repite en
más de una pantalla — ver regla de "cuándo sube a compartido" en
[docs/context/frontend.md](../../../../docs/context/frontend.md)), ícono
`lucide-react` (ya es dependencia del proyecto vía shadcn) `Eye`/`EyeOff`.

## 3. (Hallazgo, no pedido explícito) — el login hoy NO acepta DNI ni email, solo `username`

Detectado al hacer la prueba manual de login en el navegador: el placeholder del
campo dice "DNI o email" (así está en el mockup `Login.dc.html`), pero
`AuthService.login` (`AuthService.java:82`) resuelve la persona por
`personRepository.findByUsername(username)` — **literal**, no hay fallback a
buscar por DNI ni por email. Probar con el email de una persona real da 401
aunque la contraseña sea correcta.

Esto es una discrepancia real entre el mockup (promete DNI o email) y el
backend (solo username) — no es una regresión de la Fase 1, es preexistente al
`AuthService` actual. Anotado acá porque es la misma pantalla que las dos
mejoras de arriba; conviene resolverlas juntas. Si se resuelve, decidir con el
usuario: ¿el backend pasa a aceptar los 3 (`findByUsernameOrDniOrEmail`), o el
mockup/copy se ajusta a "usuario" nomás? Es una decisión de producto, no una
implementación a ciegas.
