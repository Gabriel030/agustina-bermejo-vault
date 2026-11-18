---
proyecto: agustina-bermejo-app
tipo: spec funcional
estado: para implementar
---

# Spec funcional — Registro independiente y solicitud de alta

Ver [[Spec técnica - Backend, registro independiente y solicitud de alta]]
para el cómo. Este documento es el qué y el para quién.

## Qué resuelve y para quién

Hoy, para que alguien tenga una cuenta en el sistema, un Administrativo tiene
que darla de alta a mano en Secretaría. Como la institución va a vender
cursos online, esto deja de alcanzar: una persona interesada tiene que poder
crearse su propia cuenta desde la web, sin depender de que alguien de
Secretaría la atienda.

Para: cualquier persona interesada en estudiar (una carrera) o tomar un curso
suelto, que hoy no tiene ningún vínculo con la institución.

## Flujos de usuario

### Flujo 1 — Registro independiente

1. La persona completa un formulario público con sus datos y elige
   usuario/contraseña.
2. Queda con una cuenta activa de inmediato — puede loguearse ya mismo.
3. Sin ninguna carrera ni curso todavía, ve un catálogo para elegir qué
   solicitar.

### Flujo 2 — Solicitar alta en una carrera

1. Desde el catálogo, elige una carrera y confirma la solicitud.
2. Sube su documentación (DNI, analítico de secundario, foto) — puede
   hacerlo en el momento o después, la solicitud queda en su bandeja como
   "pendiente" mientras tanto.
3. Un Preceptor o Administrativo revisa la documentación y aprueba o
   rechaza. La persona ve el cambio de estado en su propia bandeja de
   solicitudes.
4. Si se aprueba, la persona queda matriculada en la carrera y ve la
   información correspondiente (materias, comisiones, lo que ya existe hoy
   para un alumno matriculado).
5. Si se rechaza, ve el motivo en su bandeja y puede volver a intentarlo (una
   solicitud rechazada no bloquea una nueva).

### Flujo 3 — Inscribirse a un curso

1. Desde el catálogo, elige un curso.
2. Si hay cupo disponible, queda inscripto **de inmediato**, sin esperar
   ninguna aprobación.
3. Si no hay cupo, ve el error correspondiente (mismo comportamiento que ya
   existe hoy para inscripciones a curso con cupo lleno).

### Flujo 4 (ya existente, sin cambios) — Alta presencial por Secretaría

Un Administrativo sigue pudiendo dar de alta a alguien a mano (por ejemplo,
alguien que se acercó presencialmente) y generarle usuario/contraseña
provisoria — este camino no se modifica.

## Reglas de negocio

- Una persona no puede tener dos solicitudes **pendientes** a la misma
  carrera al mismo tiempo (sí puede reintentar después de un rechazo).
- La inscripción a un curso nunca requiere aprobación — solo depende de que
  haya cupo en el momento de inscribirse.
- Solo Preceptor o Administrativo pueden aprobar/rechazar una solicitud de
  carrera — mismo criterio que hoy confirma el alta de un alumno prospecto.
- Nadie ve ni puede accionar sobre una solicitud que no es propia (salvo
  Preceptor/Administrativo, que ven todas las pendientes de su institución
  para poder actuar).

## Criterios de aceptación

- Dado que no tengo cuenta, cuando completo el formulario de registro con
  datos válidos, entonces puedo loguearme inmediatamente con las
  credenciales que elegí.
- Dado que ya tengo cuenta pero ninguna carrera/curso, cuando entro al
  sistema, entonces veo un catálogo de carreras y cursos para elegir, no una
  pantalla vacía.
- Dado que solicité el alta en una carrera, cuando reviso mi bandeja de
  solicitudes, entonces veo el estado actual (pendiente/aprobada/rechazada)
  sin tener que preguntarle a nadie.
- Dado que un Preceptor aprueba mi solicitud, cuando vuelvo a entrar al
  sistema, entonces veo la información de mi carrera (materias, etc.) como
  cualquier alumno matriculado.
- Dado que me inscribo a un curso con cupo disponible, cuando confirmo,
  entonces quedo inscripto sin esperar ninguna aprobación.
- Dado que intento inscribirme a un curso sin cupo, cuando confirmo, entonces
  veo un error claro, no quedo inscripto.

## Fuera de alcance

- Verificación de email en el registro (nadie lo pidió, no se asume).
- Pago o facturación de la inscripción a un curso — se resuelve con lo que
  ya existe en la épica de Procesos administrativos y financieros, no se
  mezcla acá.
- Cambiar o eliminar el flujo de alta presencial existente — convive sin
  modificarse.

## Preguntas abiertas

- ¿Hace falta un listado de "solicitudes pendientes de mi institución" para
  que Preceptor/Administrativo las vea y actúe, o alcanza con que reciban
  una notificación y busquen por id? (La spec técnica asume que sí hace
  falta un listado — confirmar antes de dar la fase por cerrada.)
