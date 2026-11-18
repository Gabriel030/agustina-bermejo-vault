---
proyecto: agustina-bermejo-app
tipo: spec funcional
estado: para implementar
---

# Spec funcional — Frontend, registro y catálogo de autoservicio

Ver [[Spec técnica - Frontend, registro y catálogo de autoservicio]] para el
cómo, y [[Spec funcional - Backend, registro independiente y solicitud de alta]]
para las reglas de negocio completas (no se repiten acá).

## Qué resuelve y para quién

La contraparte visual de la Fase 1: las pantallas que le permiten a una
persona sin cuenta registrarse sola, elegir qué estudiar, y hacer seguimiento
de su propia solicitud sin tener que llamar a Secretaría.

## Flujos de usuario

1. **Registrarse** — pantalla nueva, distinta de "Ingresar" (pedido explícito
   del usuario), accesible desde Login. Formulario con los datos básicos +
   elección de usuario/contraseña. Al confirmar, entra directo al sistema
   (no vuelve a Login a loguearse de nuevo).
2. **Catálogo** — primera pantalla que ve alguien recién registrado sin
   ninguna carrera/curso: lista de carreras y cursos disponibles, cada uno
   con la info mínima para decidir (nombre, modalidad, duración/carga
   horaria si aplica). Acción: "Solicitar alta" (carrera) o "Inscribirme"
   (curso).
3. **Mi solicitud** — al solicitar una carrera, pantalla de detalle con
   upload de los 3 documentos y el estado actual. Mismo patrón de
   visualización-primero-edición-en-flow-aparte que ya usamos en el resto
   del sistema (ver Documento maestro — no hay edición inline).
4. **Mis solicitudes (bandeja)** — lista de todas las solicitudes propias
   con su estado, accesible en cualquier momento (no solo la primera vez).
   Mismo patrón visual que la bandeja de ciclos de Oferta Académica.
5. **Inscripción a curso** — confirmación simple (curso + horario si aplica),
   sin paso de documentación ni espera.

## Criterios de aceptación

- Desde Login, hay un link/botón "Registrarme" claramente distinto del botón
  "Ingresar" — nunca se confunden ni comparten formulario.
- Al registrarme, quedo logueado y veo el catálogo, no una pantalla de éxito
  genérica ni tengo que volver a loguearme.
- El catálogo muestra carreras y cursos reales (del backend, no mockeados) y
  cada ítem lleva a su flujo correspondiente (solicitar vs. inscribirme).
- Puedo subir cada uno de los 3 documentos por separado, y ver cuáles ya
  subí y cuáles faltan.
- Mi bandeja de solicitudes refleja el estado real en todo momento (recargo
  la página y sigue correcto — no es un estado que solo vive en memoria del
  cliente).
- Una solicitud rechazada muestra el motivo, y desde ahí puedo iniciar una
  solicitud nueva a la misma u otra carrera.
- Inscribirme a un curso con cupo lleno muestra el error de forma clara, sin
  romper la pantalla ni dejarla en un estado ambiguo.

## Fuera de alcance

- Cualquier pantalla de negocio del alumno ya matriculado (materias, notas,
  asistencia) — eso es la Épica 2, no se toca ni se duplica acá.
- Diseño de mockup del catálogo si no llegó a hacerse en Obsidian antes de
  implementar esta fase — bloquea el arranque de esta fase específica hasta
  tenerlo (ver spec técnica).

## Preguntas abiertas

- ¿El catálogo es público (se puede ver sin loguearse, como landing de
  marketing) o solo visible una vez logueado? No se definió explícitamente —
  la spec técnica asume "solo logueado" por ahora, confirmar antes de
  implementar si se quiere también una versión pública.
