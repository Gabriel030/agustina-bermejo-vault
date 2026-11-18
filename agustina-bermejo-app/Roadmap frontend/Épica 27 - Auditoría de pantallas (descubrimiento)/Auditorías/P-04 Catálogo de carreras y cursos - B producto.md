# P-04 Catálogo de carreras y cursos — Ángulo B (producto → backend)

Base: `origin/develop` (leído con `git show`). Pantalla: `frontend/src/features/enrollment/pages/Catalogo.jsx` + `components/TabCarreras.jsx`, `TabCursos.jsx`, `TabMisSolicitudes.jsx`, `hooks/useCatalogo.js`, `lib/catalog.js`.

## Qué hay hoy
- Shell de 3 tabs (Carreras, Cursos, Mis solicitudes) con búsqueda por nombre y paginación en cliente (6 por página), estado en la URL (`Catalogo.jsx:15-33`).
- Cada card muestra solo nombre + resumen: carrera = "N años · modalidad" (`lib/catalog.js:23-25`); curso = duración · modalidad · horario (`lib/catalog.js:27-35`). Sin precio, nivel, estado de inscripción ni cupo (grep de `price|level|full|registrationOpen` en TabCarreras/TabCursos: 0 resultados).
- Carga `GET /programs?status=ACTIVE&visibleInCatalog=true` y `GET /courses?...` completos y filtra en el cliente (`useCatalogo.js:4-16`). Es sólo para usuarios autenticados: `SecurityConfig.java:90-92` sólo permite público `/auth/**`, `POST /prospects`, `GET /institutions`.
- El backend de la lista ya devuelve más de lo que se usa: `ProgramResponse` (price, enrollmentFeeAmount, level, graduationProfile, admissionRequirements, totalHoursRequired) y `CourseResponse` (price, capacity, registrationStart/End, registrationOpen).

## Modalidad y facturación
- **Modalidad de cursada (Épica 4):** `teachingMode` (IN_PERSON/ONLINE/HYBRID) está en carrera/curso y ya se ve como texto. No hay filtro por modalidad ni ícono; para un alumno online es el primer criterio de elección.
- **Facturación (pausada):** precio y matrícula salen de `price`/`enrollmentFeeAmount` del propio recurso, no del motor de facturación. Mostrarlos no depende de facturación; el detalle de cuotas sí (`/programs/{id}/pricing` es sólo el monto).

## Lista priorizada
| # | Qué | Archivo:línea | Valor | Backend | Esfuerzo | Riesgo | Dependencias |
|---|---|---|---|---|---|---|---|
| 1 | Cards con lo que decide: precio, nivel, modalidad con ícono y estado de inscripción ("Inscripción abierta / Cierra el 20-nov / Cerrada") | `TabCursos.jsx:60`, `TabCarreras.jsx:62` | Muy alto: hoy hay que entrar a cada detalle para saber si se puede y cuánto cuesta | Listo: `CourseResponse.java:19,25` (price, registrationOpen/Start/End), `ProgramResponse.java:15,22`; para carreras la apertura es por cohorte (`GET /programs/{id}/cohorts`, `ProgramYearBillingTemplateController.java:119-123`): Parcial, falta un `admissionOpen`/próximo ingreso en el listado de carreras | S (cursos) / M (carreras) | Bajo | Ítem 7 para carreras |
| 2 | Mostrar "Cupo lleno / quedan pocos lugares" en la card del curso | `CourseController.java:70-74` | Alto: evita un flujo de inscripción que termina en error | Parcial: `CourseResponse.full` sólo se calcula en el detalle (`CourseController.java:83-85`); el listado usa `from(course)` y devuelve `full` nulo. Falta calcularlo (o `seatsLeft`) en el listado sin N+1 | M | Medio: consulta de ocupación por curso, cuidar rendimiento | Épica 25 (rendimiento) |
| 3 | Marcar lo que ya tengo: "Ya inscripto", "Solicitud en revisión" en la card, y ocultar/deshabilitar el CTA | `TabCarreras.jsx:47-51`; datos en `useCatalogo.js:51-57` | Alto: hoy el catálogo ignora las solicitudes propias y permite reintentar | Listo: `/me/program-enrollment-applications`, `/me/course-enrollment-applications`, `/me/course-enrollments` (`MeCourseEnrollmentController.java:24`); cruce en el front | S | Bajo | - |
| 4 | Filtros útiles además de nombre: modalidad, nivel, "sólo con inscripción abierta", rango de precio; orden (precio, próximo inicio) | `Catalogo.jsx:26-28`, `lib/catalog.js:14-16` | Alto: con más oferta, 6 por página y sólo texto no escala | Parcial: los campos existen en el listado; filtrado/ordenado puede hacerse en cliente mientras haya pocas decenas. Para escalar, el backend sólo acepta `status` y `visibleInCatalog` (`CourseController.java:70-74`, `ProgramController.java:67-70`) | S (cliente) / M (server-side + paginación) | Bajo | Épica 25.A (paginación del servidor) |
| 5 | Próxima fecha de inicio y fecha límite de inscripción en la card (cohorte abierta más cercana / `registrationEnd`) | `useCatalogo.js:34-41` | Alto: la urgencia y el calendario son la pregunta nº 2 del alumno | Parcial: cursos listo (`registrationEnd`); carreras requiere agregar al listado la cohorte abierta (`ProgramCohortCatalogResponse`: cursadaStart, admissionEnd) | M | Bajo | #1 |
| 6 | Catálogo público (sin login) para captar interesados desde web/redes + CTA "Quiero que me contacten" | `SecurityConfig.java:90-92` | Alto en producto (captación; es la puerta de ingreso), pero cambia el modelo de acceso | Parcial: ya existe `POST /prospects` público (`ProspectController.java:37`) pero `GET /programs` y `/courses` requieren login; falta endpoint público de catálogo de sólo lectura con campos acotados | L | Medio-alto: exposición pública, scraping, rate limit; decisión de Gabriel | Marca por instituto (nota Login B #1) |
| 7 | Resumen de carrera en la card: campo `level`, horas/créditos y perfil de egreso en una línea | `lib/catalog.js:23-25` | Medio: ayuda a comparar carreras | Listo: `ProgramResponse.java:18-19,22-23` | S | Bajo | - |
| 8 | Estados vacíos y de error útiles: "no hay cursos con inscripción abierta, avisame cuando haya", botón reintentar (hoy "Probá recargar la página") | `TabCarreras.jsx:30-32,38-40` | Medio | Falta: sin "avisarme" (requiere preferencia + notificación por email al abrir inscripción); reintentar es sólo front | S (reintentar) / M (avisame) | Bajo | Sistema de notificaciones (Outbox) |
| 9 | Favoritos / comparar dos cursos o carreras | `Catalogo.jsx` | Bajo-medio | Falta (persistencia por usuario) o localStorage en el front | M | Bajo | - |
| 10 | Lista de espera cuando el curso está lleno | `CourseCatalogFinder.java:68-70` | Alto si hay cupos limitados | Parcial: existe `waitlistDeadlineOffsetDays` y un barrido por vencimiento, pero no hallé endpoint que el alumno use para anotarse (grep sin controllers); falta confirmarlo con la spec de waitlist | L | Medio: cobro y reembolso por vencimiento diferidos (billing pausado) | Facturación (pausada), #2 |
| 11 | Orden por defecto y destacados: "Recomendado/Nuevo" o "Más pedidos" | `TabCursos.jsx` | Bajo-medio | Falta (campo de destacado o métrica de inscriptos) | M | Bajo | Decisión de producto |
| 12 | Accesibilidad móvil: cards clickeables con `onClick` en un div (sin rol de enlace/teclado) | `TabCarreras.jsx:47-52` | Medio: el alumno entra desde el celular; navegación por teclado y lectores | No necesita backend | S | Bajo | Épica 26 |

## Top 3 por valor
1. #1 + #3 + #5: cards con precio, estado de inscripción, fecha y marca de "ya inscripto/solicitud en revisión". Casi todo ya llega del backend; el cambio principal es de front.
2. #2: cupo en el listado de cursos (backend: calcular `full`/`seatsLeft` en la lista de forma eficiente).
3. #6: catálogo público + captación (decisión de producto y seguridad; la mayor palanca de crecimiento).

## Huecos de backend (lo que no existe)
- `full`/cupo restante en `GET /courses` (sólo en el detalle).
- Próxima cohorte abierta / `admissionOpen` agregado en `GET /programs`.
- Filtros y orden server-side (modalidad, nivel, precio, abierta) y paginación del servidor.
- Catálogo público de sólo lectura (hoy `GET /programs`, `/courses` exigen sesión).
- Avisarme cuando abra inscripción; favoritos; flag de destacado; endpoint de anotarse a lista de espera (a confirmar).

## Decisiones para Gabriel
- ¿Catálogo público para captación (ítem 6)? Cambia el modelo de acceso y la exposición de precios.
- ¿Mostrar precio en la card? Puede ser sensible comercialmente (hoy sólo se ve dentro del detalle).
- ¿La lista de espera entra en el MVP o queda diferida con facturación?

## No verificado
No corrí la app ni los tests. No abrí `DetalleCarrera/DetalleCurso` en detalle (pantalla P-05, otra auditoría), ni medí el rendimiento de calcular el cupo en el listado. La ausencia de endpoint de waitlist se infiere de un grep en controllers, no de leer el servicio de inscripción.
