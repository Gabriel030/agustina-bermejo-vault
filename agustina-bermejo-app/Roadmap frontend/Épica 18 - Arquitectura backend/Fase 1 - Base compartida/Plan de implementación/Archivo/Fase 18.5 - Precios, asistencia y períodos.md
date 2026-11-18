---
proyecto: agustina-bermejo-app
tipo: spec de fase
estado: diseñada, no implementada
---

> [!warning] Archivada (7-oct-2026): fase mergeada, es historia; las reglas de negocio viven en el Registro. Vigente: [[Plan de implementación - Base compartida]], [[Registro de decisiones de facturación]]

# Fase 18.5 — Precios, asistencia y períodos

Parte de [[Plan de implementación - Base compartida]]. Leer también sus "Convenciones
compartidas", sobre todo el **contrato JSON**.

## Depende de

- [[Fase 18.1 - Value Objects compartidos]]: `Money`, `Percentage`, `DateRange`.
- [[Fase 18.4 - Billing con Money]]: el `formatMoney` del front y el borde billing ↔
  precios, que esta fase cierra.
- **`fix/teaching-evaluation` y `fix/academic-structure` mergeados** (sesión de Roadmap).
  Tocan B7, B11 y B14, que son los mismos archivos de asistencia y períodos.
- **Datos de `max_absence_percentage` validados:** no hay producción, y las únicas fuentes
  (tests y seed de demo, `DemoAcademicOfferSeeder:377` y `:479`) cargan `25.0` en puntos.
  El seed de demo está sin commitear en el worktree `priceless-nash-4d951c`: esta fase
  lo adapta a `Percentage.ofPoints`.
- **Queda sin resolver al terminar:** que el máximo de inasistencias se pueda configurar
  desde una pantalla (B12). Hace falta una decisión de producto; esta fase deja el tipo
  listo para cuando exista el endpoint.

## Qué resuelve (funcional)

Tres cosas que hoy se leen mal o dependen de adivinar:

1. **Precios de carreras y cursos** (`Course.price`, `Program.price`,
   `Program.enrollmentFeeAmount`) sin moneda. El catálogo y la gestión académica los
   muestran con su propio formato: `CursoDetalle.jsx:125` arma `$` + `toLocaleString`.
2. **Porcentajes de asistencia en dos escalas.** El riesgo de quedar libre viaja en puntos
   (`AttendanceRiskCalculator:60`, desde #124). El roster, el historial y el resumen por
   materia viajan en fracción (`SectionRosterBuilder:70`). El front multiplica por 100 en
   unos lados y no en otros, y adivina con `rawMax > 1 ? rawMax / 100 : rawMax`
   (`SeccionAsistencia.jsx:105`).
3. **Períodos lectivos** que aceptan fin antes del inicio (B14, en arreglo en
   `fix/academic-structure`). La regla "inscripción abierta" está duplicada en
   `TermResponse:28-29` y en `SubjectSectionEnrollmentService`.

Criterios de aceptación:

- Dado el catálogo, cuando el aspirante abre una carrera o un curso, entonces los precios
  viajan como `{ amount, currency }` y se muestran con `formatMoney`.
- Dado cualquier endpoint de asistencia, cuando devuelve un porcentaje, entonces el campo
  termina en `Percent` y está en puntos de 0 a 100: `attendancePercent`,
  `absencePercent`, `maxAbsencePercent`.
- Dada una comisión con máximo de inasistencias del 25% y un alumno con 2 ausencias sobre
  8 clases, cuando se calcula el riesgo, entonces `absencePercent` es 25 y no queda libre.
  Con 3 sobre 8 (37,5) queda libre.
- Dada una asistencia justificada, cuando se calcula cualquier porcentaje, entonces no
  cuenta como inasistencia (regla del 3 de octubre de 2026).
- Dado el front, entonces no queda ninguna heurística de escala: `rawMax > 1` desaparece.
- Dado un período con ventana de inscripción, cuando se pregunta si está abierta, entonces
  la respuesta sale de un único método del dominio.

## Patrón de diseño usado

- **Value Object**, reutilizado de 18.1: `Money` para precios, `Percentage` para
  porcentajes y `DateRange` (o su variante con hora) para el período.
- **Information Expert:** "¿la inscripción está abierta?" lo responde el objeto que tiene
  los datos (`Term` o su `EnrollmentWindow`), no un DTO ni un service.

## Entidades

| Entidad | Campo | Tipo nuevo |
|---|---|---|
| `Course` | `price` | `Money` (columnas `price`, `price_currency`) |
| `Program` | `price`, `enrollmentFeeAmount` | `Money` |
| `SubjectSection`, `CourseSubjectSection` | `maxAbsencePercentage` → `maxAbsenceRate` | `Percentage` |
| `Term` | `startDate` + `endDate` | rango con hora, obligatorio |
| `Term` | `enrollmentStart` + `enrollmentEnd` | `EnrollmentWindow` (ver abajo) |

`Term` usa `LocalDateTime` (`Term.java:30-43`), no `LocalDate`. Y la ventana de
inscripción puede tener los extremos en `null` (`TermResponse:28-29` lo contempla). Por eso:
- El período usa el rango con hora definido en 18.1.
- La ventana de inscripción es un Value Object propio, `EnrollmentWindow`, con extremos
  opcionales y `isOpenAt(LocalDateTime)`. Considera también el `TermEnrollmentOverride`
  que hoy tiene `Term`.

## Cálculo de porcentajes de asistencia

`AttendanceRiskCalculator`, `SectionRosterBuilder` y `AttendanceHistoryBuilder` calculan
con `Percentage.ratio(...)`. Qué estados cuentan como ausencia lo decide un único método.
Recomendación: `AttendanceStatus.countsAsAbsence()`, que es la propuesta G13 de la
revisión, adelantada acá porque esta fase la necesita. Justificada **no** cuenta.

## DTOs y contrato

| DTO | Hoy | Después |
|---|---|---|
| `AttendanceRiskResponse` | `porcentajeAusentismo` (puntos), `maxAbsencePercentage` | `absencePercent`, `maxAbsencePercent` |
| `RosterEntryResponse` | `attendancePercentage` (fracción) | `attendancePercent` |
| `AttendanceHistoryResponse` | `attendancePercentage` (fracción) | `attendancePercent` |
| `SubjectAttendanceSummaryResponse` | `attendancePercentage` (puntos) | `attendancePercent` |
| `CourseResponse`, `ProgramResponse`, `Create/Update*Request`, `CoursePricingResponse`, `ProgramPricingResponse` | `BigDecimal price`... | `Money` |
| `TermResponse` | `enrollmentOpen` calculado en el DTO | lo calcula `Term` |

`AttendanceRiskResponse.libre` (castellano) no se renombra en esta fase.

## Front (mismo PR)

- Asistencia: `SeccionAsistencia.jsx`, `DocenteTomarAsistencia.jsx`,
  `DirectorEgresoDetalle.jsx` y `hooks/useAlumno.js`. Leer siempre `...Percent` en puntos y
  mostrar con `Math.round(x)` + `%`. Borrar las multiplicaciones por 100 y la heurística.
- `DocenteTomarAsistencia.jsx` tiene `ESTADOS_QUE_CUENTAN_COMO_AUSENCIA = ['ABSENT', 'JUSTIFIED']`:
  si `fix/teaching-evaluation` no lo corrigió, se corrige acá. Mejor todavía: que el front
  no recalcule y use el porcentaje que manda el backend.
- Precios: `CursoDetalle.jsx`, `CursoWizard.jsx`, `CursoEditarDatos.jsx`,
  `DetalleCurso.jsx`, `DetalleCarrera.jsx`, `InscripcionWizard.jsx`, con `formatMoney`.

> **Nota (3 de octubre de 2026):** Gabriel definió la regla como **asistencia mínima del 70%
> con redondeo hacia arriba en cantidad de clases**. Esta fase solo cambia el tipo y la
> escala del dato. El cambio a `minAttendanceRate` y al cálculo por cantidad es de
> [[Fase Q - Paquetes de calidad transversal|Q9]]. Si Q9 se hace antes, esta fase migra
> directamente a `minAttendanceRate`.

## Migración

`V{N}__money_currency_pricing_and_percentages.sql`:

```sql
alter table course add column price_currency varchar(3);
update course set price_currency = 'ARS' where price is not null;
```

Igual para `program.price` y `program.enrollment_fee_amount`. Acá la moneda es nullable,
porque el precio también lo es; agregar un `check ((price is null) = (price_currency is null))`.

`max_absence_percentage` (hoy `float(53)` en puntos según Roadmap):

```sql
alter table program_section alter column max_absence_percentage type numeric(7,6)
    using (max_absence_percentage / 100)::numeric(7,6);
```

Igual para `course_section`. Agregar `check (max_absence_percentage between 0 and 1)`.
No hay producción y todas las fuentes conocidas usan puntos, así que dividir por 100 es
seguro. En local, si alguien tiene una base con una fracción cargada a mano, el check lo
detecta y la migración falla: en ese caso, recrear la base.

## Tests

- Riesgo: 2 de 8 con máximo 25% no queda libre; 3 de 8 queda libre; justificadas no
  suman; sin clases devuelve "no calculable".
- Roster e historial: `attendancePercent` en puntos; justificada cuenta como presente.
- Contrato JSON de los cuatro DTOs de asistencia y de los precios.
- `EnrollmentWindow.isOpenAt`: sin extremos, solo inicio, solo fin, antes, durante,
  después, con override.
- Migración: una comisión con 25 queda en 0,25 y se lee como 25 en la API.
- Front: los tests existentes de asistencia y catálogo, adaptados.

## Verificación

- [ ] Backend y front en verde (`verify`, lint y tests).
- [ ] `grep -rn "rawMax\|\* 100" frontend/src` sin restos de conversión de escala en
      asistencia.
- [ ] Seed de demo adaptado a `Percentage.ofPoints(25)` y a `Money`.
- [ ] A mano con perfil `demo`: `alumno.demo` ve 93% en una materia y 34% en otra, con
      riesgo de libre en la segunda; `docente.demo` ve el roster con los mismos porcentajes;
      `director.demo` ve el detalle de egreso con asistencia por materia coherente.
