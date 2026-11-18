# Gestión de personal — Auditoría B (producto -> backend)

Base: `origin/develop`. Pantalla: `frontend/src/features/identity/pages/GestionPersonal.jsx` (+ `LegajoPersonal.jsx`). Roles: administrativo y director (`identity/routes.jsx:23`). Auditoría de solo lectura.

## Qué ofrece hoy
- Lista plana (apellido, nombre, email, DNI, rol), búsqueda por nombre/apellido/DNI, tabs Activos/Bajas, alta (modal), navegación al legajo.
- Legajo: datos personales + domicilio, editar (email, teléfono, domicilio), reset de contraseña, baja y reactivación.
- Backend `/staff` (`StaffController`): POST, PUT, GET lista (`role`, `status`, `search`), GET por id, withdraw, reactivate, reset-password. `StaffResponse` solo trae id, nombre, apellido, dni, username, email, teléfono, rol. La lista NO es paginada (`ListStaffService` hace `findAll(spec, Sort)`).
- Visibilidad por rol (`StaffRoleAssignmentPolicy`): administrativo ve/gestiona docente y preceptor; director ve además administrativo.

## Qué necesita quien usa la pantalla (tareas diarias) y estado del backend

| Necesidad | Backend hoy | Pantalla hoy |
|---|---|---|
| Ver de un vistazo quién da clase, en qué comisiones y cuántas | Existe el dato: `CourseSubjectSectionInstructor.findByInstructorId`, `SubjectSectionInstructor`, `SectionScheduleSlot` (día, hora, aula). Falta endpoint "asignaciones de un instructor" (solo hay `GET /course-sections/{id}/instructors` por sección y `GET /instructors` con id+nombre) | No muestra nada |
| Baja segura: avisar que el docente tiene comisiones activas/clases futuras y reasignar | `WithdrawStaffService` solo marca INACTIVE y revoca sesiones; no chequea asignaciones ni ofrece reemplazo | Modal de baja sin información de impacto |
| Filtrar por rol (docente/preceptor/administrativo) | Ya soportado (`role` param) | No hay filtro de rol en la UI |
| Cambiar rol de una persona (ej. preceptor -> docente) | Falta (`UpdateStaffRequest` no tiene rol) | No |
| Carga horaria semanal por docente (horas frente a alumnos) | Derivable de slots de las comisiones; sin endpoint | No |
| Disponibilidad del docente (franjas) y detección de choques al asignar | Hay `SectionScheduleConflictException` (choque de aula/sección); no hay modelo de disponibilidad de personas | No |
| Documentación del legajo (CV, título, contrato, alta AFIP, certificados) | Falta: no hay entidad ni almacenamiento para personal (solo adjuntos de justificación de asistencia y documentos de alumno V13) | No |
| Alertas (documentación por vencer, docente sin comisiones, comisión sin docente, cuentas que nunca activaron la contraseña) | Falta; hay notificaciones/outbox reutilizables | No |
| Estado de la cuenta (invitación pendiente / nunca ingresó / último acceso) | Hay `RefreshToken`/`PasswordResetToken`; no se expone "último acceso" ni "invitación pendiente" | No (solo texto "te enviamos un email" al alta) |
| Reenviar invitación | `reset-password` existe y sirve de reenvío, pero solo en el legajo | Oculto en el legajo |
| Historial/auditoría (quién dio de baja a quién, cuándo, motivo) | No hay auditoría de staff; solo `log.info` en `WithdrawStaffService` | No |
| Motivo y fecha de baja / baja programada | Falta (solo estado ACTIVE/INACTIVE) | No |
| Exportar listado (CSV/Excel) y alta masiva por importación | Falta para personal (hay `AttendanceExportService` como referencia) | No |
| Paginación/orden/columnas en listas grandes | Falta paginación; sorting fijo | Lista sin orden ni conteos |
| Suplencias / licencias | Falta (hay cancelación de `ClassSession`, sin concepto de suplente) | No |

## Lista priorizada de mejoras

| # | Mejora | Valor | Backend | Esfuerzo | Dependencias |
|---|---|---|---|---|---|
| 1 | Columna/resumen "Comisiones asignadas" (cantidad + chips) y detalle en el legajo (comisiones, días y horas, carga semanal) | Muy alto: es la razón de ser del personal docente; hoy la pantalla es una agenda de contactos | Falta endpoint `GET /staff/{id}/assignments` (datos ya existen) y un agregado en la lista | M | Ninguna; usar `findByInstructorId` y slots |
| 2 | Baja con análisis de impacto: al dar de baja mostrar comisiones/clases futuras afectadas y exigir motivo + fecha; opción de ir a reasignar | Muy alto: evita comisiones huérfanas sin docente | Falta chequeo en `WithdrawStaffService` y campos motivo/fecha | M | Mejora 1 (mismo endpoint de asignaciones); migración Flyway (verificar último número en develop/master) |
| 3 | Filtro por rol + contadores por tab/rol + orden por columna + paginación | Alto, barato: el backend ya filtra por rol | Rol listo; paginación falta (la lista hoy trae todo) | S (filtro/orden) + M (paginación) | Ninguna |
| 4 | Estado de la cuenta en la fila: "Invitación pendiente / Activa" y acción rápida "Reenviar invitación" en la fila | Alto: hoy no se sabe si el docente pudo entrar | Falta exponer estado de activación (token de reset/refresh); reenvío ya existe | S-M | Ninguna |
| 5 | Alertas del personal (docente sin comisiones, comisión sin docente, invitación sin activar > N días) como banner/tarjetas arriba de la lista | Alto: convierte la lista en herramienta de gestión | Falta; se puede calcular con datos existentes | M | Mejoras 1 y 4; notificaciones (outbox) opcional |
| 6 | Cambio de rol (preceptor <-> docente) desde el legajo | Medio | Falta (`UpdateStaffRequest` sin rol; hay que crear/retirar perfil Instructor, ver `StaffInstructorProfileCreator`) | M | Reglas de `StaffRoleAssignmentPolicy` |
| 7 | Exportar CSV y alta masiva por importación | Medio | Falta | M | Plantilla de importación y validación de duplicados (DNI/email) |
| 8 | Documentación del legajo (subir título, CV, contrato; vencimientos) | Medio-alto, pero grande | Falta entidad, almacenamiento y permisos | L | Decisión de almacenamiento (ya hay patrón de adjuntos en asistencia/alumno); aviso de vencimiento usa alertas (5) |
| 9 | Auditoría visible en el legajo ("Actividad": altas, ediciones, bajas, reseteos con quién y cuándo) | Medio | Falta | M | Mecanismo de auditoría transversal (no existe hoy) |
| 10 | Disponibilidad del docente y validación al asignar (choque de horarios del docente entre comisiones) | Medio-alto | Falta modelo de disponibilidad; choque de docente entre comisiones no verificado (solo hay choque de aula) | L | Mejora 1; ocurre en la pantalla de asignación de docentes, no en esta |
| 11 | Suplencias/licencias con reemplazo temporal | Medio | Falta | L | 1, 10 y calendario de clases (`ClassSession`) |

## Notas
- Verificado leyendo `StaffController`, `StaffResponse`, `StaffRecordResponse`, `UpdateStaffRequest`, `ListStaffService`, `WithdrawStaffService`, `InstructorController`, repositorios de instructores, `SectionScheduleSlot`. No se corrió la UI ni los tests.
- No verifiqué si el choque de horario de un mismo docente entre comisiones se valida en la asignación (solo vi `SectionScheduleConflictException`); confirmar antes de especificar la mejora 10.
- Las mejoras 1, 2, 4 y 5 comparten un único endpoint de "resumen de personal" y conviene especificarlas juntas como una rebanada vertical (valor por PR).
