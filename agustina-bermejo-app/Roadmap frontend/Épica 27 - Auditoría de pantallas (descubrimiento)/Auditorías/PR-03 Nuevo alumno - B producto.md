# PR-03 Nuevo alumno - Ángulo B (producto → backend)

Base: `origin/develop` (fetch del 4-nov). Pantalla: `frontend/src/features/identity/pages/NuevoAlumno.jsx` (ruta `/{rol}/alumnos/nuevo`, roles preceptor y administrativo; director redirige a no-autorizado, `routes.jsx:26-27`). Rol: preceptor / administrativo dando de alta un alumno en mostrador.

## Qué hace hoy
- Wizard de 4 pasos (`NuevoAlumno.jsx:18-23`): datos básicos, documentos, confirmación (documento y domicilio), resumen.
- Paso 1 crea un prospecto: `POST /prospects` (`useProspectos.js:11-22`; toma `institutions[0]` como institución, `:14-15`). Paso 2 sube 3 documentos obligatorios (`TIPOS_REQUERIDOS`, `NuevoAlumno.jsx:44`). Paso 3 guarda borrador `PUT /prospects/{id}` y confirma `POST /prospects/{id}/confirm`; el backend asigna username = documento, rol alumno, estado CONFIRMADO y dispara el mail de "elegí tu contraseña" (`ProspectService.java:108-117`, `StudentOnboarding.java:72-98`).
- Después del alta la única acción es "Volver al padrón" (`NuevoAlumno.jsx:225-227`). No se pide carrera, cohorte ni modalidad; la inscripción a carrera es otro flujo (`POST /students/{id}/program-enrollments`, `ProgramEnrollmentController.java:42-44`).

## Qué esperaría el rol (contraste con 25.D: importación masiva, constancias, portal de familias, comunicación)
Resolver en una sola visita: no duplicar alumnos, dejar la ficha completa, inscribirlo a la carrera, entregarle comprobante y poder retomar si falta un papel. Hoy se resuelve la parte mínima.

## Lista priorizada
| # | Qué | Archivo:línea | Valor | Backend | Esfuerzo | Riesgo | Dependencias |
|---|---|---|---|---|---|---|---|
| 1 | Detección de duplicados antes de crear: al tipear email y documento avisar "ya existe X, abrir legajo" en vez de fallar recién al confirmar | `NuevoAlumno.jsx:46-57` (409 por email en paso 1, `DNI_ALREADY_EXISTS` recién en paso 3); `StudentOnboarding.java:104-111` | Muy alto: hoy el staff sube 3 archivos y completa el domicilio para enterarse al final de que el alumno existía (otro prospecto, ex alumno dado de baja) | Parcial: unicidad real por constraint (`Person.java:42,46-50`); falta un endpoint de consulta (`GET /students?search=` existe, `StudentController.java:48-50`, sirve para nombre/email; falta chequeo por tipo+número de documento) | S-M | Bajo; no revelar datos más allá del rol (ya es staff) | Ninguna |
| 2 | Retomar prospectos incompletos: el padrón ya lista "Prospectos" (`PadronAlumnos.jsx:15`) pero no hay forma de continuar el wizard con ese `studentId`, y `useDocumentosProspecto` (`useProspectos.js:37-43`) y `useProspectosList` no se usan en ninguna pantalla | `NuevoAlumno.jsx:69` (`studentId` solo en estado local); `ProspectController.java:53-64` | Alto: si se cierra la pestaña o falta el analítico queda un prospecto huérfano que nadie puede completar desde la UI | Listo: `GET /prospects/{id}/documents`, `PUT` borrador y `POST confirm` aceptan un id existente. Falta `GET /prospects/{id}` para precargar datos (no existe en `ProspectController`) | M | Bajo | Ítem 3 |
| 3 | Permitir confirmar con documentos faltantes (marcar "pendiente de analítico") con lista de pendientes, en lugar de bloquear todo el alta | `NuevoAlumno.jsx:105-112`; `DocumentType.java` (3 tipos fijos) | Alto: en la práctica el analítico suele llegar días después; hoy se bloquea o se sube basura para pasar | Falta: el backend no valida documentos al confirmar (solo el front los exige), y no existe estado "documentación pendiente" ni recordatorio | M | Medio: define qué es regla de negocio (decisión de Gabriel) y quién ve pendientes | Decisión de producto |
| 4 | Inscribir a carrera en el mismo acto (elegir carrera/ciclo y modalidad de cursada en un paso opcional posterior al alta) | `NuevoAlumno.jsx:211` (resumen sin acción siguiente); `ProgramEnrollmentController.java:42-44` | Alto: hoy alta y matrícula son dos viajes (padrón → legajo → matricular); es el motivo de la visita | Listo: endpoint de matrícula con roles correctos; hay `EnrollmentPicker.jsx`. La modalidad (Épica 4, Modalidad de cursada) condiciona qué comisiones/horarios aplican; billing pausado: no ofrecer plan de pago | M | Medio: la matrícula puede generar cargos si facturación se activa | Épica 4 (modalidad), facturación pausada: dejar sin plan de pago |
| 5 | Pantalla final con acciones: "Ir al legajo", "Inscribir a carrera", "Alta de otro alumno", "Reenviar mail de acceso" | `NuevoAlumno.jsx:224-228`; `useReenviarVerificacion` sin uso (`useProspectos.js:66-71`) | Medio-alto: hoy termina en un callejón | Parcial: `POST /prospects/{id}/send-verification` existe, pero el mail post-confirmación es el de reset de clave (`ProspectService.java:114`); no hay endpoint "reenviar acceso" para un alumno ya confirmado (verificar si `ResetPasswordModal`/forgot-password cubre) | S | Bajo | Ítem 4 |
| 6 | Ver el documento subido (previsualizar/descargar) y reemplazar/borrar uno equivocado | `DocumentosStep.jsx` (solo marca "subido"); `StudentDocumentResponse` = `{id, type, uploadedAt}` | Medio-alto: sin visor el staff no puede chequear legibilidad (foto del DNI movida); reemplazar sí se puede reenviando (`ProspectService.java:86-89`) | Falta: no hay endpoint de descarga de documentos de alumno (`readBytes` se usa para avatar, comprobantes, adjuntos de asistencia, no para `StudentDocument`) | M | Medio-alto: dato sensible (DNI); autorizar por rol, auditar accesos, `Content-Disposition` seguro | Ninguna |
| 7 | Datos que un alta educativa suele pedir y hoy no existen: fecha de nacimiento, sexo/género, nacionalidad, tutor/responsable si es menor, contacto de emergencia | `Person.java:39,57` tiene `sex` y `nationality` pero ni el DTO ni el wizard los usan; sin fecha de nacimiento ni tutor en `Person`/`Student` | Alto (certificados, constancias de alumno regular de Épica 23, edad mínima, menores) | Falta (fecha de nacimiento, tutor); Parcial (sex, nationality) | L | Medio-alto: datos personales, ley 25.326; migración Flyway | Decisión de Gabriel: ¿se admiten menores? |
| 8 | Importación masiva de alumnos (CSV/Excel) con previsualización de errores y duplicados | No existe ruta ni endpoint (25.D1 la lista) | Alto para institutos que migran de planillas; no es la pantalla actual pero es su alternativa natural | Falta | L | Medio: duplicados, mails masivos de reset de clave (limitar ritmo de envío) | Ítems 1 y 7 |
| 9 | Validación y formato en vivo: teléfono, código postal, país por defecto Argentina, selector de provincia, autocompletado de ciudad | `DatosConfirmacionStep.jsx`, `NuevoAlumno.jsx:25-42`; el backend solo exige no vacío (`ConfirmProspectRequest.java:7-12`) | Medio | Listo (los campos existen) | S | Bajo | Ninguna |
| 10 | Tipos de archivo coherentes: el input acepta `.pdf,.jpg,.jpeg` (`DocumentosStep.jsx:61`) mientras el backend acepta también PNG (`FileStorageService.java:18-22`); límite 5 MB sin aviso (`application.properties:95`); `capture="environment"` fuerza cámara en móvil | `DocumentosStep.jsx:61-62` | Medio: error confuso al subir un PNG o archivo pesado | Listo | S | Bajo | Ninguna |
| 11 | Seguridad del alta anónima vs. de staff: `POST /prospects` es público (`SecurityConfig.java:91`) y sin límite visible; no hay registro de quién dio de alta a quién (sin auditoría en `ProspectService`) | `ProspectController.java:37-41`, `SecurityConfig.java:91` | Medio: trazabilidad del staff y spam de altas anónimas (cada una manda mail) | Parcial: auditoría genérica no vi en el módulo identity; limitador por IP existe para auth, verificar si cubre prospects | M | Medio | Épica 24 |
| 12 | Confirmar al alumno por canal propio: mail de bienvenida con datos de acceso (usuario = documento), enlace a la app, horario de atención; hoy solo llega el mail de reset | `ResumenStep.jsx:41-49`, `ProspectService.java:114` | Medio | Parcial (mail de reset ya sale; plantilla de bienvenida falta) | S-M | Bajo | 25.D comunicación |

## Modalidad de cursada y facturación
- El alta de persona no depende de la modalidad; sí el ítem 4 (matrícula) cuando se agregue. Facturación pausada: el alta actual no toca billing; no incluir plan de pagos ni becas en este flujo.

## Top 3 por valor
1. Detección temprana de duplicados (ítem 1).
2. Retomar prospectos incompletos y permitir documentación pendiente (ítems 2 y 3, juntos como "alta que no se pierde").
3. Alta + inscripción a carrera en el mismo acto y pantalla final con acciones (ítems 4 y 5).

## Huecos de backend (no existe)
- `GET /prospects/{id}` y chequeo de documento duplicado por tipo+número previo al alta.
- Estado "documentación pendiente" y validación de documentos al confirmar.
- Descarga/visor de `StudentDocument` para staff.
- Fecha de nacimiento, tutor y contacto de emergencia en el modelo.
- Importación masiva.

## No verificado
No se corrió la app ni los tests. Sin leer: `DatosConfirmacionStep.jsx` en detalle, `GlobalExceptionHandler` (mapeo exacto de códigos de error), `contracts/openapi.json`, ni si existe auditoría transversal que cubra `/prospects`. El comportamiento "mail de reset al confirmar" se infiere de `ProspectService.java:114`.

## Decisiones para Gabriel
- ¿Se admiten alumnos menores (tutor obligatorio)?
- ¿Se puede confirmar un alta sin analítico (documentación pendiente) o es requisito duro?
- ¿Alta e inscripción a carrera en un solo flujo, o se mantienen separadas?
