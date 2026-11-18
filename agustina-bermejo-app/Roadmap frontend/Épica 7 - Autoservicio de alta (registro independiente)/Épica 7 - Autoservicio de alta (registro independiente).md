---
proyecto: agustina-bermejo-app
tipo: índice de épica
estado: en curso (75 % sin verificar, relevado el 14-nov-2026; ver Tablero de control)
---

# Épica 7 — Autoservicio de alta (registro independiente)

Reemplaza al item 1 de [[Notas - Registro y mejoras de UX del login]] (Épica 1
Fase 3) — creció más de lo que entra en una nota de UX del login, así que pasa
a ser su propia épica. Los otros dos items de esa nota (ojito de contraseña,
hallazgo de DNI/email) ya están resueltos.

## Estado de QA (backfill)

| Fecha | Karate | Bruno | Estado | PR |
|---|---|---|---|---|
| 2026-08-27/28 | ✅ completo | ✅ completo | ✅ **Completo** | [PR #23](https://github.com/Gabriel030/agustina-bermejo-app/pull/23) |

El backfill sistemático de QA (ver `qa/bruno/BACKFILL.md`, sección "Auth
+ Autoservicio (Épica 7)") cubre los 7 controllers de este dominio:
`AuthController`, `InstitutionController`,
`ProgramEnrollmentApplicationController` (incluye `agregarDocumento`/
`rechazar`/`listarPendientes`), `MeEnrollmentController` (incluye
`program-enrollments` GET/progreso y el ciclo completo de
`section-enrollments`), `ProgramController`/`CourseController` (editar/
activar/desactivar/listar filtrado), `TermController` (incluye el
override manual de ventana de inscripción). Sin gaps ni deuda técnica
nueva encontrada en esta ronda — el único hallazgo de diseño relevante
(`GET /institutions` público a propósito) ya estaba documentado en
`SecurityConfig.java`, no es una inconsistencia.

## Lo que pidió el usuario (2026-08-27, resumen fiel de la conversación)

- El sistema va a vender cursos online, así que una persona tiene que poder
  **crearse su propia cuenta de manera independiente**, sin que un
  Administrativo la dé de alta a mano.
- Una vez con cuenta, esa persona puede **solicitar el alta en una carrera** —
  eso dispara un flujo de suscripción que se aprueba **después de revisar
  documentación** (no es automático).
- Para **cursos** (no carreras), mientras haya **cupo**, la inscripción **no**
  necesita aprobación — es directa.
- El usuario quiere que esto siga el mismo patrón de flow que ya usamos en
  Oferta Académica: una pantalla que muestra las solicitudes propias según
  estado (pendiente/aprobada/rechazada), y una vez aprobada la persona ve más
  información relacionada a la carrera.
- **Las dos vías tienen que convivir**: alguien se registra solo desde la web,
  Y TAMBIÉN un Administrativo puede seguir dando de alta a una persona a mano
  (caso: alguien fue presencial a Secretaría) generándole usuario/contraseña
  provisoria — este segundo camino **ya existe** (`PersonFactory` +
  `AuthService.requestPasswordReset`, ver [[Spec - Fundación técnica y login local]]),
  no se toca.

## Contexto verificado — qué ya existe y cuánto sirve

Grep real contra el código (no asumido):

- **El flujo de prospecto (`ProspectController`/`ProspectService`) ya cubre
  casi exactamente "solicitar alta con revisión de documentación"** para
  convertirse en `Student`: `POST /prospects` (público) crea un `Person` +
  `Student(onboardingStatus=PROSPECTO)`, sin credenciales todavía. Staff sube
  documentos (`StudentDocument`, tipos `DNI`/`ANALITICO_SECUNDARIO`/`FOTO`) y
  confirma (`POST /prospects/{id}/confirm`) → ahí recién se setea
  `username=dni`, se agrega el rol `ALUMNO`, y se dispara
  `requestPasswordReset` (email con el link para elegir contraseña).
- **Gap real #1**: hoy `CreateProspectRequest` no captura **qué carrera**
  quiere el prospecto (solo `institutionId`) — hay que sumar `programId` (o
  diseñar cómo se relaciona con `Program`).
- **Gap real #2, el más importante**: hoy el prospecto **no puede loguearse ni
  ver nada de su propio estado** hasta que staff lo confirma — no tiene
  usuario/contraseña hasta ese momento. Esto contradice directamente lo que
  pide el usuario (una pantalla de "mis solicitudes por estado" que la propia
  persona pueda ver apenas se registra). Hay que decidir en qué momento la
  persona obtiene credenciales: ¿al registrarse (antes de cualquier revisión),
  o recién cuando se aprueba algo?
- **Gap real #3**: `ProgramEnrollmentStatus` (`ENROLLED, PAUSED, COMPLETED,
  WITHDRAWN`) **no tiene ningún estado de "pendiente de aprobación"** — hoy
  matricular a alguien en una carrera es siempre directo
  (`ProgramEnrollmentService.matricular`, staff-driven). No existe el
  concepto de "solicitud de alta en carrera todavía no aprobada" en el modelo
  de dominio actual.
- `DirectorApprovalRequest` (el mecanismo de aprobación ya existente en el
  sistema) **no sirve tal cual** para esto — su FK a `programEnrollment` es
  obligatoria (`nullable=false`), está pensado para excepciones sobre una
  matrícula que **ya existe**, no para una solicitud de alta que todavía no
  generó ningún `ProgramEnrollment`. Sí es un precedente útil de patrón
  (estado + quién decide + cuándo), pero la entidad en sí no se reutiliza.
- **Lo que sí resuelve exactamente lo pedido, sin cambios**: la inscripción a
  **cursos** con cupo ya es autoservicio-compatible —
  `CourseEnrollmentService.matricular` ya tiene el chequeo de capacidad
  concurrency-safe, y el patrón de autoservicio bajo `/me/...` ya existe en el
  código (`MeEnrollmentController` expone `POST /me/section-enrollments` para
  que un Alumno ya logueado se inscriba solo). Extender ese mismo patrón a
  cursos es una extensión chica, no una feature nueva.

## Decisiones tomadas (confirmadas con el usuario, 2026-08-27)

1. **Credenciales inmediatas al registrarse.** La persona elige usuario/
   contraseña en el momento del registro, antes de subir ningún documento —
   puede loguearse ya mismo. A diferencia del Prospect actual (sin
   credenciales hasta que staff confirma).
2. **Documentación: la misma terna que ya usa Prospect** — DNI, analítico de
   secundario, foto (`StudentDocument`/`DocumentType`, sin tipos nuevos).
3. **Aprobador de la solicitud de carrera: Preceptor o Administrativo** —
   mismo rol que hoy confirma prospectos (`ProspectService.confirmarAlta`),
   no se suma un nivel de aprobación nuevo ni pasa a ser el Director.
4. **Pantalla inicial (sin nada aprobado todavía): catálogo de carreras y
   cursos para elegir**, además de la bandeja de solicitudes propias — no la
   opción mínima. Implica una pantalla de catálogo público/autenticado
   (listado de `Program`/`Course` disponibles) como parte del alcance de
   frontend.

## Diseño técnico (confirmado, listo para las specs de fase)

1. **Registro independiente = endpoint público nuevo** (`POST
   /auth/register`) que crea un `Person` con usuario/contraseña elegidos por
   la persona en el momento — no reusa `PersonFactory.crearPersonBase` tal
   cual (que deja username/password en null a propósito para el flujo de
   staff), es un camino de creación distinto con el mismo resultado de
   entidad. Rol: ninguno hasta la primera solicitud aprobada — el frontend
   decide qué mostrar por `roles.length === 0`, no hace falta un rol
   "placeholder".
2. **Solicitar alta en una carrera = entidad nueva `ProgramEnrollmentApplication`**
   (renombrada en la implementación real — evita colisión con el DTO ya
   existente `CreateProgramEnrollmentRequest`, ver nota de implementación en
   la spec técnica)
   (`PENDING`, `APPROVED`, `REJECTED`) — al aprobarse crea recién ahí el
   `ProgramEnrollment` real (`ENROLLED`). Mismo patrón táctico que ya usa el
   proyecto (Prospect como paso previo a Student), aplicado un nivel más
   arriba. Reutiliza `StudentDocument`/`FileStorageService` para los 3
   documentos, y el mismo criterio de aprobador que `ProspectService`
   (Preceptor/Administrativo).
3. **Inscripción a un curso con cupo = extender el patrón `/me/...`
   existente**, sin aprobación — mismo `CourseEnrollmentService.matricular`
   (chequeo de capacidad concurrency-safe ya construido), solo expuesto para
   que el propio Alumno lo dispare (hoy es staff-only).
4. **Pantallas nuevas de frontend**: catálogo de carreras/cursos (público o
   recién-logueado-sin-nada), bandeja de "mis solicitudes" por estado (mismo
   patrón visual que la bandeja de ciclos de Oferta Académica, Épica 4), y
   detalle de solicitud con upload de los 3 documentos.

## Fases de esta épica

1. ✅ **[[Spec funcional - Backend, registro independiente y solicitud de alta]]** /
   **[[Spec técnica - Backend, registro independiente y solicitud de alta]]** —
   `POST /auth/register`, entidad `ProgramEnrollmentApplication` + aprobación,
   extensión de `/me/...` para inscripción a cursos. **Implementada** (rama
   `feature/registro-independiente`, 184 tests en verde — ver nota de
   implementación en la spec técnica para las diferencias reales contra lo
   diseñado).
2. ✅ **[[Spec funcional - Frontend, registro y catálogo de autoservicio]]** /
   **[[Spec técnica - Frontend, registro y catálogo de autoservicio]]** —
   pantalla de Registrarse, catálogo de carreras/cursos, bandeja de mis
   solicitudes, detalle con upload de documentos. **Implementada**
   (2026-08-28, [PR #24](https://github.com/Gabriel030/agustina-bermejo-app/pull/24))
   — verificado de punta a punta contra el backend real (registro →
   catálogo → solicitar alta → ver PENDING en la bandeja → subir
   documento). Ver nota de implementación en la spec técnica.
3. 🔲 **[[Spec funcional - Detalle de carrera-curso e inscripción con pago]]** /
   **[[Spec técnica - Detalle de carrera-curso e inscripción con pago]]** —
   feedback directo del usuario tras ver la Fase 2 funcionando (2026-08-28):
   reemplaza el flujo directo de card→acción por card→detalle
   (video/plan de estudio/temario)→wizard de "Inscribirme" con documentación
   (carrera) y pago (ambos). Catálogo pasa a 3 tabs (Cursos/Carreras/Mis
   solicitudes) con buscador y paginador. **Bloqueada** por 4 preguntas de
   negocio abiertas — la más importante: qué pasa con una inscripción a curso
   ya otorgada si el comprobante de pago se rechaza después.

## Próximos pasos

Fases 1 y 2 implementadas. La Fase 3 está especificada pero bloqueada por
preguntas de negocio (ver spec funcional) — no arrancar la implementación
hasta resolverlas con el usuario. El gap real encontrado en Fase 2 (falta de
`GET` para listar documentos ya subidos) queda en [[Deuda técnica y gaps de
QA]], entrada 9.
