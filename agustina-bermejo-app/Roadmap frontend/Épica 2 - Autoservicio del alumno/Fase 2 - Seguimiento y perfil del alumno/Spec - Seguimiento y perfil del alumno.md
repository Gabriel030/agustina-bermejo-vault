---
proyecto: agustina-bermejo-app
tipo: spec técnica
estado: para implementar
rama base: la que integre la Fase 1 de esta épica (Núcleo académico del alumno)
---

# Spec — Seguimiento y perfil del alumno

**Este documento es solo diseño.** Cablea las 4 pantallas restantes del rol Alumno de [[Diseño UI - Vidrio Líquido]]: seguimiento detallado del progreso académico y configuración de cuenta. Asume que la [[Spec - Núcleo académico del alumno]] (Fase 1 de esta épica) ya está mergeada — en particular, que la navegación desde **Detalle de materia** ya existe, porque **Asistencia** y **Notas** son su continuación natural.

## Gap de backend menor

**Falta un endpoint agregado de notas por alumno.** Hoy `GET /me/section-enrollments/{id}/grade-items` (`MeAcademicRecordController.java:51`) da las notas de UNA comisión — para el historial completo (**Alumno · Notas**, pantalla 2 abajo) hay que iterar todas las `SubjectSectionEnrollment` del alumno y pegarle a este endpoint una vez por cada una. Es viable hacerlo así en el frontend (N llamadas en paralelo con `Promise.all`) sin backend nuevo. **Decisión para esta fase: implementar con `Promise.all` en el frontend primero (sin tocar backend); si en QA se nota lento, se abre una spec de backend chica para el endpoint agregado.** No bloquea el arranque de esta fase.

## Pantallas

### 1. Alumno · Asistencia
Mockup: [[Alumno · Asistencia]].
- **Datos**: `GET /me/section-enrollments` (para la lista de materias, columna izquierda) + `GET /me/section-enrollments/{id}/attendance` (`MeAcademicRecordController.java:45`, detalle clase por clase de la materia seleccionada, columna derecha).
- **Fuera de esta fase**: el botón "Justificar" en una fila Ausente — hoy `RF-PR-08` asigna esa acción solo a Preceptor, no hay endpoint de autoservicio para que el Alumno justifique su propia ausencia. **Se oculta el botón en esta fase** (no se muestra deshabilitado ni con placeholder, directamente no se renderiza) hasta que haya una decisión de producto — el mockup lo incluye como exploración, no como requisito confirmado.
- **Criterios de aceptación**: el % de asistencia por materia coincide con el que devuelve el backend (no se recalcula client-side). Seleccionar una materia distinta en la columna izquierda actualiza la columna derecha sin recargar la página completa.

### 2. Alumno · Notas (historial completo)
Mockup: [[Alumno · Notas (historial completo)]].
- **Datos**: `GET /me/section-enrollments` + `GET /me/section-enrollments/{id}/grade-items` por cada una, vía `Promise.all` (ver gap de backend arriba).
- **Criterios de aceptación**: los chips de filtro (Todas/Aprobadas/En curso/Regulares) filtran sobre los datos ya cargados (sin refetch por cada click de filtro). El promedio general se calcula client-side solo sobre notas numéricas válidas (excluir materias sin nota todavía) — documentar la fórmula exacta usada (promedio simple de finales aprobados, o de todas las notas — a definir junto con quien lo implemente si el mockup no lo deja 100% explícito).

### 3. Alumno · Mesas de examen
Mockup: [[Alumno · Mesas de examen]].
- **Datos tab "Rendir"**: necesita el listado de materias `REGULAR` del alumno de **cualquier período pasado** (no solo el actual) — verificar si `GET /me/section-enrollments` ya trae ese historial completo o si filtra por período activo; si filtra, hace falta un parámetro o un endpoint separado.
- **Acción**: `POST /me/exam-board-registrations` (`MeExamBoardRegistrationController.java:43`) e inscripción baja con `POST /me/exam-board-registrations/{id}/withdraw` (línea 55).
- **Fuera de esta fase**: tab "Calendario" (listado de `ExamBoard` por materia/alumno) — no existe endpoint hoy, se documenta como gap chico de backend a resolver antes de esa tab específica, el resto de la pantalla (tabs Rendir/Mis inscripciones) no depende de él.
- **Criterios de aceptación**: una materia con intentos agotados (`intentos usados == máximo`) muestra el botón "Inscribirme" deshabilitado con el motivo, no oculto.

### 4. Alumno · Opciones
Mockup: [[Alumno · Opciones]].
- **Datos**: `GET /me` (datos de solo lectura + editables), `PUT /me` (`PersonController.java:22`, guarda datos de contacto editables).
- **Cambiar contraseña**: verificar si hay un endpoint dedicado bajo `/me` o si reusa `POST /auth/reset-password` (que hoy es para el flujo de "olvidé mi contraseña", con token — puede no aplicar directo a "cambiar sabiendo la actual"). **Si no existe un endpoint de "cambiar contraseña estando logueado", es un gap de backend a documentar y resolver antes de esta sub-sección.**
- **Fuera de esta fase**: foto de perfil (necesita upload de archivo — endpoint no verificado, tratar como gap si no existe `POST /me/photo` o similar) y matriz de notificaciones por canal (WhatsApp es integración nueva completa, ver **[[Spec - Notificaciones por WhatsApp]]** en la Épica 5; Email/En la app podrían guardarse como preferencia simple si existe el campo — verificar modelo de `Person` antes de asumir). Documentar cada gap encontrado en vez de mockear guardado que no persiste realmente.
- **Criterios de aceptación**: los campos de solo lectura (legajo, DNI, fecha de nacimiento — los que correspondan según lo que devuelva `GET /me`) nunca son editables ni se envían en el `PUT /me`, aunque el usuario los vea en pantalla.

## Verificación (cuando se implemente)

- Cada pantalla probada con al menos: un alumno con datos completos, un alumno con datos mínimos/vacíos, y un caso de error de red (mensaje visible, no pantalla en blanco).
- Ningún endpoint de otro alumno es alcanzable — todas las llamadas usan `/me/...`.
- Navegación sin modales en las 4 pantallas (salvo la confirmación puntual de cambios sensibles, como cambiar contraseña, que puede usar el `Dialog` de la fundación técnica).
