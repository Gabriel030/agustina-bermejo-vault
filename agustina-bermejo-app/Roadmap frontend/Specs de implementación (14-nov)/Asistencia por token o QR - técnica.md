---
proyecto: agustina-bermejo-app
tipo: spec técnica
estado: borrador para revisión de Gabriel (14-nov-2026); depende de las respuestas de la funcional, no implementar todavía
fecha: 2026-11-14
---

# Asistencia por token / QR — spec técnica

Spec funcional: [[Asistencia por token o QR - funcional]]. Convenciones: `docs/context/backend.md`, `docs/context/modules.md`, `docs/context/frontend.md`, `docs/context/components.md`; identificadores en inglés, cero comentarios/javadoc (salvo `package-info.java`), textos al usuario en castellano.

> Rutas Java relativas a `backend/src/main/java/com/red_escuela/backend/`. Verificado leyendo un worktree limpio de `origin/develop` @ 536254ea0 (el checkout local de la sesión estaba 744 commits atrás).

## 1. Contexto verificado

| Hecho | Evidencia |
|---|---|
| `Attendance` referencia exactamente una inscripción (materia o curso), tiene `class_date`, `status`, y **`recorded_by_id` NOT NULL (un `Instructor`)** | `attendance/entity/Attendance.java:45`, validación en `@PrePersist/@PreUpdate` |
| Índices únicos `(enrollment, class_date)` para materia y curso: dos registros simultáneos para el mismo alumno y día no pueden coexistir | `db/migration/V19__evaluation_attendance_exam_boards.sql:49,51` |
| `Attendance.record(newStatus)` exige estado grabable por docente (PRESENT/ABSENT/LATE) y lanza `AttendanceAlreadyRecordedException` si ya había otro estado distinto | `Attendance.java:99-107`; `AttendanceStatus.requireRecordableByInstructor` |
| Corrección el mismo día solo si la registró el mismo docente; queda en `attendance_correction` | `attendance/policy/AttendanceSameDayCorrectionPolicy.java`, `specialist/SectionAttendanceRecorder.java:58-68`, migración `V178` |
| Carga: valida feriado, clase cancelada, que las inscripciones estén activas en la comisión; recorre y registra; hace `upsertHeld` de `ClassSession` | `specialist/SectionAttendanceLoader.java:63-80` |
| El caso de uso publica `AttendanceStatusChangedEvent` por cada fila (recalcula riesgo/regularidad aguas abajo) | `usecase/record/LoadProgramSectionAttendanceService.java:29` |
| `ClassSession` (comisión + fecha, `SCHEDULED/HELD/CANCELED`, `created_by_id`), `ClassSessionUpserter` crea/actualiza | `attendance/entity/ClassSession.java`, `specialist/ClassSessionUpserter.java` |
| `countsAsPresence`: PRESENT, LATE, JUSTIFIED; `countsAsAbsence`: ABSENT, JUSTIFICATION_PENDING | `attendance/entity/AttendanceStatus.java` |
| Endpoints actuales: `POST /program-sections/{id}/attendance`, `/course-sections/{id}/attendance`, roster, class-sessions, cancel (todos `hasRole('DOCENTE')`) | `attendance/controller/AttendanceController.java:149-262` |
| Resolución de la persona/alumno autenticado desde el JWT, no desde la URL | `identity/specialist/CurrentPersonService`, `CurrentStudentService.java:23` |
| Rate limiting en memoria por clave con Bucket4j, reutilizable | `shared/ratelimit/KeyedRateLimiter.java` |
| **El backend emite `Permissions-Policy: camera=(), microphone=(), geolocation=(), payment=()`**: bloquea cámara y ubicación | `config/SecurityConfig.java:97` |
| Frontend: pantalla `DocenteTomarAsistencia` (1116 líneas), ruta `/docente/tomar-asistencia`; borrador local de asistencia; PWA con `vite-plugin-pwa` y Workbox | `frontend/src/features/attendance/pages/DocenteTomarAsistencia.jsx`, `routes.jsx:9`, `lib/attendanceDraft.js`, `frontend/package.json:77-84` |
| No hay ninguna librería ni código de QR, cámara ni geolocalización en el frontend | `grep qrcode|BarcodeDetector|getUserMedia|geolocation` sin resultados en `frontend/src` |
| Auditoría reutilizable (`AuditTrail`, `audit_log`) | `shared/audit/service/AuditTrail.java`; migraciones `V243`, `V246` |
| Capas de módulos: `shared < identity < academicstructure < enrollment < attendance < evaluation …`; attendance puede usar `enrollment.api` y `academicstructure.api` | `docs/context/modules.md`, sección Capas |
| Última migración en develop: V246 (master V244) | `git ls-tree origin/develop backend/src/main/resources/db/migration/` |

**No verificado** (queda como pregunta/prueba al implementar): si hay `Permissions-Policy` adicional en Caddy o en el servidor que sirve el frontend (no se encontró en `docs/deploy`); cómo se modela la modalidad presencial/virtual por **comisión**; si el login redirige de vuelta a la URL original tras autenticarse (necesario para el QR leído con la cámara nativa).

## 2. Investigación de otros sistemas (WebSearch, 14-nov-2026)

- Patrón común: token firmado de vida corta (5-60 s), validación server-side de identidad, inscripción y sesión, ubicación como señal **blanda**, índice único usuario+evento contra doble registro. Una implementación open source usa HMAC-SHA256 por ventana de 15 s aceptando ventana actual y anterior; otra rota cada 4 s; otra cada 30 s. Todas notan que alguien presente puede reenviar el código en vivo y que la huella de dispositivo es frágil y sensible. Ejemplos: [SanduCC/qr-attendance](https://github.com/SanduCC/qr-attendance), [gurwindersingh777/mark-attendance](https://github.com/gurwindersingh777/mark-attendance), [ishaann-007/AttendU](https://github.com/ishaann-007/AttendU), [nniheba/university-attendance-system](https://github.com/nniheba/university-attendance-system), [er-ufv/asistencia-ufv](https://github.com/er-ufv/asistencia-ufv), paper de mitigación de fraude con QR dinámico + geofencing ([ResearchGate](https://www.researchgate.net/publication/370480492_Fraud_Mitigation_in_Attendance_Monitoring_Systems_using_Dynamic_QR_Code_Geofencing_and_IMEI_Technologies)).
- Edusign (producto comercial) mantiene disponibles NFC/QR desde 5 minutos antes hasta 10 minutos después del inicio ([guía](https://edusign.com/es/blog/control-asistencia-escolar)); sirve como referencia de ventana (**dato de marketing de un proveedor, no verificado de forma independiente**).
- Caso local reportado en La Plata: alumnos fotografiaban el QR y lo enviaban a ausentes; la rotación es la defensa ([laplata1.com](https://www.laplata1.com/2025-09-15/codigo-qr-para-pasar-asistencia-la-nueva-modalidad-que-se-utilizan-en-las-aulas-universitarias-de-la-plata-119125/)). La UBA (Medicina) usa el modelo inverso: cada alumno genera su QR y el docente lo escanea ([instructivo](https://www.fmed.uba.ar/sites/default/files/2019-01/Instructivo%20para%20confecci%C3%B3n%20de%20codigo%20QR%20Alumnos.pdf)).
- **DEPC**: la búsqueda no encontró ningún sistema o institución con ese nombre; **no verificado**. Si Gabriel se refiere a una plataforma concreta, pasar el link o nombre completo para revisarla.
- Plataforma web: `BarcodeDetector` **no** está disponible en Safari/iOS ([caniuse](https://caniuse.com/mdn-api_barcodedetector), [nota de desarrollador](https://dev.to/ilhannegis/barcode-scanning-on-ios-the-missing-web-api-and-a-webassembly-solution-2in2)): hay que usar un decodificador en JS/WASM, no la API nativa. El permiso de geolocalización siempre pide consentimiento y se controla con `Permissions-Policy` ([MDN](https://developer.mozilla.org/en-US/docs/Web/HTTP/Reference/Headers/Permissions-Policy/geolocation), [Geolocation API](https://developer.mozilla.org/en-US/docs/Web/API/Geolocation_API)).

## 3. Decisiones tomadas (con motivo)

D1. **QR/código único por clase, rotativo y sin estado en el servidor.** Código = `HMAC-SHA256(secret_de_la_toma, ventana)` donde `ventana = floor(epochSeconds / 15)`. Se acepta la ventana actual y la anterior (≤ 30 s, absorbe latencia de escaneo y desfase de reloj: un proyecto consultado reportó fallos justo en la rotación). Motivo: sin tabla por código, sin job de limpieza, sin sincronización entre docente y servidor. La unicidad "de un solo uso" se garantiza **por alumno y por clase** con el índice único `(enrollment, class_date)` que ya existe en `attendance`, no por código.

D2. **El secreto de la toma nunca sale del servidor.** El docente obtiene el código vigente por polling (`GET .../current-code` cada ≤ 5 s, mismo ritmo que el listado en vivo). Contra: sin red, el QR proyectado deja de cambiar y vence en ≤ 30 s, que es justo el comportamiento deseado (falla cerrado). Alternativa descartada: mandar el secreto al navegador del docente para rotar offline (aumenta la superficie y habilitaría QR válidos fuera de línea).

D3. **Dos formas del mismo código**: (a) QR con payload `v1.{sessionId}.{window}.{tag}` en base64url; (b) código numérico de 6 dígitos derivado del mismo HMAC (truncado como TOTP, RFC 6238 en espíritu, sin pretender compatibilidad con apps de 2FA). El código numérico no lleva `sessionId`: el servidor lo resuelve probando contra las tomas abiertas de las comisiones activas del alumno (≤ pocas). Seguridad del numérico: espacio de 10^6 con 2 ventanas válidas; contenido con límite de intentos por alumno (10/min) y por toma (contador global con tope) para que la fuerza bruta sea inviable.

D4. **El QR se abre como URL con el payload en el fragmento (`#`)**: `https://<app>/asistencia/registrar#t=<payload>`. El fragmento no se envía al servidor ni queda en logs de acceso ni en `Referer`. La cámara nativa del celular abre el link; si no hay sesión, se loguea y vuelve (a verificar, ver "No verificado"). Dentro de la app, el alumno usa el escáner propio.

D5. **Registro de cada check-in en tabla propia, `attendance` intacta.** La tabla `attendance` es crítica (reportes, riesgo, regularidad, exportes). No se le agregan columnas. Un nuevo `attendance_check_in` guarda cómo se registró, y se une solo donde hace falta (roster en vivo, reporte de dudosos). Motivo: cero riesgo de migración sobre la tabla caliente, y la lógica de regularidad no cambia.

D6. **El check-in registra la asistencia reutilizando el especialista existente.** Se invoca `SectionAttendanceRecorder.recordProgramAttendance/recordCourseAttendance(enrollmentId, today, PRESENT|LATE, openingInstructor)`. `recorded_by_id` = el docente que abrió la toma (obligatorio por `Attendance.java:45`). Como la asistencia ya existente con estado distinto lanza `AttendanceAlreadyRecordedException` (`Attendance.java:99-107`), el escaneo no pisa lo que el docente cargó. Si la fila existe con el **mismo** estado, el check-in es idempotente. `JUSTIFIED`/`JUSTIFICATION_PENDING` no son grabables por docente: se rechaza antes con mensaje propio.

D7. **Un dispositivo no registra a dos alumnos en la misma clase** (no "un dispositivo por alumno" a perpetuidad). El dispositivo es un valor aleatorio de 256 bits que la app genera y guarda en el almacenamiento del navegador (IndexedDB/localStorage); se envía como `deviceKey` y el servidor guarda solo `SHA-256(deviceKey)`. Índice único `(check_in_session_id, device_hash)`. Un dispositivo nuevo para ese alumno se registra y se marca `new_device = true` (dato, no bloqueo). Límite honesto: borrar el almacenamiento evade la señal. No se usa fingerprinting de canvas/WebGL (frágil y más invasivo, según las fuentes de la sección 2).

D8. **Ubicación opcional, tres modos por toma: `OFF | WARN | STRICT`**, y solo se guarda el resultado. Al abrir en modo ≠ OFF, el navegador del docente envía su posición (centro) y el radio (por defecto 150 m). El alumno envía `{lat, lng, accuracyMeters}`; el servidor calcula distancia (Haversine) y guarda `geo_status` (`NOT_REQUESTED | WITHIN | OUTSIDE | UNAVAILABLE`) y `distance_meters` redondeada a 10 m; **no se persisten coordenadas del alumno**. Si `accuracy > radio` se considera `UNAVAILABLE`. `STRICT` rechaza `OUTSIDE` y `UNAVAILABLE`; `WARN` registra con etiqueta "revisar". Recomendación (Q4): `OFF` por defecto al primer despliegue.

D9. **Autorización**: abrir/ver/cerrar = `DOCENTE` y dueño de la comisión (`AttendanceSectionAccessChecker.requireOwn*Section`, mismo control de `SectionAttendanceLoader.java:65`); registrarse = `ALUMNO` con inscripción activa, alumno resuelto con `CurrentStudentService` (nunca de la URL ni del body).

D10. **Ventanas por constantes** (`AttendanceCheckInPolicy`): rotación 15 s, ventanas aceptadas 2, presente hasta 15 min, tarde hasta 30, cierre automático a 30 min, radio 150 m, intentos 10/min. Configuración por pantalla queda para otra fase (Q3).

D11. **El cierre automático no es un job**: el estado "vencida" se deduce de `closes_at` al leer/validar. Un job solo se necesita si se quiere marcar ausentes automáticamente al vencer; en esta fase el "marcar ausentes" es una acción explícita del docente al cerrar (Q7), con un fallback: el docente puede cerrar más tarde ese mismo día.

D12. **Header de seguridad**: cambiar `config/SecurityConfig.java:97` a `camera=(self), geolocation=(self), microphone=(), payment=()` **solo si** ese header es el que llega al navegador para el frontend; verificar cómo se sirve el front en producción (Caddy, ver `docs/deploy/README.md`) y ajustar allí. Sin esto el navegador bloquea la cámara aunque el usuario dé permiso. Probar en Safari iOS y Chrome Android reales.

D13. **Librerías de frontend (aprobación pendiente, Q9)**: una para generar el QR en el docente y una para leerlo en el alumno con decodificación JS/WASM que funcione en iOS (no `BarcodeDetector`). Candidatas a evaluar: `qrcode` (generación) y `jsQR` o `@zxing/browser` (lectura). **Versiones y licencias no verificadas**: fijar versión exacta con al menos dos semanas de antigüedad, revisar licencia y tamaño de bundle, y cargarlas con `React.lazy` solo en la ruta de escaneo (no engordan el resto de la app).

D14. **Offline**: el registro del alumno requiere conexión y **no se encola** (D1: un registro fuera de ventana no tiene valor). El service worker no debe cachear ni reintentar `POST /me/check-ins`. La ruta `/asistencia/registrar` sí se precachea para que la pantalla cargue, con el mensaje "necesitás conexión".

## 4. Patrones de implementación

- **Chain of Responsibility / Policy chain para el antifraude**: `CheckInRule` es una interfaz con `evaluate(CheckInContext): RuleOutcome` (`ACCEPT`, `REJECT(code)`, `FLAG(tag)`), y `CheckInRuleChain` las corre en orden fijo: sesión abierta y vigente → código válido → inscripción activa → no hay asistencia incompatible ya cargada → límite de intentos → dispositivo → ubicación. Motivo: cada capa antifraude tiene una razón de cambio distinta (el instituto puede querer sumar o quitar una) y el flujo "rechazar vs marcar para revisar" queda uniforme. Reglas = clases pequeñas, testeables una por una.
- **Domain Service puro para el código**: `CheckInCodeIssuer` (emitir/validar HMAC, sin dependencias de Spring salvo `Clock`): lógica de dominio sin estado, aislada para testear con relojes fijos.
- **State sencillo (enum + métodos) para la sesión**: `OPEN | CLOSED`, con `isAcceptingCheckIns(now)` que incorpora el vencimiento por tiempo. No se aplica el patrón State completo (dos estados no lo justifican).
- **Domain Events**: se reutiliza `AttendanceStatusChangedEvent` para que riesgo/regularidad se recalculen igual que en la carga manual.
- **Adapter**: `CheckInSectionTarget` (materia o curso) para no duplicar el flujo `program`/`course` (el repo hoy duplica use cases por tipo; acá se centraliza en un adaptador por `SectionKind`, patrón ya usado en `SectionOccupancyCounter`).

## 5. Diseño técnico

### 5.1 Migración (`V247__attendance_check_in.sql`, confirmar número libre en `origin/develop`/`master` y contra la migración de lista de espera si sale antes)

```sql
create table attendance_check_in_session (
    id bigint generated by default as identity primary key,
    version bigint not null default 0,
    program_section_id bigint references program_section (id),
    course_section_id bigint references course_section (id),
    class_date date not null,
    opened_by_id bigint not null references instructor (id),
    opened_at timestamp(6) not null,
    present_until timestamp(6) not null,
    closes_at timestamp(6) not null,
    closed_at timestamp(6),
    secret bytea not null,
    geo_mode varchar(10) not null,
    center_lat double precision,
    center_lng double precision,
    radius_meters integer,
    constraint ck_check_in_session_target check ((program_section_id is not null) <> (course_section_id is not null)),
    constraint ck_check_in_session_geo_mode check (geo_mode in ('OFF', 'WARN', 'STRICT'))
);
create unique index uk_check_in_session_program_open on attendance_check_in_session (program_section_id, class_date) where closed_at is null and program_section_id is not null;
create unique index uk_check_in_session_course_open on attendance_check_in_session (course_section_id, class_date) where closed_at is null and course_section_id is not null;

create table attendance_check_in (
    id bigint generated by default as identity primary key,
    session_id bigint not null references attendance_check_in_session (id) on delete cascade,
    program_section_enrollment_id bigint,
    course_section_enrollment_id bigint,
    checked_in_at timestamp(6) not null,
    method varchar(10) not null,
    resulting_status varchar(30) not null,
    geo_status varchar(20) not null,
    distance_meters integer,
    device_hash varchar(64) not null,
    new_device boolean not null,
    flagged boolean not null,
    constraint ck_check_in_method check (method in ('QR', 'CODE')),
    constraint uq_check_in_session_device unique (session_id, device_hash)
);
create unique index uk_check_in_program on attendance_check_in (session_id, program_section_enrollment_id) where program_section_enrollment_id is not null;
create unique index uk_check_in_course on attendance_check_in (session_id, course_section_enrollment_id) where course_section_enrollment_id is not null;
```
**Los nombres de tablas/columnas de `program_section`, `course_section` e `instructor` y de las columnas de enrollment hay que verificarlos contra el esquema real antes de escribir la migración** (en esta spec se inferirán de las entidades `SubjectSection`/`CourseSubjectSection`/`Instructor`/`SubjectSectionEnrollment`, cuyas columnas son `program_section_id`, `course_section_id`, `program_section_enrollment_id`, `course_section_enrollment_id` según `Attendance.java`/`ClassSession.java`, pero las tablas padre no se leyeron). Ampliar además el CHECK de `audit_log` con `ATTENDANCE_CHECK_IN_SESSION_OPENED/CLOSED/CORRECTED_BY_TEACHER` si se decide auditar apertura/cierre (recomendado, mismo patrón V246).

### 5.2 Código (módulo `attendance`)

- `attendance/entity/AttendanceCheckInSession`, `AttendanceCheckIn`, enums `CheckInGeoMode`, `CheckInMethod`, `CheckInGeoStatus`.
- `attendance/policy/AttendanceCheckInPolicy` (constantes), `CheckInCodeIssuer`, `CheckInRule` y reglas: `SessionAcceptingRule`, `CodeValidRule`, `ActiveEnrollmentRule`, `NoConflictingAttendanceRule`, `DeviceUsedByOtherStudentRule`, `GeoRule`; `CheckInRuleChain`.
- `attendance/specialist/`: `CheckInSessionOpener` (valida dueño de comisión, feriado, clase cancelada, que no haya otra toma abierta; crea sesión con `SecureRandom` 32 bytes), `CheckInSessionCloser` (cierra, marca ausentes opcional con `SectionAttendanceRecorder`, hace `upsertHeld`), `CheckInRegistrar` (corre la cadena, llama a `SectionAttendanceRecorder`, guarda `AttendanceCheckIn`, publica `AttendanceStatusChangedEvent`), `CheckInProgressReader` (lista en vivo), `CheckInCurrentCodeProvider`. `@Transactional` en los especialistas, no en casos de uso.
- `attendance/usecase/checkin/`: `OpenAttendanceCheckInSessionUseCase`, `GetAttendanceCheckInCurrentCodeUseCase`, `GetAttendanceCheckInProgressUseCase`, `CloseAttendanceCheckInSessionUseCase`, `RegisterOwnAttendanceCheckInUseCase` (+ Commands).
- `attendance/controller/AttendanceCheckInController` (docente) y `MeAttendanceCheckInController` (alumno).
- Cancelar clase: `Cancel{Program,Course}SectionClassSessionUseCase` debe cerrar la toma abierta de esa comisión y fecha (el especialista `ClassSessionCanceller` llama a `CheckInSessionCloser`; misma capa, mismo módulo).
- `attendance/dto`: requests y responses con records; el secreto nunca se serializa.
- Rate limit: dos instancias de `KeyedRateLimiter` (clave `studentId` y clave `sessionId`) creadas en un bean de configuración.
- Evento al cerrar una toma: ninguno nuevo hacia otros módulos en esta fase.

### 5.3 Contratos HTTP

| Método y ruta | Rol | Contenido |
|---|---|---|
| `POST /program-sections/{id}/check-in-sessions` y `/course-sections/{id}/check-in-sessions` | DOCENTE (dueño) | Body `{geoMode, center?:{lat,lng}, radiusMeters?}`. Responde `{sessionId, presentUntil, closesAt, stepSeconds}`. `classDate` siempre es hoy (no se acepta del cliente). |
| `GET /check-in-sessions/{id}/current-code` | DOCENTE (dueño) | `{qrPayload, numericCode, validUntil, stepSeconds}`; `Cache-Control: no-store`. |
| `GET /check-in-sessions/{id}/progress` | DOCENTE (dueño) | `{total, checkedIn, entries:[{enrollmentId, studentName, at, status, method, flagged, geoStatus, newDevice}], status, closesAt}`. |
| `POST /check-in-sessions/{id}/close` | DOCENTE (dueño) | Body `{markRemainingAbsent}`. Cierra, opcionalmente marca ausentes, `upsertHeld`. |
| `POST /me/attendance-check-ins` | ALUMNO | Body `{payload? | code?, deviceKey, geo?:{lat,lng,accuracyMeters}}`. Responde `{status, sectionName, checkedInAt, flagged}` (200 también si ya estaba registrado, con `alreadyRegistered=true`). |

Errores (`code` estable en inglés, mensaje en castellano): `CHECK_IN_CODE_EXPIRED`, `CHECK_IN_CODE_INVALID`, `CHECK_IN_SESSION_CLOSED`, `NOT_ENROLLED_IN_SECTION`, `ATTENDANCE_ALREADY_RECORDED`, `ATTENDANCE_JUSTIFICATION_IN_PROGRESS`, `CHECK_IN_DEVICE_ALREADY_USED`, `CHECK_IN_OUTSIDE_ALLOWED_AREA`, `CHECK_IN_LOCATION_REQUIRED`, `CHECK_IN_TOO_MANY_ATTEMPTS` (429), `CLASS_ON_HOLIDAY`, `CLASS_SESSION_CANCELED` (los dos últimos ya existen). Los 4xx siguen el estándar de `GlobalExceptionHandler`. El mensaje no revela si un código existía en otra comisión.

### 5.4 Algoritmo de registro (pseudocódigo)

```
register(student, payload|code, deviceKey, geo):
  limiterByStudent.consume(student.id) or reject TOO_MANY_ATTEMPTS
  session = payload ? sessions.findById(payload.sessionId)
                    : resolveByNumericCode(student.activeOpenSections, code)   // prueba HMAC por cada candidata
  session.requireAcceptingCheckIns(now)                                       // abierta y now <= closes_at
  issuer.requireValid(session.secret, payload|code, now)                      // ventana actual o anterior
  enrollment = enrollments.activeFor(student, session.target) or NOT_ENROLLED
  existing = attendance.find(enrollment, today)
  if existing != null:
     if existing.status == resultingStatus: return alreadyRegistered
     if existing.status in {JUSTIFIED, JUSTIFICATION_PENDING}: reject JUSTIFICATION_IN_PROGRESS
     else: reject ATTENDANCE_ALREADY_RECORDED
  status = now <= session.presentUntil ? PRESENT : LATE
  geoOutcome = geoRule.evaluate(session, geo)          // REJECT en STRICT, FLAG en WARN
  deviceOutcome = deviceRule.evaluate(session, hash(deviceKey), student)  // REJECT si otro alumno ya lo usó en esta sesión
  attendanceRecorder.record(enrollment, today, status, session.openedBy)
  checkIns.save(...)                                   // unique(session, enrollment) / unique(session, device)
  publish(AttendanceStatusChangedEvent.of(attendance))
```
Concurrencia: el doble escaneo simultáneo del mismo alumno cae en el índice único de `attendance` o de `attendance_check_in`; se captura como "ya registrado". Dos alumnos con el mismo dispositivo en paralelo: gana el primero por el índice `(session_id, device_hash)`; el segundo recibe `CHECK_IN_DEVICE_ALREADY_USED`.

### 5.5 Frontend

Paso previo obligatorio: `ux-advisor` + mockup Artifact Dirección B + aprobación de Gabriel (ver funcional 9). Catálogo verificado (`DocenteTomarAsistencia.jsx:1-30`): `PageContainer`, `GlassCard`, `StatCard`, `EmptyState`, `LoadErrorState`, `Skeleton`, `Button`, `Input`, `Select`, `Tabs`, `Dialog`, `StatusPill`, `TabCount`.

**Componentes a usar (contra `components.md`):**
- Selector de opciones de la toma: `Dialog` + `Select` (modo de ubicación) + `Input` numérico; `Button variant="gradient"` para "Abrir toma".
- Vista de proyección: `GlassCard` + `StatCard` (presentes/total) + componente nuevo `RotatingQrDisplay` (justificado: no existe nada parecido; usa la librería de QR, la cuenta regresiva y el código numérico).
- Lista en vivo: filas del patrón de lista (`rounded-2xl px-4 py-3`, `StatusPill` `success`/`warning`/`danger`), sin `divide-y`.
- Escáner del alumno: componente nuevo `QrScanner` (justificado: cámara + decodificación), más `EmptyState` para permisos denegados y `Dialog` para el código numérico.
- Resultados: `StatusPill` con los textos de la funcional.

**Archivos:** `frontend/src/features/attendance/pages/DocenteTomaPorQr.jsx` (ruta `tomar-asistencia/qr`, rol `docente`, en `routes.jsx`), `AlumnoRegistrarAsistencia.jsx` (ruta `/alumno/asistencia/registrar`, rol `alumno`; acceso desde `AlumnoInicio`), hooks `useCheckInSession`, `useCheckInProgress`, `useRegisterCheckIn`, `lib/checkInDevice.js` (genera/guarda `deviceKey`), `lib/geolocation.js` (permiso y lectura con timeout 8 s, `enableHighAccuracy`). Botón "Abrir toma por QR" en `DocenteTomarAsistencia` junto a "Cancelar clase" (cambio mínimo en un archivo de 1116 líneas; no se refactoriza ahora).
Textos de usuario en castellano; el diálogo previo a pedir la cámara/ubicación explica el uso en una línea. Pantalla de proyección: contraste alto, anillo de cuenta regresiva, no se apaga la pantalla (Screen Wake Lock donde exista, con degradación silenciosa).

### 5.6 Privacidad y datos personales

Datos nuevos por alumno y clase: hora de registro, método, resultado de ubicación y distancia aproximada, `hash` del identificador de dispositivo y bandera de dispositivo nuevo. Se almacenan hasta el fin del año lectivo y se pueden purgar junto con la política de retención de asistencia (confirmar período con Gabriel). Sin coordenadas, sin imágenes. Explicación visible antes de los permisos. Para Argentina corresponde revisar la Ley 25.326 de protección de datos personales en el aviso de privacidad del instituto (**no verificado, no es asesoramiento legal**; consultar a quien redacte los textos legales de la Épica 29).

## 6. Observabilidad

- INFO al abrir/cerrar toma (`sessionId`, comisión, docente, modo de ubicación) y WARN ante `CHECK_IN_DEVICE_ALREADY_USED` y ráfagas de `CODE_INVALID` de un mismo alumno (id, no nombre).
- Métricas Micrometer: `attendance.checkin.registered{status,method}`, `attendance.checkin.rejected{code}`, `attendance.checkin.flagged{reason}`, `attendance.checkin.session.open`.
- Soporte puede diagnosticar "no me deja registrar" con: código de error del 4xx (estable), hora, y la fila de `attendance_check_in_session` de esa comisión. Sin tener que leer el código.
- Auditoría: apertura y cierre de toma en `audit_log` (nuevas acciones, ver 5.1); correcciones ya quedan en `attendance_correction`.

## 7. Tests (según `docs/context/testing.md`; nombres en inglés)

Unitarios:
- `CheckInCodeIssuerTest`: `codeIsValidInsideCurrentWindow`, `codeIsValidInPreviousWindow`, `codeIsInvalidTwoWindowsLater`, `codeFromAnotherSessionIsInvalid`, `numericCodeMatchesSameWindowAsQrCode`, `tamperedPayloadIsInvalid`.
- `CheckInRuleChainTest` por cada regla: `closedSessionIsRejected`, `sessionPastClosesAtIsRejected`, `notEnrolledStudentIsRejected`, `justifiedAttendanceBlocksCheckIn`, `justificationPendingBlocksCheckIn`, `existingAbsentBlocksCheckIn`, `existingSameStatusIsIdempotent`, `deviceUsedByOtherStudentIsRejected`, `newDeviceIsFlaggedNotRejected`, `geoStrictOutsideIsRejected`, `geoStrictLowAccuracyIsRejected`, `geoWarnOutsideIsFlagged`, `geoOffIgnoresLocation`.
- `AttendanceCheckInPolicyTest`: `presentBeforePresentUntilLateAfter`.

Integración (Spring + Postgres):
- `OpenCheckInSessionIntegrationTest`: `teacherOfSectionOpens`, `otherTeacherGets403`, `holidayIsRejected`, `canceledClassIsRejected`, `secondOpenSessionSameDayIsRejected`, `canceledClassClosesOpenSession`.
- `RegisterCheckInIntegrationTest`: `registersPresentAndPublishesStatusChangedEvent`, `registersLateAfterPresentUntil`, `doubleScanIsIdempotent`, `concurrentScansOfSameStudentCreateOneAttendance`, `twoStudentsSameDeviceOnlyFirstRegisters`, `courseSectionStudentCanCheckIn`, `programSectionStudentCanCheckIn`, `attendanceRecordedByOpeningInstructor`.
- `CloseCheckInSessionIntegrationTest`: `closeMarksRemainingStudentsAbsent`, `closeWithoutMarkingKeepsThemUnrecorded`, `classSessionBecomesHeld`, `teacherCanCorrectCheckInSameDayWithCorrectionRecord`, `nextDayChangeRequiresChangeRequest`.
- Compatibilidad con reglas vigentes: `checkInStatusCountsTowardRegularityLikeManualLoad`, `justifiedAbsenceIsNotOverwritten`.
- Seguridad: `studentCannotOpenSession` (403), `preceptorCannotOpenSession` (403), `studentIdIsTakenFromJwtNotBody`, `rateLimitReturns429AfterTenAttempts`, `secretIsNeverReturnedByAnyEndpoint`.
- Migración: smoke V246→V247 y seed demo.
- Reglas de módulo (Modulith/ArchUnit) y `JavadocOnlyInPackageInfoTest` en verde.

Frontend (Vitest + Testing Library): `shows numeric fallback when camera permission denied`, `shows offline message and does not queue`, `refreshes code before it expires`, `teacher sees live list updating`, `maps every error code to a Spanish message`. Los componentes de cámara/QR se prueban con librerías mockeadas; la lectura real se verifica a mano.

Verificación manual obligatoria (no automatizable): Safari iOS y Chrome Android reales (permiso de cámara, QR proyectado a 5 m, geolocalización en interior), reenvío de captura vencida, PWA instalada.

Los 18 criterios de aceptación de la funcional se mapean a los casos anteriores (1→`OpenCheckInSessionIntegrationTest`, 2-3→`RegisterCheckInIntegrationTest`, 4→`CheckInCodeIssuerTest`, 5-8→`CheckInRuleChainTest`, 9→`twoStudentsSameDeviceOnlyFirstRegisters`, 10→reglas de ubicación, 11→`OpenCheckInSessionIntegrationTest`, 12→`AttendanceCheckInPolicyTest` y cierre, 13-14→`CloseCheckInSessionIntegrationTest`, 15-16→seguridad, 17-18→frontend y verificación manual).

## 8. Alcance explícito

Entra: sesión de toma, código rotativo (QR y numérico), registro del alumno, antifraude por capas, lista en vivo, cierre con marcado de ausentes, auditoría de apertura/cierre, header de permisos, dos pantallas nuevas.
No entra: toma offline diferida, biometría, NFC/Bluetooth, WebAuthn, fingerprinting, reportes de fraude históricos, configuración por pantalla de los tiempos, push, notificación al alumno, cambios en justificaciones, caché, tabla nueva en `attendance`.

## 9. Verificación al implementar

1. Confirmar migración libre y esquema de tablas padre; correr Flyway local.
2. Confirmar el `Permissions-Policy` efectivo que llega al navegador en dev y en producción (Caddy), y ajustarlo.
3. CI local completo: `mvn verify`, `npm run lint`, `npm run build`, `npm run test`; verificar que `JavadocOnlyInPackageInfoTest` y los tests de arquitectura no se rompen.
4. Prueba manual con datos demo (`local,demo`): docente abre toma, dos alumnos escanean (uno desde otro dispositivo), uno de ellos tarde; docente corrige y cierra; historial y riesgo coherentes.
5. Revisión de seguridad (`security-review`) del endpoint `/me/attendance-check-ins` antes del PR.
6. Piloto en un instituto con switch (Q10) antes de habilitar a todos.

## 10. Riesgos

- Reenvío en vivo del QR: mitigado, no eliminado (documentado como límite aceptado en Q2).
- GPS en interiores impreciso: por eso `OFF` por defecto y `WARN` antes que `STRICT`.
- iOS Safari y la cámara en PWA instalada tienen particularidades de permisos (**no verificado en este proyecto**): probar pronto, es el mayor riesgo técnico.
- Peso de las librerías en bundle: mitigado con carga diferida por ruta.
- Reloj del celular desfasado: el servidor usa su propio reloj para validar la ventana (el cliente no manda hora), por lo que el desfase del celular no importa; sí importa el reloj del servidor (`Clock` inyectado, como el resto del código).
