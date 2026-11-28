---
proyecto: agustina-bermejo-app
tipo: spec
epica: E2
fecha: 2026-11-28
---

# Épica 2 — Brecha y rebanadas (28-nov)

Relevado contra `origin/develop` del 28-nov. **Conclusión: la épica está hecha en la práctica (~95 %).** El 63,6 % del tablero automático es un piso: la nota de la épica (40 %, 14-nov) y el tablero (7/11 estimado) quedaron viejos, porque casi todo se entregó bajo otros Issues (#1124, #1174, #1335, #1105, #1170) sin etiqueta `epic:E2`. Falta una sola pieza opcional de producto («De tu interés» en Inicio). Propongo cerrar la épica.

## 1. Paquetes de la spec y estado

| # | Paquete (spec) | Estado | Evidencia |
|---|---|---|---|
| 1 | Inicio (identidad, estado de pago, novedades, cursos) | HECHO | `AlumnoInicio.jsx`, `StudentHomeIdentity`, `usePaymentStanding`, Novedades #1190 |
| 2 | Mis carreras (selector, progreso, estado vacío) | HECHO | `AlumnoMisCarreras.jsx` con pestañas Materias/Notas/Mesas/Asistencia/Plan/Trámites; #1218 (progreso, B1), #1229 (piloto) |
| 3 | Detalle de materia (notas, asistencia, baja con confirmación) | HECHO | `AlumnoMateriaDetalle.jsx` (`useDarmeDeBajaDeMateria`) |
| 4 | Inscribirme a materias | HECHO | `enrollment/components/InscripcionMaterias.jsx` |
| 5 | Mis cursos + gap `GET /me/course-enrollments` | HECHO | `MeCourseEnrollmentController`, `AlumnoMisCursos.jsx`, `StudentCourseDetail.jsx` |
| 6 | Asistencia (justificar oculto en la spec) | HECHO y superado | pestaña `TabAsistencia`; hoy el alumno sí justifica: `POST /me/attendance/{id}/justify` + `JustificarAusenciaDialog` |
| 7 | Notas (historial completo) | HECHO | pestaña Notas de Mis carreras |
| 8 | Mesas de examen (Rendir / Mis inscripciones / Calendario) | HECHO | `TabMesasDeExamen.jsx`, `MeExamBoardRegistrationController` (incluye `GET /me/exam-boards`) |
| 9 | Opciones (cambiar contraseña, foto, notificaciones) | HECHO, resuelto sin pantalla propia | `/alumno/opciones` redirige a Mi perfil (`legacyStudentOptionsRedirect.test`); `MiPerfil.jsx` con cambio de contraseña (`PUT /me/password`), foto y `NotificationMatrix`; tema en la barra (`ThemeToggle`) |
| 10 | Fase 2.3 backend progreso curricular | HECHO | `ProgramEnrollmentService.calcularProgreso`, #1343 (E2 2.4a), #1448 (nota mínima de correlativas) |
| 11 | Fase 2.4 mapa curricular del alumno | HECHO | #1354, #1436, #1444, #1447, #1450 (A1 a A4), `CurriculumMap.jsx`, `TabPlanDeEstudio.jsx` |

Extras ya entregados que la spec no pedía: calendario del alumno (`AlumnoCalendario`), cambio de comisión propio desde Trámites (#1295), proyección de egreso, equivalencias, Mis certificados.

## 2. Lo que falta

Una sola brecha, de producto y opcional:

- **«De tu interés» y «Ver todos los cursos» en Inicio.** La spec de Fase 1 los pedía (tarjetas sugeridas + link a `/catalogo?tab=cursos`). En el código no están: Inicio solo tiene un link a Mis cursos y el catálogo vive en la barra superior («Oferta académica»). La propia spec decía «placeholder», así que no es un faltante funcional.

### Rebanada E2-R1 (opcional) — Bloque «Cursos para vos» en Inicio del alumno
- **Tipo:** B (cambia una pantalla). Necesita mockup + `ux-advisor`. **Tamaño:** S. **Depende de:** nada.
- **Alcance:** un bloque chico debajo de Novedades con 3 cursos del catálogo que el alumno no cursa (orden por fecha de inicio más próxima) y el link «Ver todos los cursos» a `/catalogo?tab=cursos`. Sin backend nuevo: reusa `useCatalogo`. Si Gabriel prefiere no sumar el bloque, se descarta y queda solo el link.
- **Criterios de aceptación:**
  1. Given un alumno con cursos abiertos en el catálogo que no cursa, when entra a Inicio, then ve hasta 3 tarjetas de esos cursos y ninguna de uno en el que ya está inscripto.
  2. Given el alumno toca «Ver todos los cursos», when navega, then llega a `/catalogo?tab=cursos`.
  3. Given que no hay cursos abiertos, when entra a Inicio, then el bloque no se muestra (sin hueco ni «undefined»).
  4. Given el catálogo falla al cargar, when entra a Inicio, then el resto de Inicio carga normal y el bloque se oculta.

## 3. Tareas de documentación (sin código, para el coordinador)

- Actualizar la nota de la épica: Fases 1 a 4 en ✅, estado «cumplida».
- Subir `done` de E2 en `.github/epic-board.json` al total (el hueco es de etiquetado, no de trabajo).
- Marcar «Spec 7B Opciones» como resuelta: se resolvió con la opción recomendada (redirigir a Mi perfil).

## 4. Preguntas para Gabriel

1. **¿Querés el bloque «Cursos para vos» en Inicio?** Recomiendo **no**: el catálogo ya está en la barra superior y el bloque sería «una segunda forma de hacer lo mismo»; alcanza con cerrar la épica. Si decís que sí, se hace E2-R1 con mockup.

## 5. Recomendación

**Cerrar la épica E2** (con tu palabra) y abrir E2-R1 solo si respondés que sí a la pregunta 1.
