# Legajo del personal — Ángulo B (producto → backend)

Base: `origin/develop`. Contexto de producto: Épica 25.D (features para academia).

## Qué muestra hoy la pantalla (LegajoPersonal.jsx)
Datos personales (nombre, DNI, usuario, email, teléfono), domicilio, estado Activo/Inactivo, acciones (editar, baja, reactivar, reset de contraseña) y una sección "Comisiones" con el texto "Disponible en la Épica 10" (placeholder). Todo se alimenta de `GET /staff/{id}` (`StaffRecordResponse`: datos básicos, rol, estado, domicilio).

## Qué soporta el backend (verificado)
- Asignación docente–comisión: `course_section_instructor` / `subject_section_instructor`; `GET /course-sections/{id}/instructors`, `GET /instructors`, `GET /me/teaching-sections` (solo del docente logueado, no por id).
- Clases dictadas/canceladas: `ClassSession` + cancelación; asistencia de alumnos (history, absence-report, export) por comisión.
- Persona: `file` (nro de legajo, V57), sexo, nacionalidad, `grantSystemAccess`, `authProvider`, `failedLoginAttempts`, `lockedUntil`, `emailVerified`, `avatarPath` — existen en `Person` pero `StaffRecordResponse` no los expone.
- NO existe: documentación/vencimientos del personal (solo `StudentDocument`), auditoría/historial de cambios del personal, último acceso, asistencia/puntualidad del docente, fecha de ingreso/contrato/carga horaria contratada, contacto de emergencia, evaluaciones de desempeño. Horarios por comisión: no verificado.

## Mejoras priorizadas
| # | Mejora | Valor | Backend | Esfuerzo | Dependencias |
|---|---|---|---|---|---|
| 1 | Pestaña **Comisiones y carga horaria** (comisiones asignadas, materia, ciclo, alumnos inscriptos, horas semanales) reemplazando el placeholder | Alto: es la pregunta #1 del director sobre un docente | Parcial: existen asignaciones; falta endpoint `GET /staff/{id}/teaching-sections` (hoy solo `/me/...`) | M | Endpoint nuevo con permisos de dirección; horarios si se quiere sumar horas |
| 2 | **Estado y accesos**: nº de legajo, acceso al sistema, método de login, email verificado, cuenta bloqueada (+ desbloquear), último ingreso | Alto: soporte diario ("no puede entrar") | Mayormente listo (campos en `Person`); falta exponerlos en `StaffRecordResponse`; último ingreso no existe | S (sin último ingreso) / M (con) | Columna `last_login_at` si se quiere |
| 3 | **Historial de cambios** del legajo (quién cambió email/teléfono/estado/baja y cuándo) | Alto: trazabilidad y reclamos | Falta: no hay auditoría de personal | M-L | Tabla de eventos + Épica 24 (seguridad) |
| 4 | **Documentación y vencimientos** (título, antecedentes, psicofísico, contrato; alertas de vencimiento) | Alto en institutos formales | Falta (solo hay documentos de alumno; reutilizable el patrón) | L | Almacenamiento de archivos, recordatorios (notificaciones/outbox) |
| 5 | **Asistencia/puntualidad del docente** (clases dictadas vs. canceladas/reemplazadas) | Medio-alto | Parcial: `ClassSession` con cancelación; no registra quién dictó ni llegada | M-L | Definir regla de negocio con Gabriel |
| 6 | **Contacto ampliado** (contacto de emergencia, WhatsApp, acciones rápidas mailto/tel) | Medio | Falta emergencia; el resto es solo UI | S | — |
| 7 | **Evaluación/desempeño** (encuestas de alumnos, observaciones de dirección) | Medio | Falta | L | Épica 25.D (encuestas) |
| 8 | Datos laborales (fecha de ingreso, tipo de contratación, horas contratadas) | Medio | Falta | M | Prerrequisito de 1 (comparar horas asignadas vs. contratadas) |

## Orden sugerido
2 (rápido, casi todo ya en backend) → 1 → 3 → 8 → 4 → 5 → 6 → 7.
