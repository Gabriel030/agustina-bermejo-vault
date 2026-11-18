---
proyecto: agustina-bermejo-app
tipo: spec funcional
estado: para implementar
---

# Spec funcional — Recuperar contraseña

[[Spec técnica - Recuperar contraseña]]

## Qué resuelve y para quién

Cualquier persona con cuenta en el sistema (sin importar si entra con
usuario/contraseña, con Google, o ambos) que no puede entrar porque no
recuerda o no tiene todavía una contraseña propia. Hoy el botón "¿Olvidaste tu
contraseña?" de la pantalla de Login existe pero no lleva a ningún lado real —
es un link roto (hallado en una auditoría de navegación de la app, no un
pedido nuevo).

Esta spec resuelve dos cosas a la vez, porque terminaron siendo la misma
funcionalidad:

1. El caso obvio — alguien con contraseña local que se la olvidó.
2. El caso de alguien que se registró directamente con Google y **nunca tuvo
   contraseña** — hoy, si esa persona alguna vez quiere entrar con
   usuario/contraseña (por ejemplo porque cambió de cuenta de Google, o
   simplemente prefiere no depender de Google en ese momento), no tiene
   ninguna forma de conseguir una. Este mismo flujo se la da: pedir "olvidé mi
   contraseña" para una cuenta de Google no devuelve un error ni un mensaje
   vacío — te deja poner una contraseña por primera vez. A partir de ahí esa
   persona puede entrar de las dos formas, indistintamente.

Esto también cierra una pregunta que había quedado abierta al revisar el
login con Google: qué le pasa a alguien con cuenta Google que intenta entrar
por el formulario de usuario/contraseña y falla. La respuesta ya no necesita
un mensaje especial en Login — "olvidé mi contraseña" funciona para cualquier
cuenta, siempre.

## Decisión de modelo: una cuenta puede tener los dos métodos de acceso

Hasta ahora `authProvider` (`LOCAL`/`GOOGLE`) funcionaba, en la práctica, como
si cada `Person` solo pudiera entrar de una forma. Esto deja de ser así:

- Una persona que se registró local y después vinculó Google (ya funciona
  hoy, ver [[Spec técnica - Login con Google (OAuth)]]) puede entrar con
  cualquiera de las dos.
- Una persona que se registró con Google y ahora, vía este flujo, pone una
  contraseña por primera vez, pasa a poder entrar con cualquiera de las dos.

`authProvider` sigue existiendo como dato informativo de "cómo se dio de alta
originalmente", pero deja de ser lo que determina qué métodos de login están
habilitados — eso ahora depende de si la cuenta tiene contraseña seteada
y/o cuenta de Google vinculada, cada una por separado.

## Flujo de usuario

1. En Login, la persona hace click en "¿Olvidaste tu contraseña?".
2. Llega a una pantalla que pide su email. La envía.
3. Sin importar si ese email tiene o no una cuenta asociada (y sin importar
   si esa cuenta es Google, local, o ambas), la pantalla muestra el mismo
   mensaje genérico ("si existe una cuenta con ese email, te mandamos un
   código") — nunca confirma ni desmiente si el email está registrado, ni
   qué tipo de cuenta es.
4. Si el email correspondía a una cuenta real, le llega un correo con un
   **código de 6 dígitos**, con el logo de la institución. No es un link — un
   código para tipear a mano, para que funcione igual de bien si la persona
   está usando la PWA instalada en el celular (un link de email abriendo el
   navegador del sistema en vez de la app instalada es una fricción real que
   así se evita).
5. En la misma pantalla donde llegó desde el email (o volviendo a entrar a
   ese link fijo), ve un formulario con tres campos: el código recibido,
   nueva contraseña y repetir contraseña — mismas reglas que ya rigen en
   Registrarse (mínimo 8 caracteres, letras y números).
6. Si el código es correcto y no venció, la contraseña queda seteada (o
   creada, si la cuenta no tenía una) y la persona es redirigida a Login para
   entrar con su contraseña nueva.
7. Si el código es incorrecto, ve un error y puede reintentar en la misma
   pantalla — hasta un máximo de intentos, después del cual el código queda
   invalidado y tiene que pedir uno nuevo (mismo criterio que un cajero
   automático bloqueando la tarjeta tras varios PIN incorrectos: evita que
   alguien pruebe los 1.000.000 de combinaciones posibles a fuerza bruta).
8. Si el código venció (pasaron más de 15 minutos) o ya se usó, ve un mensaje
   claro de que el código venció y un link para pedir uno nuevo, no un error
   genérico de "código incorrecto".

## Reglas de negocio

- **Anti-enumeración**: el paso 3 nunca revela si el email existe, ni de qué
  tipo es la cuenta — mismo mensaje siempre, para cualquier resultado.
- **Universal, sin importar el método de alta**: cualquier `Person` con ese
  email recibe el código, sea `LOCAL`, `GOOGLE`, o ya tenga ambos métodos
  vinculados. No hay ningún caso en el que "olvidé mi contraseña" no haga
  nada — a diferencia del diseño anterior de esta misma spec, donde una
  cuenta Google caía silenciosamente en el caso "no existe".
- **Código de un solo uso, con vencimiento y límite de intentos**: 6 dígitos,
  vence a los 15 minutos de generado, y se invalida después de una cantidad
  máxima de intentos incorrectos (a definir el número exacto en la spec
  técnica junto con el resto de los parámetros de seguridad). Pedir un código
  nuevo invalida el anterior en la práctica.
- **Mismas reglas de contraseña que el registro**: mínimo 8 caracteres, con
  letras y números.
- **No cambia el modelo de autenticación existente más allá de esto**: esta
  spec no agrega una pantalla de "vincular cuenta" manual ni permite mover
  una cuenta Google a un email distinto — sigue siendo, para una misma
  `Person`, sumar el método que le faltaba (contraseña), no fusionar cuentas
  de personas distintas.

## Criterios de aceptación

- Dado un email que tiene una cuenta LOCAL (con o sin Google vinculado),
  cuando pide el código, entonces lo recibe por email real.
- Dado un email que tiene una cuenta que se registró solo con Google (sin
  contraseña), cuando pide el código y lo usa para setear una contraseña,
  entonces a partir de ese momento puede entrar tanto con Google como con
  usuario/contraseña.
- Dado un email que NO tiene ninguna cuenta, cuando pide el código, entonces
  ve el mismo mensaje de éxito genérico que en los casos anteriores, y no se
  envía ningún email.
- Dado un código válido y sin usar, cuando la persona lo ingresa junto con
  una contraseña nueva que cumple la política, entonces puede loguearse con
  esa contraseña nueva inmediatamente.
- Dado un código ya usado, cuando alguien intenta reusarlo, entonces ve un
  mensaje de "código vencido o inválido" y no puede resetear la contraseña
  con él.
- Dado un código vencido (pasaron más de 15 minutos), cuando la persona
  intenta usarlo, entonces ve el mismo mensaje de "código vencido o
  inválido" con la opción de pedir uno nuevo.
- Dado un código incorrecto ingresado repetidamente, cuando se supera el
  máximo de intentos, entonces ese código queda invalidado aunque todavía no
  haya vencido por tiempo, y la persona tiene que pedir uno nuevo.
- Dada una contraseña nueva que no cumple la política (corta, sin dígitos),
  cuando la persona intenta guardarla, entonces ve el error de validación
  antes de gastar el código (no se consume el código con un intento
  inválido de contraseña).

## Fuera de alcance

- **Recuperación por SMS.** Se evaluó y se descarta: no hay ningún proveedor
  de SMS gratuito viable a escala (Twilio/AWS SNS/Vonage cobran por mensaje,
  ~USD 0.03-0.05 cada uno en Argentina), y agregar un segundo canal antes de
  tener el primero (email) andando es prematuro. El campo `Person.phoneNumber`
  ya existe en el modelo, no habría que migrar nada para habilitarlo más
  adelante si se pide explícitamente.
- **Login por DNI o email** (hoy el campo de Login dice "DNI o email" pero
  solo busca por `username` literal — hallazgo documentado en
  `Fase 3 - Registro y mejoras de UX del login/Notas...`, ítem 3). Es una
  discrepancia real pero de otra pantalla/flujo, no se resuelve acá.
- **Vincular la cuenta de una persona con el email/cuenta de otra persona
  distinta.** Este flujo solo le agrega un método de acceso a la MISMA
  `Person` dueña del email — no es una forma de fusionar dos cuentas
  distintas ni de mover un email de una persona a otra.

## Preguntas abiertas

Ninguna — el diseño (código OTP en vez de link, recuperación universal para
cualquier método de alta, envío real vía Brevo) quedó confirmado con el
usuario. Los parámetros numéricos exactos (largo del código, minutos de
vencimiento, máximo de intentos) se fijan en la spec técnica.
