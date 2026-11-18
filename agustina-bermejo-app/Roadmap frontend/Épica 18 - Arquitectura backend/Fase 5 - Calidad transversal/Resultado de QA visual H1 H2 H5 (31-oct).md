# Resultado de QA visual H1 H2 H5 (31-oct)

Base: origin/develop 995d7f04. Backend `local,demo` con Postgres propio en 5433; frontend Vite del worktree. Cuentas con clave Test1234. Solo verificación, sin cambios de código. Evidencia en `evidencia-visual-31-oct/` (22 capturas). Claro/oscuro con el switch de la app (la emulación `prefers-color-scheme` no lo cambia), 390 px con resize_window.

## Tabla pantalla x modo

| Pantalla | Claro | Oscuro | 390 px | Notas |
|---|---|---|---|---|
| H1 Egreso (Mis carreras, pestaña Egreso, estado Solicitada) | OK (D2) | OK | Defecto D3 | Pill "Solicitada" + línea de contexto; sin CTA (correcto: ya hay solicitud). No hay "cancelar" en el diseño |
| H2 Bandeja Justificaciones (staff) | Defecto D4, D5, D6 | OK | Defecto D7 | Aprobar y rechazar con motivo funcionan; validación de 10 caracteres OK |
| H2 Vista del alumno tras rechazo | Defecto D8 | no probado | no probado | |
| H5 Mis cursos, En curso (progreso 66,7 %) | OK | OK | OK (D10 menor) | Tarjeta correcta, 2 de 3 módulos |
| H5 Mis cursos, Terminados (vacío) | OK (D9 menor) | OK | no capturado | "Todavía no terminaste ningún curso" |

## Defectos (con pasos para reproducir)

- **D1 (seed roto en develop, bloqueante para la demo).** `DemoEducationalSeedRunner.createOpenTerm` envía `"type": "ANUAL"` y `TermType` acepta `ANNUAL`: el POST /terms da 400 y el seed queda a medias (no hay carrera, comisiones ni curso). Reproducir: base vacía, `SPRING_PROFILES_ACTIVE=local,demo ./mvnw spring-boot:run`, ver `ERROR DemoEducationalSeedRunner`. Para esta QA se parcheó esa línea solo en el worktree temporal (no commiteado).
- **D2 (menor, H1).** El breadcrumb muestra el slug en minúscula: "Mis carreras > egreso" (y "asistencia" en minúscula en la pestaña Asistencia). Debería ser "Egreso".
- **D3 (H1, 390 px).** La pestaña activa "Egreso" queda fuera de la vista: la barra de pestañas es scroll horizontal y no hace scrollIntoView ni muestra indicador de overflow (en 390 se ven Materias, Notas, Mesas de examen, Asistencia). Reproducir: alumno.egreso.demo, 390 px, /alumno/mis-carreras?tab=egreso.
- **D4 (H2, backend o front).** La justificación del alumno con comprobante muestra "Sin adjunto" en la bandeja. `GET /attendance/justifications` devuelve `attachmentUrl` como clave de almacenamiento (`students/1/justificaciones-asistencia_<uuid>.pdf`), no una URL http, y el front solo muestra "Ver adjunto" si `isHttpUrl`. El staff no puede abrir el comprobante. Reproducir: alumno.demo sube un comprobante por /me/attendance/{id}/justify; administrativo.demo abre /administrativo/solicitudes-de-asistencia.
- **D5 (desvío del mockup, H2).** El mockup aprobado indica Aprobar con "Deshacer"; el toast "Justificación aprobada" no tiene acción Deshacer.
- **D6 (H2 backend, menor).** Si una justificación rechazada se vuelve a justificar por staff (`POST /attendance/{id}/justify`, queda JUSTIFIED), `justificationRejectionReason` conserva el motivo viejo ("cortocorto certificado ilegible"). Debería limpiarse.
- **D7 (H2, 390 px).** Botones Rechazar/Aprobar de ~24 px de alto (objetivo táctil bajo 44 px); el título del header móvil se corta ("Administ..."); las pestañas segmentadas con contador quedan al ras del borde derecho.
- **D8 (H2 lado alumno, importante).** Tras rechazar con motivo, alumno.demo no ve el motivo en ningún lado: en Mis carreras > Asistencia el día rechazado (1/abr) queda como inasistencia roja y al tocarlo se abre directamente "Justificar inasistencia" (subir comprobante) sin mostrar el motivo del rechazo; la lista "Inasistencias justificadas" solo muestra las aprobadas. Reproducir: rechazar con motivo como administrativo y entrar como alumno.demo a /alumno/mis-carreras?tab=asistencia, expandir la materia.
- **D9 (menor, H5).** El estado vacío de Terminados solo tiene el título, sin descripción ni acción; la pestaña activa "Terminados" se ve con contraste bajo mientras corre la animación.
- **D10 (menor, H5).** En claro, el contador "1" de la pestaña En curso activa casi no se distingue sobre el degradado (blanco sobre azul claro).
- **D11 (menor).** `?tab=justificaciones` en la bandeja de staff se ignora (siempre abre "Todas"); en el rail lateral "Solicitudes de asistencia" se trunca ("Solicitudes de asiste...").

## Consola y red
Sin respuestas HTTP >= 400 en las tres pantallas. En consola solo 4 `ERR_CONNECTION_REFUSED` al reiniciar Vite (artefacto de la QA, no de la app). Textos todos en castellano.

## Desvíos contra mockups
Egreso: igual que el mockup en estado Solicitada (pill + contexto, sin CTA); no se vieron elegible/rechazada (solo hay un alumno en REQUESTED; no hay cancelar). Justificaciones: tabs con contador, motivo, "Sin adjunto" (por D4), sin Deshacer (D5). Mis cursos: tabs En curso/Terminados con contador, tarjeta con progreso y tarjeta "Ver oferta de cursos"; coincide con el mockup aprobado.

## Datos creados durante la QA (base descartable)
Se justificaron por API las inasistencias 2 y 4 (quedaron aprobadas), se crearon las 9 y 10 (9 aprobada por UI, 10 rechazada por UI con motivo en 390 px) y el primer rechazo por UI en 1280 px.
