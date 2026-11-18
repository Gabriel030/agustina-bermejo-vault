---
proyecto: agustina-bermejo-app
tipo: spec de implementación
epica: 28
fecha: 2026-11-05
estado: borrador para ejecutar
---

# 28-A D-L2 académico — spec de implementación

Ítems: DC-09, NT-01, MS-02, V-16, DC-05/06, AV-02, DC-08, V-15, AV-07, MS-05/10, ventana de justificación (D-L2-13), asistencia online manual (D-L2-14) y D-L2-03 (revertir nota final). Decisiones D-L2-01..14 de la nota de Épica 28 se respetan sin reabrir.

Convenciones: identificadores en inglés, cero comentarios en código nuevo, `@Transactional` solo en especialistas (R10), un caso de uso nunca llama a otro (R2), el controller solo inyecta casos de uso (R4). No se agrega ninguna línea al almacén congelado de ArchUnit ni a la línea base de `ModularityTest`. Rutas relativas a `backend/src/main/java/com/red_escuela/backend/` (BE) y `frontend/src/` (FE); tests en `backend/src/test/java/com/red_escuela/backend/` (BT).

## 0. Estado verificado en `develop` (commit 7711e138, 4-nov)

| Ítem | Estado real | Qué falta |
|---|---|---|
| DC-09 | **HECHO** (#516, commit 75b2c938): `V178__attendance_same_day_correction.sql`, `AttendanceCorrection` (entity), `AttendanceSameDayCorrectionPolicy`, `SectionAttendanceRecorder.saveRecordingOrCorrection`, front `DocenteTomarAsistencia.jsx`, test `AttendanceUseCaseTest`. | Solo el paquete 28A-0 (verificación y cierre en la nota). Sin código. |
| V-15 | **Backend HECHO** (#518, cb197b80): `UpdateAnnouncementRequest.notifyRecipients` (JSON `notify`), `UpdateAnnouncementService:68-80`. Front envía `notify` (`AvisoEditar.jsx:94`) pero la casilla arranca en `false` (`AvisoEditar.jsx:42`). | Paquete 28A-9: casilla tildada solo si cambia título, urgencia o fecha (D-L2-08). |
| V-07 / preferencias | #522 respeta preferencias; #530 oculta eventos sin emisor: `NotificationMatrix.jsx:31` `UNEMITTED_EVENTS = ['ACCOUNT_CREATED','GRADE_POSTED','INVOICE_GENERATED','EXAM_BOARD_REGISTERED']`. `NotificationEvent.GRADE_POSTED` existe (`identity/entity/NotificationEvent.java:11`). | NT-01 emite `GRADE_POSTED` y lo saca de la lista oculta. |
| DC-06 filtro `minAbsences` | Ya existe: `AttendanceController.java` `absence-report?minAbsences=` y `SectionRosterBuilder.sortByAbsences`. | Solo `maxAbsenceRate` y `remainingAbsences` en el roster. |
| MS-02 backend | Parcial: `GET /exam-boards` (DOCENTE filtra por tribunal vía `ExamBoardService.listForTribunalMember`), `GET /exam-boards/{id}/registrations` con DNI y nota final (`ExamBoardRegistrationSummaryResponse`), carga de FINAL por `POST /section-enrollments/{id}/grade-items` con `examBoardId` (solo DOCENTE), corrección de FINAL ya soportada (`GradeItemService.isFinalCorrection`). | Pantalla de mesas para docente (FE), revertir nota final, reprogramar/cancelar, acta. |
| Modalidad | No existe ningún campo de modalidad en el backend (grep `modality` sin resultados). | Asistencia online manual depende de MD-01 (paquete 28A-10). |
| Asignación preceptor-comisión | **No existe** (solo `StaffVisibilityPolicy`, `StaffRoleAssignmentPolicy`). | D-L2-12 "el preceptor ve solo sus comisiones" no se puede implementar sin modelo. Ver Preguntas abiertas Q-A1. |

Última migración en `develop`: `V179__section_shift_and_code.sql`. **Antes de crear cada migración**: `git fetch` y mirar el último `V*.sql` en `origin/develop` y `origin/master` y PRs abiertos. Abajo uso `V{N}`, `V{N+1}`... en el orden de merge; renumerar si otro PR tomó el número.

## 1. Mapa de paquetes, dependencias y archivos compartidos

| Paquete | Ítems | Esf. | Depende de | Archivos "calientes" (conflicto si corren juntos) |
|---|---|---|---|---|
| 28A-0 | DC-09 | XS | - | ninguno (solo nota Obsidian) |
| 28A-1 | Ajustes académicos del instituto (D-L2-04, D-L2-13) | S | - | `identity/entity/Institution.java`, `authorization-matrix.csv`, `contracts/openapi.json` |
| 28A-2 | DC-05, DC-06 | M | - | `attendance/dto/RosterEntryResponse.java`, `SectionRosterBuilder.java`, FE `DocenteComisionDetalle.jsx`, `DocenteTomarAsistencia.jsx` |
| 28A-3 | MS-05 + revertir decisión (D-L2-12) | M | - | `AttendanceChangeRequest*`, `AttendanceChangeRequestController.java`, FE `SolicitudesAsistencia.jsx`, `NotificationType.java`, `UserPreferenceEventResolver.java` |
| 28A-4 | DC-08 + ventana de justificación (D-L2-07, D-L2-13) | M-L | 28A-1 | `JustifyAttendanceService.java`, `AttendanceProofSubmitter.java`, `AttendanceController.java`, `BusinessDayCalendar.java`, FE `DocenteTomarAsistencia.jsx` |
| 28A-5 | NT-01 | L (dos mitades: BE y FE) | mockup liviano aprobado | `GradeItem.java`, `GradeItemService.java`, `GradeItemFinder.java`, `TeacherGradeGridBuilder.java`, `NotificationType.java`, `UserPreferenceEventResolver.java`, FE `TeacherGradeGrid.jsx`, `NotificationMatrix.jsx` |
| 28A-6 | **Decidido (5-nov): partido en 28A-6a (reprogramar/cancelar mesa, sin dependencia de 28A-5) y 28A-6b (revertir nota final D-L2-03, depende de 28A-5).** MS-02 + D-L2-03 (revertir final) + reprogramar/cancelar mesa | L | 28A-5 (tabla `grade_item_audit`) solo para 28A-6b, mockup | `ExamBoardController.java`, `ExamBoardService.java`, `ExamBoardStatus.java`, `GradeItemService.java`, `NotificationType.java`, FE `evaluation/routes.jsx`, layouts |
| 28A-7 | MS-10 acta imprimible | M | 28A-6 | `ExamBoardController.java` |
| 28A-8 | AV-02 acuse de lectura | M-L | mockup liviano | `AnnouncementRecipient.java`, `MeAnnouncementController.java`, `AnnouncementResponse.java`, FE `TablaAvisos.jsx`, `FilaAviso.jsx`, FE alumno (novedades) |
| 28A-9 | V-15 residual + V-16 | S | 28A-1 (para V-16) | FE `AvisoEditar.jsx`, `DocenteMisComisiones.jsx`, `lib/comisiones.js` |
| 28A-10 | AV-07 email de avisos urgentes | M | 28A-8 no; sí V-07 ya mergeado | `NotificationDeliveryRepository.java`, `EmailDeliveryDispatchJob`, `DeliveryCategory.java`, `AnnouncementEventsNotificationListener.java` |
| 28A-11 | Asistencia online manual | S | MD-01 (Modalidad) mergeado | FE `DocenteTomarAsistencia.jsx` |

Paralelismo seguro: {28A-1, 28A-3, 28A-5-BE, 28A-8-BE, 28A-10} entre sí (distintos módulos), salvo que **todos tocan `NotificationType.java` y `UserPreferenceEventResolver.java`** (un `switch` exhaustivo): mergear de a uno y rebasear; conflicto trivial pero seguro. `DocenteTomarAsistencia.jsx` lo tocan 28A-2, 28A-4, 28A-11: en serie (2 → 4 → 11). 28A-6 y 28A-7 después de 28A-5. Máximo 2 agentes con Maven a la vez.

**Trampa global: `NotificationType` y migraciones.** `UserPreferenceEventResolver.resolve` es un `switch` exhaustivo sobre `NotificationType` (`notification/UserPreferenceEventResolver.java`): cada tipo nuevo exige agregar su `case` o el build no compila. Verificar además si la columna `notification.type` tiene `check` en alguna migración (`grep -n "notification" backend/src/main/resources/db/migration/*.sql | grep -i check`); si lo tiene, la migración del paquete debe ampliarlo.

---

## Paquete 28A-0 — DC-09 ya implementado (verificación)

1. **Objetivo/terminado:** confirmar que la corrección del mismo día cumple D-L2-01 (libre hasta 23:59 del día de la clase, auditada, después exige `AttendanceChangeRequest`). Terminado = nota de Épica 28 marca DC-09 como hecho (#516) y los tests pasan.
2. **Prerrequisitos:** ninguno. Sin migración (ya existe V178).
3. **Checklist:**
   - [ ] Releer `attendance/service/AttendanceSameDayCorrectionPolicy.java` (condición: `attendance.getId()!=null && isRecordableByInstructor() && wasRecordedBy(instructor) && classDate == LocalDate.now(clock)`). Coincide con D-L2-01: no hay hora de corte distinta de medianoche.
   - [ ] Releer `attendance/service/SectionAttendanceRecorder.java` `saveRecordingOrCorrection`: registra `AttendanceCorrection(previousStatus, correctedStatus, correctedAt, correctedBy)`.
   - [ ] Editar la nota de Épica 28: fila DC-09 → "Hecho (#516)". Solo Obsidian.
4. **Tests existentes que lo cubren:** `BT/attendance/usecase/attendance/AttendanceUseCaseTest.java`, `FE/features/attendance/pages/DocenteTomarAsistencia.test.jsx`. No hay tests nuevos.
5. **Verificar:** `cd backend && ./mvnw -q test -Dtest=AttendanceUseCaseTest` (solo si se quiere reconfirmar).
6. **Toca:** nada del repo.
7. **Trampas:** la corrección de otro docente o de un día anterior sigue yendo por `POST /attendance/{id}/change-requests`. El auditado (`attendance_correction`) no se expone por API; si se quiere mostrar "corregida" en el historial es un ítem nuevo (Preguntas abiertas Q-A8).

---

## Paquete 28A-1 — Ajustes académicos del instituto (base de V-16 y de la ventana de justificación)

1. **Objetivo/terminado:** dos enteros configurables por instituto: `justificationDeadlineBusinessDays` (5 por defecto, D-L2-13) y `evaluationConfigDueDays` (15 por defecto, D-L2-04), con lectura para staff/docente y edición para Director. Terminado = `GET/PUT /institution/academic-settings` con matriz y tests verdes, y otros módulos pueden leerlo vía `identity.api`.
2. **Prerrequisitos:** ninguno. Migración `V{N}__institution_academic_settings.sql`. Decisión de diseño: columnas en la tabla `institution` existente (una fila por despliegue, infra separada por instituto) para no crear una entidad nueva.
3. **Checklist:**
   1. [ ] CREAR `backend/src/main/resources/db/migration/V{N}__institution_academic_settings.sql`:
      ```sql
      alter table institution add column justification_deadline_business_days integer not null default 5;
      alter table institution add column evaluation_config_due_days integer not null default 15;
      alter table institution add constraint ck_institution_justification_deadline
          check (justification_deadline_business_days between 0 and 60);
      alter table institution add constraint ck_institution_evaluation_config_due
          check (evaluation_config_due_days between 1 and 120);
      ```
   2. [ ] MODIFICAR `BE/identity/entity/Institution.java` (agregar al final de los campos):
      ```java
      @Column(name = "justification_deadline_business_days", nullable = false)
      private int justificationDeadlineBusinessDays = 5;

      @Column(name = "evaluation_config_due_days", nullable = false)
      private int evaluationConfigDueDays = 15;
      ```
   3. [ ] CREAR `BE/identity/api/InstitutionAcademicSettings.java`:
      ```java
      package com.red_escuela.backend.identity.api;

      public record InstitutionAcademicSettings(int justificationDeadlineBusinessDays, int evaluationConfigDueDays) {
          public static final InstitutionAcademicSettings DEFAULTS = new InstitutionAcademicSettings(5, 15);
      }
      ```
   4. [ ] CREAR `BE/identity/api/InstitutionAcademicSettingsReader.java` (`@Component`, sin interfaz, patrón de `api`):
      ```java
      @Component
      public class InstitutionAcademicSettingsReader {
          private final InstitutionRepository institutionRepository;
          public InstitutionAcademicSettingsReader(InstitutionRepository institutionRepository) { ... }
          @Transactional(readOnly = true)
          public InstitutionAcademicSettings read() {
              return institutionRepository.findAll().stream().findFirst()
                      .map(i -> new InstitutionAcademicSettings(i.getJustificationDeadlineBusinessDays(), i.getEvaluationConfigDueDays()))
                      .orElse(InstitutionAcademicSettings.DEFAULTS);
          }
      }
      ```
      Verificar que `identity/api/package-info.java` ya declara `@NamedInterface("api")` (los otros `api` de identity lo usan).
   5. [ ] CREAR `BE/identity/service/InstitutionAcademicSettingsWriter.java` (`@Service`, `@Transactional` en el método): `InstitutionAcademicSettings write(int justificationDeadlineBusinessDays, int evaluationConfigDueDays)`; lanza `InstitutionNotFoundException` (existe en `identity/exception/`) si no hay fila.
   6. [ ] CREAR `BE/identity/dto/AcademicSettingsRequest.java`:
      ```java
      public record AcademicSettingsRequest(
              @Min(0) @Max(60) int justificationDeadlineBusinessDays,
              @Min(1) @Max(120) int evaluationConfigDueDays) {}
      ```
      y `BE/identity/dto/AcademicSettingsResponse.java` con los mismos dos campos.
   7. [ ] CREAR casos de uso en `BE/identity/usecase/institution/`: `GetAcademicSettingsUseCase` (`AcademicSettingsResponse get()`) + `GetAcademicSettingsService` (`@UseCase`, usa `InstitutionAcademicSettingsReader`); `UpdateAcademicSettingsUseCase` (`AcademicSettingsResponse update(AcademicSettingsRequest request)`) + `UpdateAcademicSettingsService` (`@UseCase`, usa el Writer, **sin** `@Transactional`).
   8. [ ] MODIFICAR `BE/identity/controller/InstitutionController.java`: hoy inyecta `InstitutionRepository` (`InstitutionController.java` ya viola R4, está congelado; no empeorar). Para no tocar esa violación, CREAR un controller nuevo `BE/identity/controller/InstitutionAcademicSettingsController.java`:
      ```java
      @RestController
      @RequestMapping("/institution/academic-settings")
      public class InstitutionAcademicSettingsController {
          @GetMapping @PreAuthorize("hasAnyRole('DIRECTOR','ADMINISTRATIVO','PRECEPTOR','DOCENTE')")
          public AcademicSettingsResponse get() {...}
          @PutMapping @PreAuthorize("hasRole('DIRECTOR')")
          public AcademicSettingsResponse update(@Valid @RequestBody AcademicSettingsRequest request) {...}
      }
      ```
   9. [ ] MODIFICAR `backend/src/test/resources/security/authorization-matrix.csv` (cabecera `method,path,anonymous,ALUMNO,DOCENTE,PRECEPTOR,ADMINISTRATIVO,DIRECTOR,PLATFORM_ADMIN,ownership,body`):
      ```
      GET,/institution/academic-settings,DENY,DENY,ALLOW,ALLOW,ALLOW,ALLOW,DENY,,
      PUT,/institution/academic-settings,DENY,DENY,DENY,DENY,DENY,ALLOW,DENY,,"{""justificationDeadlineBusinessDays"":5,""evaluationConfigDueDays"":15}"
      ```
      Mantener el orden alfabético del archivo (insertar entre `/institutions` y lo que corresponda).
   10. [ ] Regenerar contrato: `contracts/openapi.json` (comando del repo: ver `docs/context/workflow.md`, sección contratos; si no está claro, `grep -rn "openapi.json" docs/context/workflow.md`).
   11. [ ] Regenerar `docs/api/error-catalog.md` (cambia la sección de idempotencia por el PUT/POST nuevos): `cd backend && ./mvnw test -Dtest=ErrorCatalogTest -Derror-catalog.write=true`.
   12. [ ] FE (puede quedar para una iteración posterior; el backend ya habilita V-16 y la ventana): CREAR `FE/features/identity/hooks/useAcademicSettings.js`:
      ```js
      export function useAcademicSettings() {
        return useQuery({ queryKey: ['institution', 'academic-settings'], queryFn: () => apiFetch('/institution/academic-settings') });
      }
      export function useUpdateAcademicSettings() {
        const queryClient = useQueryClient();
        return useMutation({
          mutationFn: (body) => apiFetch('/institution/academic-settings', { method: 'PUT', body: JSON.stringify(body) }),
          onSuccess: () => queryClient.invalidateQueries({ queryKey: ['institution', 'academic-settings'] }),
        });
      }
      ```
      La pantalla de edición del Director se decide con ux-advisor (Q-A2); no codificarla sin diseño aprobado.
4. **Tests:**
   - `BT/identity/api/InstitutionAcademicSettingsReaderTest.readReturnsDefaultsWhenNoInstitutionExists` (arrange: repo vacío; assert: `DEFAULTS`).
   - `...readReturnsStoredValues` (arrange: Institution con 3 y 30; assert: valores).
   - `BT/identity/usecase/institution/UpdateAcademicSettingsServiceTest.updatePersistsBothValues`.
   - `BT/identity/controller/InstitutionAcademicSettingsControllerIT.updateRejectsOutOfRangeValues` (60→61 y 0→0 evaluationConfigDueDays → 400 `VALIDATION_FAILED`).
   - La matriz la ejercitan `AuthorizationMatrixTest` y `AuthorizationMatrixCompletenessTest` (falla si falta fila).
5. **Verificar:** `cd backend && ./mvnw -q verify -Dtest='InstitutionAcademicSettings*,AuthorizationMatrix*Test,ErrorCatalogTest,ArchitectureTest,ModularityTest' -DfailIfNoTests=false`; CI local completo antes del PR: `cd backend && ./mvnw clean verify`.
6. **Toca:** `identity/**`, `authorization-matrix.csv`, `docs/api/error-catalog.md`, `contracts/openapi.json`.
7. **Trampas:** `ddl-auto=validate`: la migración debe coincidir exacto con las columnas. `Institution` es `@NamedInterface("model")`: agregar campos no rompe nada. `InstitutionController` (existente) lista con `InstitutionResponse.from`: no hace falta tocarlo. `InstitutionRepository` lo usan seeders; el default `nullable=false` con valor por defecto evita romper `InstitutionProvisioner`.

---

## Paquete 28A-2 — DC-05 pestaña Alumnos + DC-06 riesgo gradual

1. **Objetivo/terminado:** el docente ve, en el detalle de su comisión, una pestaña "Alumnos" (nombre, DNI, faltas, % de asistencia, riesgo) con resumen arriba, y al tomar asistencia ve "faltas X de Y permitidas" por fila. Solo riesgo de asistencia, solo de sus comisiones (D-L2-05). Terminado = tests de FE y BE verdes.
2. **Prerrequisitos:** ninguno. Sin migración. Pregunta abierta Q-A3 (cómo se calcula "permitidas"); se implementa la recomendación.
3. **Checklist (BE):**
   1. [ ] MODIFICAR `BE/attendance/dto/RosterEntryResponse.java` (hoy: `Long enrollmentId, Long studentId, String studentName, String dni, long absenceCount, Percentage attendancePercent, boolean atRisk`). Nuevo record:
      ```java
      public record RosterEntryResponse(
              Long enrollmentId, Long studentId, String studentName, String dni,
              long absenceCount, Percentage attendancePercent, boolean atRisk,
              long classesHeld, Percentage maxAbsenceRate, Integer remainingAbsences) {}
      ```
      `maxAbsenceRate` y `remainingAbsences` nullable (`@Schema(nullable = true)`); `remainingAbsences = null` si `maxAbsenceRate == null` o `classesHeld == 0`.
   2. [ ] MODIFICAR `BE/attendance/service/SectionRosterBuilder.java` `buildEntry(...)` (ya recibe `maxAbsenceRate`, `total`, `absenceCount`): 
      ```java
      Integer remaining = maxAbsenceRate == null || total == 0 ? null
              : (int) Math.max(0, maxAbsenceRate.fraction().multiply(BigDecimal.valueOf(total)).setScale(0, RoundingMode.FLOOR).longValue() - absenceCount);
      return new RosterEntryResponse(enrollmentId, student.getId(), fullName(person), person.getDni(),
              absenceCount, attendancePercent, atRisk, total, maxAbsenceRate, remaining);
      ```
   3. [ ] Buscar otros constructores de `RosterEntryResponse`: `grep -rn "new RosterEntryResponse" backend/src` (tests y `AttendanceExportService`) y ajustarlos.
   4. [ ] Regenerar `contracts/openapi.json`.
   5. [ ] Matriz: sin cambios (los endpoints `GET /program-sections/{id}/roster` y `/course-sections/{id}/roster` ya están y son DOCENTE-owner).
4. **Checklist (FE):**
   1. [ ] CREAR `FE/features/attendance/lib/attendanceRisk.js`:
      ```js
      export function riskLabel({ absenceCount, remainingAbsences, maxAbsenceRate }) {
        if (remainingAbsences == null) return `${absenceCount} faltas`;
        const permitted = absenceCount + remainingAbsences;
        return `${absenceCount} de ${permitted} faltas permitidas`;
      }
      export function riskLevel({ atRisk, remainingAbsences }) {
        if (atRisk) return 'danger';
        if (remainingAbsences != null && remainingAbsences <= 1) return 'warning';
        return 'ok';
      }
      ```
   2. [ ] MODIFICAR `FE/features/attendance/pages/DocenteTomarAsistencia.jsx:86`: reemplazar `{alumno.atRisk && <div ...>⚠ en riesgo de libre</div>}` por la línea `riskLabel(alumno)` con color según `riskLevel`. Cero texto extra (regla UI con poco texto): el detalle va en `title`/tooltip.
   3. [ ] CREAR `FE/features/attendance/components/TabAlumnos.jsx` (props `{ sectionId, type }`): usa `useRosterDeAsistencia(type, sectionId)` (ya existe en `FE/features/attendance/hooks/useDocenteAsistencia.js`; verificar el nombre exportado con `grep -n "export" ...`), tabla TanStack v8 (columnas: Alumno, DNI, Faltas, % asistencia, Riesgo) con `StatusPill`; fila de resumen con `StatCard`: inscriptos (`roster.length`), en riesgo (`roster.filter(r => r.atRisk).length`), notas pendientes (dato del grid: `useTeacherGradeGrid` en `FE/features/evaluation/hooks/useTeacherGradeGrid.js`, contar celdas sin nota), próximo parcial (fecha más cercana de la config, de `useEvaluationConfig`).
   4. [ ] MODIFICAR `FE/features/announcements/pages/DocenteComisionDetalle.jsx` (el detalle vive ahí; leer cómo maneja `?tab=`): agregar `<TabsTrigger value="alumnos">Alumnos</TabsTrigger>` y `{tab === 'alumnos' && <TabAlumnos .../>}`. Mockup liviano con ux-advisor antes de codificar (columna "Sí (liviano)" de la nota).
5. **Tests:**
   - BT `attendance/service/SectionRosterBuilderTest.remainingAbsencesIsFloorOfAllowedMinusAbsences` (arrange: maxAbsenceRate 25 %, 8 clases, 1 falta → permitidas 2, remaining 1).
   - `...remainingAbsencesIsZeroWhenOverTheLimit`, `...remainingAbsencesIsNullWithoutMaxRate`, `...remainingAbsencesIsNullWhenNoClassesHeld`.
   - FE `attendanceRisk.test.js`: `riskLabelShowsAbsencesOfPermitted`, `riskLevelIsWarningWhenOneAbsenceLeft`.
   - FE `TabAlumnos.test.jsx`: `rendersRosterRowsWithRiskMark`, `summaryCountsStudentsAtRisk`.
   - FE `DocenteTomarAsistencia.test.jsx`: `showsAbsencesOfPermittedPerRow` (ajustar tests que esperaban "en riesgo de libre").
6. **Verificar:** `cd backend && ./mvnw -q test -Dtest='SectionRosterBuilderTest,Attendance*Test,ArchitectureTest'`; `cd frontend && npx vitest run src/features/attendance src/features/announcements --pool=threads --maxWorkers=2 && npm run lint`; CI local: `./mvnw clean verify` + `npm run build`.
7. **Toca:** `attendance/dto/RosterEntryResponse.java`, `attendance/service/SectionRosterBuilder.java`, `AttendanceExportService` (si construye el record), `contracts/openapi.json`, FE `DocenteTomarAsistencia.jsx`, `DocenteComisionDetalle.jsx`, nuevos `TabAlumnos.jsx`, `attendanceRisk.js`.
8. **Trampas:** `Percentage` es un record con `fraction()` (`shared/domain/Percentage.java:8`); el DTO de `Percentage` en `dto` debe terminar en `Percent` o `Rate` (regla ArchUnit): `maxAbsenceRate` cumple. `absenceCount` cuenta ABSENT + JUSTIFICATION_PENDING (`AttendanceStatus.countsAsAbsence`); JUSTIFIED no es falta. El docente ya está restringido a su comisión por `AttendanceSectionAccess.requireOwn*`; no agregar riesgo de deserción (D-L2-05).

---

## Paquete 28A-3 — MS-05 motivo de rechazo + revertir decisión (7 días)

1. **Objetivo/terminado:** al rechazar una corrección de asistencia el motivo es obligatorio, se guarda, viaja en la notificación al docente y se ve en "Mis solicitudes"; y una decisión (aprobar/rechazar) puede revertirse hasta 7 días corridos después, con registro. Terminado = tests BE/FE y contrato actualizados.
2. **Prerrequisitos:** ninguno. Migración `V{N}__attendance_change_request_rejection_and_revert.sql`. La parte "el preceptor ve solo sus comisiones" queda FUERA (Q-A1).
   Decidido (5-nov): QA1, el preceptor está a cargo de una carrera o curso; cierra Q-A1 (falta definir el modelo de asignación para filtrar por ahí).
3. **Checklist (BE):**
   1. [ ] CREAR migración:
      ```sql
      alter table attendance_change_request add column rejection_reason varchar(500);
      create table attendance_change_request_revert (
          id bigint generated by default as identity primary key,
          request_id bigint not null references attendance_change_request (id),
          reverted_by_id bigint not null references person (id),
          reverted_at timestamp(6) not null,
          reason varchar(500) not null,
          reverted_decision varchar(20) not null
      );
      create index ix_acr_revert_request on attendance_change_request_revert (request_id);
      ```
      Antes: `grep -n "attendance_change_request" backend/src/main/resources/db/migration/*.sql` por si `status` tiene `check`; no se agrega estado nuevo (revertir vuelve a `PENDING`), así que no hace falta tocarlo.
   2. [ ] MODIFICAR `BE/attendance/entity/AttendanceChangeRequest.java`: `@Column(name = "rejection_reason", length = 500) private String rejectionReason;` y método de dominio:
      ```java
      public void reject(Person decidedBy, LocalDateTime at, String reason) {
          status = AttendanceChangeRequestStatus.REJECTED;
          approvedBy = decidedBy;
          approvedAt = at;
          rejectionReason = reason;
      }
      public AttendanceChangeRequestStatus reopen() {
          AttendanceChangeRequestStatus decided = status;
          status = AttendanceChangeRequestStatus.PENDING;
          approvedBy = null;
          approvedAt = null;
          rejectionReason = null;
          return decided;
      }
      ```
   3. [ ] CREAR `BE/attendance/entity/AttendanceChangeRequestRevert.java` (`@Entity @Table(name="attendance_change_request_revert")`, campos `id, request (ManyToOne LAZY), revertedBy (Person), revertedAt (LocalDateTime), reason, revertedDecision (AttendanceChangeRequestStatus, EnumType.STRING)`) y `BE/attendance/repository/AttendanceChangeRequestRevertRepository.java` (`JpaRepository<AttendanceChangeRequestRevert, Long>`).
   4. [ ] CREAR `BE/attendance/dto/RejectAttendanceChangeRequestRequest.java`: `public record RejectAttendanceChangeRequestRequest(@NotBlank @Size(max = 500) String reason) {}` y `RevertAttendanceChangeDecisionRequest` idéntico.
   5. [ ] MODIFICAR `BE/attendance/dto/AttendanceChangeRequestResponse.java`: agregar `String rejectionReason, String decidedByName, LocalDateTime decidedAt, boolean revertible` al final del record y a `from(...)` (firma nueva: agregar parámetros `String decidedByName, boolean revertible`). `decidedByName` = nombre completo de `approvedBy`.
   6. [ ] CREAR `BE/attendance/command`: `BE/attendance/usecase/attendancechangerequest/RejectAttendanceChangeRequestCommand.java` (`record(Long requestId, String reason)`) y `RevertAttendanceChangeDecisionCommand` (`record(Long requestId, String reason)`). MODIFICAR `RejectAttendanceChangeRequestUseCase`: `AttendanceChangeRequest reject(RejectAttendanceChangeRequestCommand command);` y `RejectAttendanceChangeRequestService` para llamar `request.reject(currentPersonService.resolveCurrentPerson(), ApplicationTime.now(), command.reason())` (quitar los setters sueltos).
   7. [ ] CREAR `BE/attendance/service/AttendanceDecisionRevertWindowPolicy.java`:
      ```java
      @Service
      public class AttendanceDecisionRevertWindowPolicy {
          public static final int WINDOW_DAYS = 7;
          private final Clock clock;
          public AttendanceDecisionRevertWindowPolicy(Clock clock) { this.clock = clock; }
          public boolean isOpen(AttendanceChangeRequest request) {
              return request.getApprovedAt() != null
                      && !request.getApprovedAt().plusDays(WINDOW_DAYS).isBefore(LocalDateTime.now(clock));
          }
      }
      ```
   8. [ ] CREAR especialista `BE/attendance/service/AttendanceChangeDecisionReverter.java` (`@Service`, `@Transactional` en `AttendanceChangeRequest revert(Long requestId, Person revertedBy, String reason)`): carga con `AttendanceChangeRequestFinder.findOrThrow`; si `status == PENDING` → `InvalidAttendanceChangeRequestStateException` (existe); si `!windowPolicy.isOpen` → `AttendanceChangeRevertWindowExpiredException`; si `status == APPROVED` y `attendance.getStatus() != request.getRequestedStatus()` → `AttendanceChangeRevertConflictException` (el estado cambió después); si APPROVED, `attendance.applyApprovedChange(request.getPreviousStatus())` + `attendanceRepository.save` + publicar `AttendanceStatusChangedEvent.of(attendance)`; `decided = request.reopen()`; guardar fila `AttendanceChangeRequestRevert`.
   9. [ ] CREAR excepciones en `BE/attendance/exception/`: `AttendanceChangeRevertWindowExpiredException extends ConflictException`, `AttendanceChangeRevertConflictException extends ConflictException` (códigos derivados: `ATTENDANCE_CHANGE_REVERT_WINDOW_EXPIRED`, `ATTENDANCE_CHANGE_REVERT_CONFLICT`). Copiar la forma de `InvalidAttendanceChangeRequestStateException` (constructor con id, mensaje interno).
   10. [ ] CREAR `RevertAttendanceChangeDecisionUseCase` (`AttendanceChangeRequest revert(RevertAttendanceChangeDecisionCommand command)`) + `RevertAttendanceChangeDecisionService` (`@UseCase`, llama al reverter con `currentPersonService.resolveCurrentPerson()`, sin `@Transactional`).
   11. [ ] MODIFICAR `BE/attendance/controller/AttendanceChangeRequestController.java`: `reject(@PathVariable Long id, @Valid @RequestBody RejectAttendanceChangeRequestRequest request)`; nuevo `@PostMapping("/attendance/change-requests/{id}/revert") @PreAuthorize("hasRole('PRECEPTOR') or hasRole('ADMINISTRATIVO')")`. Ampliar `listByStatus` a `hasRole('PRECEPTOR') or hasRole('ADMINISTRATIVO') or hasRole('DIRECTOR')` (D-L2-12: el director ve toda la cola) y agregar el estado `status` `REJECTED/APPROVED` ya soportado por `findByStatus`.
   12. [ ] Evento y notificación: MODIFICAR `BE/attendance/events/AttendanceChangeRequestRejectedEvent.java` agregando `String rejectionReason` al final del record y a `rejectedFor`; MODIFICAR `BE/notification/AttendanceChangeRequestRejectedNotification.java` (agregar `String rejectionReason`; `message()` pasa a `AttendanceChangeRequestMessage.of(..., "rechazada") + ". Motivo: " + rejectionReason`) y `AttendanceChangeRequestNotificationListener.notifyRejected` (pasar `event.rejectionReason()`). `InAppNotificationChannel.abbreviateToColumnLength` ya trunca.
   13. [ ] Matriz (`authorization-matrix.csv`): MODIFICAR fila `GET,/attendance/change-requests` → `DENY,DENY,DENY,ALLOW,ALLOW,ALLOW,DENY`; MODIFICAR fila reject con body: `POST,/attendance/change-requests/{id}/reject,DENY,DENY,DENY,ALLOW,ALLOW,DENY,DENY,,"{""reason"":""Motivo suficiente""}"`; AGREGAR `POST,/attendance/change-requests/{id}/revert,DENY,DENY,DENY,ALLOW,ALLOW,DENY,DENY,,"{""reason"":""Motivo suficiente""}"`.
   14. [ ] Regenerar `contracts/openapi.json` y `docs/api/error-catalog.md` (`./mvnw test -Dtest=ErrorCatalogTest -Derror-catalog.write=true`).
5. **Checklist (FE):**
   1. [ ] MODIFICAR `FE/features/attendance/hooks/useSolicitudesAsistencia.js`: mutación de rechazo con `body: JSON.stringify({ reason })`; nueva mutación `useRevertirDecision` → `POST /attendance/change-requests/${id}/revert`.
   2. [ ] MODIFICAR `FE/features/attendance/pages/SolicitudesAsistencia.jsx`: diálogo de rechazo con `Textarea` obligatorio (mismo patrón que el rechazo de justificaciones de la misma página); pestañas Pendientes/Resueltas con `decidedByName`, `decidedAt`, `rejectionReason`; botón "Revertir" visible si `revertible` (diálogo con motivo). Traducir `ATTENDANCE_CHANGE_REVERT_WINDOW_EXPIRED` ("Pasaron más de 7 días, ya no se puede revertir") y `ATTENDANCE_CHANGE_REVERT_CONFLICT` ("La asistencia cambió después de esta decisión").
   3. [ ] MODIFICAR la vista del docente "Mis solicitudes" (donde se usa `GET /me/attendance-change-requests`: `grep -rn "attendance-change-requests" FE/`) para mostrar `rejectionReason`.
6. **Tests:**
   - BT `attendance/usecase/attendancechangerequest/RejectAttendanceChangeRequestServiceTest.rejectStoresReasonAndPublishesItInTheEvent`.
   - `AttendanceChangeDecisionReverterTest`: `revertApprovedRestoresPreviousStatus`, `revertRejectedReopensRequest`, `revertFailsAfterSevenDays` (Clock fijo en día 8), `revertSucceedsOnDaySeven`, `revertFailsWhenAttendanceStatusChangedMeanwhile`, `revertWritesAuditRow`.
   - `AttendanceChangeRequestControllerIT.rejectWithoutReasonReturnsValidationFailed`.
   - BT `notification/AttendanceChangeRequestNotificationListenerTest.rejectedNotificationIncludesReason`.
   - FE `SolicitudesAsistencia.test.jsx`: `rejectRequiresReason`, `showsDecidedByAndReasonInResolvedTab`, `revertButtonHiddenWhenNotRevertible`.
7. **Verificar:** `cd backend && ./mvnw -q test -Dtest='AttendanceChangeDecisionReverterTest,Reject*Test,AttendanceChangeRequest*,AuthorizationMatrix*Test,ErrorCatalogTest,ArchitectureTest,ModularityTest'`; FE `npx vitest run src/features/attendance && npm run lint`; CI local completo.
8. **Toca:** `attendance/{entity,dto,events,service,usecase/attendancechangerequest,controller,exception}`, `notification/AttendanceChangeRequest*`, matriz, catálogo, openapi, FE `features/attendance/**`.
9. **Trampas:** el endpoint `reject` pasa a exigir cuerpo: el front debe mandarlo en el mismo PR (sino 400). `approvedBy/approvedAt` hoy se usan también para rechazadas (nombres engañosos; no renombrar). `AttendanceChangeRequestApprovedEvent` no cambia. `@Transactional` solo en el Reverter (R10). `AttendanceChangeRequestResponse.from` tiene un único call-site en el controller (`toResponse`) — verificar con grep.

---

## Paquete 28A-4 — DC-08 justificar desde el docente + ventana de justificación (D-L2-07, D-L2-13)

1. **Objetivo/terminado:** (a) el docente carga una justificación con comprobante desde Tomar asistencia y queda `JUSTIFICATION_PENDING` (la decisión es del preceptor); (b) la presentación de una justificación (alumno o docente) solo se acepta dentro de `justificationDeadlineBusinessDays` días hábiles desde la clase; el preceptor/administrativo puede justificar fuera de plazo como excepción con motivo.
2. **Prerrequisitos:** 28A-1 mergeado (lee `InstitutionAcademicSettingsReader`). Sin migración.
3. **Hecho verificado:** hoy `POST /attendance/{id}/justify` (`AttendanceController.java`, `JustifyAttendanceService.java`) deja la asistencia directo en `JUSTIFIED` aunque lo invoque un DOCENTE, y el comprobante exige una clave ya almacenada (`JustificarAsistenciaRequest.STORED_PROOF_KEY` = `students/\d+/...`). El alumno sube multipart en `POST /me/attendance/{id}/justify` (`MeAcademicRecordController.java:60`) que termina en `AttendanceProofSubmitter.submitProof` → `JUSTIFICATION_PENDING`. Para respetar D-L2-07 el camino del docente cambia a pendiente.
4. **Checklist (BE):**
   1. [ ] MODIFICAR `BE/academicstructure/api/BusinessDayCalendar.java`: agregar
      ```java
      default LocalDate nthBusinessDayAfter(LocalDate date, int position) {
          if (position < 0) {
              throw new IllegalArgumentException("position must not be negative");
          }
          int found = 0;
          LocalDate day = date;
          while (found < position) {
              day = day.plusDays(1);
              if (isBusinessDay(day)) {
                  found++;
              }
          }
          return day;
      }
      ```
   2. [ ] CREAR `BE/attendance/service/JustificationDeadlinePolicy.java` (`@Service`; inyecta `InstitutionAcademicSettingsReader` (identity.api), `BusinessDayCalendar` (academicstructure.api), `Clock`):
      ```java
      public boolean isWithinDeadline(LocalDate classDate)
      public LocalDate deadlineOf(LocalDate classDate)
      ```
      `deadlineOf = calendar.nthBusinessDayAfter(classDate, settings.read().justificationDeadlineBusinessDays())`; `isWithinDeadline = !LocalDate.now(clock).isAfter(deadlineOf)`.
   3. [ ] CREAR `BE/attendance/exception/JustificationDeadlineExpiredException.java extends ConflictException` (`JUSTIFICATION_DEADLINE_EXPIRED`).
   4. [ ] MODIFICAR `BE/attendance/api/AttendanceProofSubmitter.java` (alumno): inyectar `JustificationDeadlinePolicy`; en `submitProof`, después del chequeo `ABSENT`: `if (!deadlinePolicy.isWithinDeadline(attendance.getClassDate())) throw new JustificationDeadlineExpiredException(attendanceId);`. Es una clase de `api`: puede usar un especialista del mismo módulo (R5 solo veta usecase/controller).
   5. [ ] MODIFICAR `BE/attendance/dto/JustificarAsistenciaRequest.java`: agregar `String exceptionReason` (nullable, máx 500; validar en `requireValidLimits`).
   6. [ ] MODIFICAR `BE/attendance/usecase/attendance/JustifyAttendanceCommand.java` (hoy `(attendanceId, instructorIdIfDocente, reason, attachmentUrl)`): agregar `boolean teacher` o derivarlo de `instructorIdIfDocente != null`; y `String exceptionReason`. Lógica en `JustifyAttendanceService.justify` (reemplazar el bloque de seteo):
      - docente (`instructorIdIfDocente != null`): exige plazo vigente (si no, `JustificationDeadlineExpiredException`); deja `JUSTIFICATION_PENDING`, `justificationReason`, `justificationAttachmentUrl`, limpia `justificationRejectionReason/At`; NO setea `justifiedBy/justifiedAt` (los setea quien aprueba).
      - preceptor/administrativo: si fuera de plazo exige `exceptionReason` no vacío (si falta → `InvalidJustificationInputException`) y lo anexa: `justificationReason = reason + " [Excepción fuera de plazo: " + exceptionReason + "]"` truncado a 500; deja `JUSTIFIED` como hoy.
      Mantener `AttendanceStatusChangedEvent.of(saved)`.
   7. [ ] Subida de comprobante por el docente (D-L2-07): CREAR `BE/attendance/dto/` ninguno; el docente usa un endpoint multipart nuevo: `POST /attendance/{id}/justification-proof` (`consumes = MULTIPART_FORM_DATA_VALUE`, `@PreAuthorize("hasRole('DOCENTE')")`, params `@RequestParam(required=false) String reason`, `@RequestPart MultipartFile proof`). Caso de uso `SubmitTeacherAttendanceProofUseCase.submit(SubmitTeacherAttendanceProofCommand(attendanceId, instructorId, reason, proof))` en `BE/attendance/usecase/attendance/`. El almacenamiento usa `FileStorageService` (`shared/storage`), que `attendance` puede usar (`shared` es abierto). Especialista `BE/attendance/service/TeacherAttendanceProofRecorder.java` (`@Service`, `@Transactional`): valida pertenencia con `AttendanceFinder.findOrThrowOwnedBy(attendanceId, instructorId)`, valida tipo PDF/JPEG (igual que `AcademicRecordAttendanceProofRecorder`: `UnsupportedFileTypeException`), guarda con `fileStorageService.store(studentId, "justificaciones-asistencia", proof)` donde `studentId` sale de la asistencia (`enrollment.getStudent().getId()`), aplica plazo, setea `JUSTIFICATION_PENDING`. **Reusar `JUSTIFICATION_PENDING` semantics de `AttendanceProofSubmitter`**: extraer al especialista la mutación común (campos) para no duplicar; no llamar a un caso de uso desde otro (R2).
   8. [ ] MODIFICAR el endpoint JSON existente `POST /attendance/{id}/justify` para DOCENTE: se mantiene por compatibilidad pero, con el cambio del paso 6, queda pendiente. Decisión recomendada: restringirlo a PRECEPTOR/ADMINISTRATIVO y que el docente use solo el multipart. Matriz:
      - `POST,/attendance/{id}/justify,DENY,DENY,DENY,ALLOW,ALLOW,DENY,DENY,,"{""reason"":""Motivo suficiente""}"` (se quita OWNER de DOCENTE y el `ownership`), y `@PreAuthorize("hasRole('PRECEPTOR') or hasRole('ADMINISTRATIVO')")`. Quitar `resolveInstructorIdIfTeacher()` del `justify` y el comando.
      - AGREGAR `POST,/attendance/{id}/justification-proof,DENY,DENY,OWNER,DENY,DENY,DENY,DENY,attendance-section-instructor,` (ver `AuthorizationMatrixOwnershipTest` para el tipo `attendance-section-instructor` ya existente en la fila de `justify`). **Multipart**: revisar cómo la matriz manda cuerpos multipart (`MatrixRequestFactory`); si no soporta multipart, documentar la fila en la excepción que ya use `/me/attendance/{id}/justify` (fila 166: ver su manejo) antes de decidir.
   9. [ ] Exponer el plazo al front: MODIFICAR `BE/attendance/dto/AttendanceResponse.java` agregando `LocalDate justificationDeadline` y `boolean justifiable`; calcular en `AttendanceResponse.from(Attendance, LocalDate deadline)` (nuevo parámetro) — hay varios call-sites (`grep -rn "AttendanceResponse.from" backend/src`). Alternativa más barata: devolver el plazo en `ClassSessionResponse`. Elegir `AttendanceHistoryResponse`/roster es excesivo; recomendado: sumar `justificationDeadline` solo a `AttendanceResponse` y calcularlo en `AttendanceHistoryBuilder`.
   10. [ ] Roster: marcar justificaciones presentadas — `RosterEntryResponse` no trae estado por clase; DC-08 pide "ver justificaciones presentadas en el roster (`JUSTIFICATION_PENDING`/`JUSTIFIED`)": ya viaja en el historial (`AttendanceHistoryResponse`, estados por celda) y `DocenteTomarAsistencia.jsx:35-36` define los chips; solo falta el botón. No hay cambio de backend para esto.
   11. [ ] Regenerar `contracts/openapi.json`, `docs/api/error-catalog.md`.
5. **Checklist (FE):**
   1. [ ] MODIFICAR `FE/features/attendance/hooks/useDocenteAsistencia.js`: `useJustificarAusencia` → `FormData` con `proof` y `reason`, `apiFetch('/attendance/${id}/justification-proof', { method: 'POST', body: formData })` (verificar que `apiFetch` no fuerce `Content-Type` JSON con FormData: `FE/api/client.js`).
   2. [ ] CREAR `FE/features/attendance/components/JustificarAusenciaDialog.jsx`: campos motivo (`Textarea`, máx 500), archivo (PDF/JPG), vence el `justificationDeadline`; botón deshabilitado si `!justifiable` con tooltip del plazo.
   3. [ ] MODIFICAR `FE/features/attendance/pages/DocenteTomarAsistencia.jsx`: en la celda ABSENT mostrar acción "Justificar" que abre el diálogo (mockup liviano con ux-advisor: Sí). Traducir `JUSTIFICATION_DEADLINE_EXPIRED` ("Venció el plazo para justificar esta falta").
   4. [ ] Vista del alumno (justificar en `SeccionAsistencia.jsx`): traducir el mismo código.
   5. [ ] Vista del preceptor (`SolicitudesAsistencia.jsx`): si algún alta de justificación fuera de plazo por el preceptor aplica, campo "Motivo de la excepción" cuando la falta superó el plazo.
6. **Tests:**
   - BT `academicstructure/api/BusinessDayCalendarTest.nthBusinessDayAfterSkipsWeekendsAndHolidays` (viernes + 1 → lunes; feriado lunes → martes), `...positionZeroReturnsSameDate`.
   - BT `attendance/service/JustificationDeadlinePolicyTest.withinDeadlineOnTheLastBusinessDay`, `...expiredTheDayAfter`, `...usesInstitutionConfiguredDays`.
   - BT `attendance/api/AttendanceProofSubmitterTest.submitProofFailsAfterDeadline`.
   - BT `attendance/usecase/attendance/JustifyAttendanceServiceTest.preceptorJustifyAfterDeadlineRequiresExceptionReason`, `...preceptorJustifyInTimeLeavesJustified`.
   - BT `attendance/usecase/attendance/SubmitTeacherAttendanceProofServiceTest.teacherProofLeavesAttendancePending`, `...teacherCannotSubmitForOtherSectionAttendance`, `...rejectsNonPdfOrJpeg`, `...failsAfterDeadline`.
   - FE `JustificarAusenciaDialog.test.jsx`: `submitsFileAndReason`, `disablesWhenNotJustifiable`; `DocenteTomarAsistencia.test.jsx`: `opensJustifyDialogFromAbsentCell`.
7. **Verificar:** `cd backend && ./mvnw -q test -Dtest='BusinessDayCalendarTest,JustificationDeadlinePolicyTest,AttendanceProofSubmitterTest,JustifyAttendanceServiceTest,SubmitTeacherAttendanceProofServiceTest,AuthorizationMatrix*Test,ErrorCatalogTest,ArchitectureTest,ModularityTest'`; FE `npx vitest run src/features/attendance && npm run lint`; CI local completo.
8. **Toca:** `academicstructure/api/BusinessDayCalendar.java`, `attendance/{api,service,usecase,controller,dto,exception}`, matriz, catálogo, openapi, FE `features/attendance/**`.
9. **Trampas:** `attendance` depende de `identity.api` y `academicstructure.api` (capas inferiores: permitido); no importar `Institution` directo. `HolidayBusinessDayCalendar` es la implementación (`academicstructure/service`); inyectar la interfaz `BusinessDayCalendar` (es la excepción de interfaz documentada solo para `*Port`; verificar que `BusinessDayCalendar` ya está en `api` y que ya es consumido por `notification` → no genera violación nueva). La clave del comprobante que acepta `JustificarAsistenciaRequest` solo admite `pdf|jpg|png` bajo `students/{id}/`; el multipart del docente guarda con el mismo `FileStorageService.store(studentId, ...)`. Hay tests que esperan `JUSTIFIED` tras `justify` de docente: ajustarlos (`AttendanceStaffRulesIT`). Si `ClassSession` online no tiene fecha de clase igual a `classDate`, el plazo igual cuenta desde `classDate`.

---

## Paquete 28A-5 — NT-01 publicar notas y avisar al alumno

1. **Objetivo/terminado:** las notas que carga el docente quedan en borrador; el docente usa "Publicar notas" y el alumno recibe una notificación (evento `GRADE_POSTED`) y recién entonces ve las notas; corregir una nota ya publicada exige motivo, queda auditada y se re-notifica. Terminado = BE+FE con tests, `GRADE_POSTED` visible en preferencias.
2. **Prerrequisitos:** mockup liviano aprobado (columna Mockup = "Sí (liviano)"). Migración `V{N}__grade_item_publication_and_audit.sql`. Decisiones tomadas: D-L2-02. Defaults recomendados para huecos (Q-A4): corrección de nota publicada se re-publica sola con aviso; notas FINAL cargadas por mesa (con `examBoardId`) se publican al cargarse.
3. **Checklist (BE):**
   1. [ ] CREAR migración (tipo de `score`: copiar el de `grade_item.score` en la migración que creó la tabla: `grep -ln "grade_item" backend/src/main/resources/db/migration/*.sql | head`):
      ```sql
      alter table grade_item add column published_at timestamp(6);
      alter table grade_item add column published_by_id bigint references person (id);
      update grade_item set published_at = coalesce(date, now()) where published_at is null;
      create table grade_item_audit (
          id bigint generated by default as identity primary key,
          grade_item_id bigint not null references grade_item (id),
          previous_score <mismo tipo que grade_item.score>,
          new_score <mismo tipo>,
          reason varchar(255) not null,
          changed_by_id bigint not null references person (id),
          changed_at timestamp(6) not null,
          kind varchar(20) not null
      );
      create index ix_grade_item_audit_item on grade_item_audit (grade_item_id);
      ```
      `kind` ∈ {`CORRECTION`, `FINAL_REVERT`} (lo usa 28A-6).
   2. [ ] MODIFICAR `BE/evaluation/entity/GradeItem.java`: `@Column(name="published_at") private LocalDateTime publishedAt;`, `@ManyToOne(fetch=LAZY) @JoinColumn(name="published_by_id") private Person publishedBy;` y `public boolean isPublished() { return publishedAt != null; }`.
   3. [ ] CREAR `BE/evaluation/entity/GradeItemAudit.java` + `BE/evaluation/repository/GradeItemAuditRepository.java` (campos de la tabla; `kind` enum `GradeItemAuditKind {CORRECTION, FINAL_REVERT}` en `BE/evaluation/entity/`).
   4. [ ] MODIFICAR `BE/evaluation/dto/CreateGradeItemRequest.java`: agregar `@Schema(requiredMode = NOT_REQUIRED, nullable = true) String correctionReason` (máx 255 vía `RequestLimits.requireMaxLength("correctionReason", correctionReason, 255)` en el constructor compacto).
   5. [ ] MODIFICAR `BE/evaluation/service/GradeItemService.java` en `loadProgramEnrollmentGrade` y `loadCourseEnrollmentGrade` (justo antes de `applyData`): 
      - si `gradeItem.getId() != null && gradeItem.isPublished() && score cambia`: exigir `request.correctionReason()` no blanco → si falta `GradeCorrectionReasonRequiredException extends BadRequestException` (`GRADE_CORRECTION_REASON_REQUIRED`); guardar `GradeItemAudit(CORRECTION)` y conservar `publishedAt` (se re-notifica con evento de corrección);
      - si `request.examBoardId() != null` (FINAL de mesa): `publishedAt = now`, `publishedBy = persona del docente`;
      - si es nuevo sin mesa: `publishedAt = null`.
      Inyectar `GradeItemAuditRepository`, `Clock`, `ApplicationEventPublisher`. Publicar `GradeCorrectedEvent` si hubo corrección y `GradesPublishedEvent` para FINAL de mesa.
   6. [ ] CREAR eventos en `BE/evaluation/events/` (patrón de `AttendanceChangeRequestRejectedEvent`: `implements DomainEvent`, campos `String correlationId, Instant occurredAt`, usar `CorrelationIds.current()` y `ApplicationTime.instant()`):
      ```java
      public record GradesPublishedEvent(String correlationId, Instant occurredAt, Long sectionId, String sectionKind,
                                         String sectionName, List<Long> studentPersonIds, int gradeCount) implements DomainEvent {}
      public record GradeCorrectedEvent(String correlationId, Instant occurredAt, Long gradeItemId, Long studentPersonId,
                                        String sectionName, String gradeTypeLabel) implements DomainEvent {}
      ```
   7. [ ] CREAR `BE/evaluation/service/SectionGradePublisher.java` (`@Service`, `@Transactional`): `PublishedGradesSummary publishProgramSection(Long sectionId, Long instructorId)` y `publishCourseSection(...)`: valida docente de la comisión con `SectionTeachingFinder.teaches(...)` (como `GradeItemService`; si no `NotOwnSectionException`), setea `publishedAt/publishedBy` en todos los `GradeItem` sin publicar de las inscripciones activas de la comisión (agregar `findUnpublishedByProgramSectionId` / `...ByCourseSectionId` a `GradeItemRepository` con JPQL), agrupa por alumno y publica un `GradesPublishedEvent`. Si no hay notas pendientes → `NoPendingGradesToPublishException extends ConflictException` (`NO_PENDING_GRADES_TO_PUBLISH`). `record PublishedGradesSummary(int gradeCount, int studentCount)` en `BE/evaluation/dto/`.
   8. [ ] CREAR casos de uso `BE/evaluation/usecase/gradepublication/`: `PublishProgramSectionGradesUseCase.publish(PublishSectionGradesCommand)` + Service; `PublishCourseSectionGradesUseCase` + Service (`@UseCase`, sin `@Transactional`; Command `record PublishSectionGradesCommand(Long sectionId, Long instructorId)`).
   9. [ ] CREAR `BE/evaluation/controller/GradePublicationController.java`: `POST /program-sections/{id}/grade-items/publish` y `POST /course-sections/{id}/grade-items/publish`, ambos `@PreAuthorize("hasRole('DOCENTE')")`, `@ResponseStatus(OK)`, respuesta `{"gradeCount": 12, "studentCount": 4}`; instructor vía `CurrentInstructorService` (como `GradeItemController`).
   10. [ ] Vista del alumno: MODIFICAR `BE/evaluation/api/GradeItemFinder.java` y `GradeItemView.java` (abrirlos; agregar `LocalDateTime publishedAt` al view) y el caso de uso del alumno `ListMyEnrollmentGradeItemsUseCase` (`grep -rn "ListMyEnrollmentGradeItems" backend/src/main`) para filtrar `publishedAt != null`. También `EnrollmentGradeScoresFinder` (usado para promedios del alumno): contar solo publicadas **para la vista del alumno**; el cálculo de condición (REGULAR/APPROVED) sigue usando todas las notas (decisión Q-A4b: ¿la condición avanza con borradores? recomendado: sí, la condición es interna; lo que se oculta es la nota, no la situación). Dejarlo anotado en la PR.
   11. [ ] Grid del docente: MODIFICAR `BE/evaluation/dto/GradeGridCellResponse.java` agregando `boolean published` y `TeacherGradeGridBuilder` para llenarlo.
   12. [ ] Notificación: MODIFICAR `BE/notification/entity/NotificationType.java` agregando `GRADES_PUBLISHED, GRADE_CORRECTED`; MODIFICAR `BE/notification/UserPreferenceEventResolver.java` agregando `case GRADES_PUBLISHED, GRADE_CORRECTED -> Optional.of(NotificationEvent.GRADE_POSTED);` (si la columna `notification.type` tiene `check`, ampliarlo en la migración). CREAR `BE/notification/GradesPublishedNotification.java` (`record(Long sectionId, String sectionName, int gradeCount, List<Person> students) implements DomainNotificationEvent`; `message()`: `"Se publicaron tus notas en " + sectionName`; `recipients()`: `PersonRecipient` por alumno; `relatedEntityType()` = `"Section"`...) y `GradeCorrectedNotification.java`; CREAR `BE/notification/GradeEventsNotificationListener.java` (`@Component`, `@ApplicationModuleListener` con `ProcessedEffectGuard.runEffectOnce(DerivedEventIdentity.of(event), HANDLER, ...)`, igual que `AnnouncementEventsNotificationListener`).
   13. [ ] Matriz: AGREGAR
      ```
      POST,/course-sections/{id}/grade-items/publish,DENY,DENY,ALLOW,DENY,DENY,DENY,DENY,,
      POST,/program-sections/{id}/grade-items/publish,DENY,DENY,OWNER,DENY,DENY,DENY,DENY,section-instructor,
      ```
      (el `ownership` `section-instructor` ya existe en filas de `/program-sections/{id}/roster`; si el publisher del curso valida pertenencia igual, usar `OWNER` + `course-section-instructor` solo si el tipo existe en `OwnershipKind.java`; sino `ALLOW`, como `/course-sections/{id}/roster`).
   14. [ ] Regenerar openapi y error-catalog.
4. **Checklist (FE):**
   1. [ ] MODIFICAR `FE/features/evaluation/hooks/useTeacherGradeGrid.js`: agregar `usePublicarNotas(type, sectionId)` → `POST /${type === 'COURSE' ? 'course' : 'program'}-sections/${sectionId}/grade-items/publish`; invalidar el grid.
   2. [ ] MODIFICAR `FE/features/evaluation/components/TeacherGradeGrid.jsx` y `GradeEntryCell.jsx`: chip "Borrador" en celdas `!published`; botón primario "Publicar notas (N)" con diálogo de confirmación que cuenta alumnos afectados; si se corrige una nota publicada, el diálogo pide motivo (`correctionReason`) y se manda en el POST de `grade-items`.
   3. [ ] MODIFICAR `FE/features/identity/components/NotificationMatrix.jsx:31`: quitar `'GRADE_POSTED'` de `UNEMITTED_EVENTS`; actualizar `NotificationMatrix.test.jsx`.
   4. [ ] Traducir `GRADE_CORRECTION_REASON_REQUIRED` y `NO_PENDING_GRADES_TO_PUBLISH` ("No hay notas nuevas para publicar").
   5. [ ] `FE/features/notifications`: el tipo `GRADES_PUBLISHED`/`GRADE_CORRECTED` debe tener ícono/ruta en la campana (ver cómo se mapea `ANNOUNCEMENT_PUBLISHED`; `grep -rn "ANNOUNCEMENT_PUBLISHED" FE/`).
5. **Tests:**
   - BT `evaluation/service/SectionGradePublisherTest.publishMarksPendingGradesAndEmitsOneEventPerSection`, `...publishFailsWhenNothingPending`, `...publishFailsForForeignSection`.
   - BT `evaluation/service/GradeItemServiceTest.correctionOfPublishedGradeRequiresReason`, `...correctionWritesAuditRow`, `...newGradeWithoutBoardIsDraft`, `...finalGradeFromExamBoardIsPublishedAtLoad`.
   - BT `evaluation/api/GradeItemFinderTest.studentViewHidesUnpublishedGrades`.
   - BT `notification/GradeEventsNotificationListenerTest.publishedEventNotifiesEachStudentOnce`, `...respectsPreferenceGradePosted`.
   - FE `TeacherGradeGrid.test.jsx`: `showsDraftChipOnUnpublishedCells`, `publishButtonConfirmsAndCountsStudents`, `correctionOfPublishedGradeAsksForReason`; `NotificationMatrix.test.jsx`: `showsGradePostedEvent`.
6. **Verificar:** `cd backend && ./mvnw -q test -Dtest='SectionGradePublisherTest,GradeItemServiceTest,GradeItemFinderTest,GradeEventsNotificationListenerTest,AuthorizationMatrix*Test,ErrorCatalogTest,ArchitectureTest,ModularityTest'`; FE `npx vitest run src/features/evaluation src/features/identity && npm run lint`; CI local completo. Repetir `ArchitectureTest`: `evaluation` publica eventos hacia `notification` (capa superior) por evento, no por llamada.
7. **Toca:** `evaluation/**` (entity, dto, service, api, usecase, controller, events, repository), `notification/{entity/NotificationType,UserPreferenceEventResolver,Grade*}`, matriz, openapi, catálogo, FE `features/evaluation/**`, `features/identity/components/NotificationMatrix*`.
8. **Trampas:** `GradeItem.score` es `Grade` (VO con `Grade.of(BigDecimal)`, `Grade.valueOrNull`); la regla ArchUnit prohíbe `BigDecimal` con nombre `grade/score` en `entity/dto` salvo lo ya congelado: **no agregar** campos `BigDecimal previousScore/newScore` en entidades/DTOs nuevos — usar `Grade` en `GradeItemAudit` (con el convertidor JPA existente) o ArchUnit fallará sin permitir congelar. `GradeItemResponse` ya tiene `BigDecimal score` (congelado); no tocarlo salvo agregar `published`. El `UniqueSlot` (`GradeItemUniqueSlotMigrationTest`) define la unicidad `(enrollment, type, sequence)`; no la rompas. `isFinalCorrection` hoy trata cualquier FINAL existente como corrección y saltea la elegibilidad: mantener. El backfill `published_at` evita que las notas viejas desaparezcan para los alumnos.

---

## Paquete 28A-6 — MS-02 mesas del tribunal + D-L2-03 revertir nota final + reprogramar/cancelar mesa

1. **Objetivo/terminado:** una sola pantalla de mesas con permisos recortados por rol (D-L2-11): el docente ve "mis mesas" (tribunal), sus anotados con DNI y carga/corrige la nota final (que cambia la materia al guardar, D-L2-03) y puede revertirla; Preceptor/Administrativo reprograman (mantiene inscripciones y avisa) o cancelan (da de baja y devuelve el intento); Administrativo y Director ven en solo lectura. Terminado = BE+FE con tests.
2. **Prerrequisitos:** 28A-5 (usa `grade_item_audit` y `GradeItemAuditKind.FINAL_REVERT`); mockup con ux-advisor aprobado (Mockup = Sí). Migración `V{N}__exam_board_cancel_and_reschedule.sql`.
   Decidido (5-nov): 28A-6 se parte. 28A-6a = reprogramar/cancelar mesa (+ migración `exam_board_cancel_and_reschedule`), sin depender de 28A-5. 28A-6b = revertir nota final (usa `grade_item_audit` y `FINAL_REVERT`), depende de 28A-5. El alumno ve "Mesa cancelada" (distinto de "De baja"; cambia `TabMesasDeExamen`). El Administrativo puede reprogramar y cancelar según la matriz.
3. **Checklist (BE):**
   1. [ ] CREAR migración:
      ```sql
      alter table exam_board add column canceled_at timestamp(6);
      alter table exam_board add column cancel_reason varchar(255);
      alter table exam_board add column rescheduled_from timestamp(6);
      ```
      Verificar con `grep -rn "exam_board" backend/src/main/resources/db/migration/*.sql | grep -i check` que `status` no tenga `check`; si lo tiene, ampliarlo con `CANCELED`.
   2. [ ] MODIFICAR `BE/evaluation/entity/ExamBoardStatus.java`: `SCHEDULED, CLOSED, CANCELED`. Revisar `grep -rn "ExamBoardStatus" backend/src frontend/src` (switches y filtros del front, p. ej. `useMesasDeExamen.js`).
   3. [ ] MODIFICAR `BE/evaluation/entity/ExamBoard.java`: campos `canceledAt`, `cancelReason`, `rescheduledFrom` y métodos:
      ```java
      public void reschedule(LocalDateTime newExamDate, LocalDateTime newRegistrationStart, LocalDateTime newRegistrationEnd, String newClassroom) {
          if (status != ExamBoardStatus.SCHEDULED) {
              throw new ExamBoardClosedException(id);
          }
          rescheduledFrom = examDate;
          examDate = newExamDate;
          registrationStart = newRegistrationStart;
          registrationEnd = newRegistrationEnd;
          classroom = newClassroom;
      }
      public void cancel(LocalDateTime now, String reason) {
          if (status != ExamBoardStatus.SCHEDULED) {
              throw new ExamBoardClosedException(id);
          }
          status = ExamBoardStatus.CANCELED;
          canceledAt = now;
          cancelReason = reason;
      }
      ```
   4. [ ] CREAR DTOs: `RescheduleExamBoardRequest(@NotNull LocalDateTime examDate, LocalDateTime registrationStart, LocalDateTime registrationEnd, @Size(max=255) String classroom)` y `CancelExamBoardRequest(@NotBlank @Size(max=255) String reason)` en `BE/evaluation/dto/`.
   5. [ ] CREAR especialistas `@Service @Transactional` en `BE/evaluation/service/`:
      - `ExamBoardRescheduler.reschedule(Long examBoardId, RescheduleExamBoardRequest request)`: feriado → `ExamDateOnHolidayException` (usa `HolidayFinder`, igual que `ExamBoardService.create`), llama `examBoard.reschedule(...)`, publica `ExamBoardRescheduledEvent(correlationId, occurredAt, examBoardId, subjectName, oldExamDate, newExamDate, classroom, List<Long> registeredStudentPersonIds, List<Long> tribunalPersonIds)`. Las inscripciones se mantienen (no se tocan).
      - `ExamBoardCanceler.cancel(Long examBoardId, String reason)`: `examBoard.cancel(...)`, para cada `ExamBoardRegistration` con status `REGISTERED` → `WITHDRAWN` (reusar el mismo cambio que `ExamBoardRegistrationService.withdraw`, `ExamBoardRegistrationService.java:203-212`: solo cambia el status; **verificar con test** que el cómputo de intentos (`MaxExamAttemptsExceededException`) ignora `WITHDRAWN`: leer `ExamBoardRegistrationService` líneas 60-200), publica `ExamBoardCanceledEvent(..., List<Long> registeredStudentPersonIds, List<Long> tribunalPersonIds, String reason)`.
   6. [ ] CREAR casos de uso en `BE/evaluation/usecase/examboard/`: `RescheduleExamBoardUseCase.reschedule(RescheduleExamBoardCommand)`, `CancelExamBoardUseCase.cancel(CancelExamBoardCommand)` (+ Services `@UseCase`, sin `@Transactional`).
   7. [ ] Revertir nota final (D-L2-03). MODIFICAR `BE/evaluation/service/GradeItemService.java`: agregar métodos públicos `@Transactional public void revertProgramFinal(Long enrollmentId, Long examBoardId, Long personId, String reason)` y `revertCourseFinal(...)`: busca el `GradeItem` FINAL de esa inscripción y mesa (`gradeItemRepository.findByExamBoardIdAndProgramSubjectSectionEnrollmentId`, existe); guarda `GradeItemAudit(FINAL_REVERT, previousScore, newScore=null, reason)`; borra el item; luego `applyProgramEnrollmentCondition(enrollment, true)`: con `finalCorrection=true` el estado se asume `REGULAR` y como `result == null` queda `new CourseworkResult(current, null, null)` → `recordProgramOutcome(..., REGULAR, null, null, true)` (ver el bloque en `GradeItemService`, método `applyProgramEnrollmentCondition`). Verificar leyendo `SectionEnrollmentOutcomeRecorder` (`grep -rn "class SectionEnrollmentOutcomeRecorder" backend/src/main`) que con `finalCorrection=true` limpia `finalScore`/`finalGradeType` y vuelve el estado a REGULAR.
   8. [ ] CREAR `BE/evaluation/service/FinalGradeReverter.java` (`@Service`, `@Transactional`): valida tribunal con `ExamBoardService.requireTribunalMember(examBoardId, instructorId)` para DOCENTE; si el rol es DIRECTOR no valida tribunal. Mesa CLOSED: el docente no puede revertir (`ExamBoardClosedException`), el Director sí. Resuelve la inscripción desde `ExamBoardRegistration` y llama a `GradeItemService.revertProgramFinal/revertCourseFinal`.
   9. [ ] CREAR caso de uso `RevertFinalGradeUseCase.revert(RevertFinalGradeCommand(Long examBoardId, Long registrationId, Long instructorIdIfDocente, String reason))` + Service (`BE/evaluation/usecase/finalgrade/`).
   10. [ ] MODIFICAR `BE/evaluation/controller/ExamBoardController.java` (hoy inyecta `ExamBoardService` directo — violación R4 congelada; no sumar nuevas): para los endpoints nuevos CREAR `BE/evaluation/controller/ExamBoardChangeController.java`:
      ```java
      POST /exam-boards/{id}/reschedule   @PreAuthorize("hasRole('PRECEPTOR') or hasRole('ADMINISTRATIVO')")  body RescheduleExamBoardRequest -> ExamBoardResponse
      POST /exam-boards/{id}/cancel       @PreAuthorize("hasRole('PRECEPTOR') or hasRole('ADMINISTRATIVO')")  body CancelExamBoardRequest -> ExamBoardResponse
      POST /exam-boards/{id}/registrations/{registrationId}/final-grade/revert  @PreAuthorize("hasRole('DOCENTE') or hasRole('DIRECTOR')")  body {"reason":"..."} -> 204
      ```
      `ExamBoardResponse` ya existe; agregar `canceledAt`, `cancelReason`, `rescheduledFrom` (leer `BE/evaluation/dto/ExamBoardResponse.java` y su `from`).
   11. [ ] Eventos y notificaciones: `BE/evaluation/events/ExamBoardRescheduledEvent.java`, `ExamBoardCanceledEvent.java`; `BE/notification/ExamBoardRescheduledNotification.java`, `ExamBoardCanceledNotification.java` y listener `ExamBoardEventsNotificationListener.java` (patrón de `AnnouncementEventsNotificationListener`); `NotificationType` + `UserPreferenceEventResolver` (`case EXAM_BOARD_RESCHEDULED, EXAM_BOARD_CANCELED -> Optional.of(NotificationEvent.EXAM_BOARD_REGISTERED)` y quitar `'EXAM_BOARD_REGISTERED'` de `NotificationMatrix.jsx:31`).
   12. [ ] "Mis mesas" del docente: ya funciona `GET /exam-boards` (DOCENTE → `listForTribunalMember`). Verificar leyendo `ExamBoardController.java` líneas ~37-52 que el DOCENTE nunca recibe mesas ajenas; agregar test si no existe.
   13. [ ] Nota final solo por el tribunal: ya se valida en `GradeItemService.validateGradeSource` (`examBoardInstructorRepository.existsByExamBoardIdAndInstructorId`). Sin cambio.
   14. [ ] Matriz: AGREGAR
      ```
      POST,/exam-boards/{id}/cancel,DENY,DENY,DENY,ALLOW,ALLOW,DENY,DENY,,"{""reason"":""Motivo suficiente""}"
      POST,/exam-boards/{id}/registrations/{registrationId}/final-grade/revert,DENY,DENY,ALLOW,DENY,DENY,ALLOW,DENY,,"{""reason"":""Motivo suficiente""}"
      POST,/exam-boards/{id}/reschedule,DENY,DENY,DENY,ALLOW,ALLOW,DENY,DENY,,
      ```
      (el body de `reschedule` lo arma `MinimalRequestBodies`; ver cómo resuelve `POST /exam-boards` y replicar).
   15. [ ] Regenerar openapi y error-catalog.
4. **Checklist (FE):**
   1. [ ] CREAR `FE/features/evaluation/pages/MesasDeExamen.jsx` (reemplaza a `PreceptorMesaExamen.jsx` como pantalla compartida; leerla primero y extraer): lista con filtro estado, detalle con anotados (nombre, DNI, carrera, intento, estado, nota final). Acciones por rol: DOCENTE (cargar/corregir/revertir nota final, solo si la mesa está `SCHEDULED` y fecha ya pasó), PRECEPTOR/ADMINISTRATIVO (crear, asignar tribunal, cerrar, reprogramar, cancelar), DIRECTOR y ADMINISTRATIVO solo lectura (ADMINISTRATIVO además gestiona, según la matriz actual: crea/cierra/asigna). Mockup aprobado primero.
   2. [ ] MODIFICAR `FE/features/evaluation/routes.jsx`: rutas `{ roles: ['docente'], path: 'mesas-de-examen', ... }`, `{ roles: ['administrativo'] ...}`, `{ roles: ['director'] ...}` apuntando a la pantalla compartida; `FE/layouts/PreceptorLayout.jsx:8` ya tiene el link; agregar el link "Mesas de examen" en los layouts de docente, administrativo y director (`FE/layouts/*Layout.jsx`) y `FE/hooks/useBreadcrumb.jsx:16` ya traduce el segmento.
   3. [ ] MODIFICAR `FE/features/evaluation/hooks/useMesasDeExamen.js`: mutaciones `useReprogramarMesa`, `useCancelarMesa`, `useRevertirNotaFinal`, `useCargarNotaFinal` (`POST /section-enrollments/${enrollmentId}/grade-items` o `/course-section-enrollments/...` con `type: 'FINAL'`, `sequenceNumber`, `examBoardId`, `date`, `score`, `correctionReason` si corrige).
   4. [ ] Traducciones: `EXAM_BOARD_CLOSED`, `NOT_EXAM_BOARD_TRIBUNAL_MEMBER`, `EXAM_DATE_ON_HOLIDAY`; estados `CANCELED` → "Cancelada".
   5. [ ] Inicio del docente (I-04) fuera de alcance: el link al detalle de mesas lo agrega ese ítem.
5. **Tests:**
   - BT `evaluation/service/ExamBoardReschedulerTest.rescheduleKeepsRegistrationsAndPublishesEvent`, `...rescheduleRejectsHoliday`, `...rescheduleRejectsClosedBoard`.
   - BT `evaluation/service/ExamBoardCancelerTest.cancelWithdrawsAllRegisteredStudents`, `...canceledRegistrationDoesNotCountAsAttempt` (integración: tras cancelar, el alumno puede anotarse a otra mesa sin `MaxExamAttemptsExceededException`).
   - BT `evaluation/service/FinalGradeReverterTest.docenteCanRevertOwnBoardFinal`, `...docenteCannotRevertOnClosedBoard`, `...directorCanRevertOnClosedBoard`, `...revertReturnsEnrollmentToRegularAndClearsFinalScore`, `...revertWritesAuditRow`, `...nonTribunalTeacherIsRejected`.
   - BT `evaluation/controller/ExamBoardControllerIT.teacherListsOnlyOwnTribunalBoards`.
   - BT `notification/ExamBoardEventsNotificationListenerTest.rescheduleNotifiesRegisteredStudentsAndTribunal`, `...cancelNotifiesRegisteredStudents`.
   - FE `MesasDeExamen.test.jsx`: `teacherSeesOnlyOwnBoardsAndCanLoadFinalGrade`, `administrativeAndDirectorSeeReadOnlyActionsPerMatrix`, `preceptorCancelAsksForReason`, `revertFinalAsksForReason`.
6. **Verificar:** `cd backend && ./mvnw -q test -Dtest='ExamBoardReschedulerTest,ExamBoardCancelerTest,FinalGradeReverterTest,ExamBoardControllerIT,ExamBoardEventsNotificationListenerTest,AuthorizationMatrix*Test,ErrorCatalogTest,ArchitectureTest,ModularityTest'`; FE `npx vitest run src/features/evaluation && npm run lint`; CI local completo.
7. **Toca:** `evaluation/{entity,dto,service,usecase,controller,events}`, `notification/*`, matriz, openapi, catálogo, FE `features/evaluation/**`, `layouts/*`.
8. **Trampas:** al revertir una nota que había aprobado la materia, `GraduationRequestTriggerPort` pudo haber creado una solicitud de egreso (`GradeItemService.applyProgramEnrollmentCondition` la dispara con `APPROVED`): Q-A5. `ExamBoardController` y `GradeItemController` inyectan services (violaciones R4 congeladas): **no tocar sus constructores** (cambiar la firma cambia la línea del almacén congelado y falla `ArchitectureTest`); agregar controllers nuevos. Cancelar una mesa con notas FINAL ya cargadas: rechazar con `ExamBoardHasGradesException extends ConflictException` (`EXAM_BOARD_HAS_GRADES`) — agregar chequeo `gradeItemRepository.findByExamBoardId(id).isEmpty()`.

---

## Paquete 28A-7 — MS-10 acta imprimible de la mesa

1. **Objetivo/terminado:** `GET /exam-boards/{id}/minutes` devuelve el acta en PDF (mesa, fecha, tribunal, anotados con DNI y nota final, espacio para firmas). Terminado = descarga desde la pantalla de mesas.
2. **Prerrequisitos:** 28A-6. Sin migración. Pregunta Q-A6 (formato PDF y/o Excel).
   Decidido (5-nov): el acta PDF se puede descargar como borrador antes de cerrar la mesa.
3. **Checklist:**
   1. [ ] Leer `BE/attendance/service/AttendanceExportService.java` y copiar el mecanismo de PDF (librería ya usada; `grep -n "import" ...AttendanceExportService.java | head -30`). No agregar dependencia nueva.
   2. [ ] CREAR `BE/evaluation/service/ExamBoardMinutesExporter.java` (`@Service`): `ExportedMinutes export(Long examBoardId, Long instructorIdIfDocente)` con `record ExportedMinutes(String filename, String contentType, byte[] content)`; DOCENTE exige `requireTribunalMember`; usa `ExamBoardService.listRegistrantsWithDetail` (existe: nombre, DNI, carrera, intento, estado, nota).
   3. [ ] CREAR `GetExamBoardMinutesUseCase.get(GetExamBoardMinutesCommand(Long examBoardId, Long instructorIdIfDocente))` + Service, y endpoint en `ExamBoardChangeController` (28A-6): `GET /exam-boards/{id}/minutes` `@PreAuthorize("hasRole('PRECEPTOR') or hasRole('ADMINISTRATIVO') or hasRole('DIRECTOR') or hasRole('DOCENTE')")`, `Content-Disposition: attachment; filename="acta-mesa-{id}.pdf"`.
   4. [ ] Matriz: `GET,/exam-boards/{id}/minutes,DENY,DENY,ALLOW,ALLOW,ALLOW,ALLOW,DENY,,`.
   5. [ ] FE: botón "Acta" en el detalle de mesa de `MesasDeExamen.jsx`, descarga con `apiFetch` blob (ver cómo exporta asistencia: `grep -rn "attendance/export" FE/`).
4. **Tests:** BT `ExamBoardMinutesExporterTest.minutesContainEveryRegistrantWithDniAndScore`, `...docenteOutsideTribunalIsRejected`; PDF grande: copiar el patrón del test de PDF paginado de asistencia (`0197c5ce`, límite vertical real). FE `MesasDeExamen.test.jsx`: `downloadsMinutes`.
5. **Verificar:** `./mvnw -q test -Dtest='ExamBoardMinutesExporterTest,AuthorizationMatrix*Test,ArchitectureTest'`; `npx vitest run src/features/evaluation`; CI local.
6. **Toca:** `evaluation/service`, `evaluation/usecase`, `ExamBoardChangeController`, matriz, openapi, FE `MesasDeExamen.jsx`.
7. **Trampas:** `AttendanceExportService` ya tuvo un bug de paginación PDF (#515); validar mesas con 100+ anotados. Cuerpo binario: la matriz espera status 200 sin JSON.

---

## Paquete 28A-8 — AV-02 acuse de lectura (D-L2-06)

1. **Objetivo/terminado:** cada destinatario registra cuándo abrió el aviso; el docente ve solo contadores ("leído por 18 de 25"); la lista nominal solo para preceptor/director. Terminado = contadores en la fila del aviso, endpoint de lectura del alumno, lista nominal con permisos.
2. **Prerrequisitos:** mockup liviano aprobado. Migración `V{N}__announcement_recipient_read_at.sql`. Reenviar solo a quien no lo abrió: **fuera de este paquete** (Q-A7: depende de AV-07/canales).
3. **Checklist (BE):**
   1. [ ] CREAR migración: `alter table announcement_recipient add column read_at timestamp(6);` y `create index ix_announcement_recipient_unread on announcement_recipient (announcement_id) where read_at is null;`.
   2. [ ] MODIFICAR `BE/announcement/entity/AnnouncementRecipient.java` (usa `@Builder @NoArgsConstructor @AllArgsConstructor`): agregar `@Column(name = "read_at") private LocalDateTime readAt;`. Revisar los `builder()` existentes (siguen compilando por ser builder).
   3. [ ] MODIFICAR `BE/announcement/repository/AnnouncementRecipientRepository.java`: agregar
      ```java
      long countByAnnouncementId(Long announcementId);
      long countByAnnouncementIdAndReadAtIsNotNull(Long announcementId);
      Optional<AnnouncementRecipient> findByAnnouncementIdAndStudentId(Long announcementId, Long studentId);
      @Query("select r.announcement.id as announcementId, count(r) as total, count(r.readAt) as readCount from AnnouncementRecipient r where r.announcement.id in :ids group by r.announcement.id")
      List<ReadCounts> countReadByAnnouncementIds(@Param("ids") Collection<Long> ids);
      ```
      con `interface ReadCounts { Long getAnnouncementId(); long getTotal(); long getReadCount(); }`.
   4. [ ] CREAR especialista `BE/announcement/service/AnnouncementReadRecorder.java` (`@Service`, `@Transactional`): `void markRead(Long announcementId, Long studentId)`: si el alumno es destinatario y `readAt == null` → `readAt = now`; si no es destinatario → `AnnouncementNotFoundException` (404 anti-enumeración); idempotente.
   5. [ ] CREAR `MarkAnnouncementReadUseCase.markRead(MarkAnnouncementReadCommand(Long announcementId, Long studentId))` + Service en `BE/announcement/usecase/announcement/`.
   6. [ ] MODIFICAR `BE/announcement/controller/MeAnnouncementController.java`: `POST /me/announcements/{id}/read` → 204. Alumno resuelto con `CurrentStudentService` (como `MeAcademicRecordController`; `grep -rn "CurrentStudentService" backend/src/main | head -3` para el paquete). La matriz tiene `/me/announcements` con ALUMNO..DIRECTOR ALLOW; agregar:
      `POST,/me/announcements/{id}/read,DENY,ALLOW,DENY,DENY,DENY,DENY,DENY,,` (solo alumnos tienen destinatarios; si la matriz de `/me/announcements` permite todos los roles por convención `/me`, usar la misma convención: copiar la fila de `GET,/me/announcements`).
   7. [ ] MODIFICAR `BE/announcement/dto/AnnouncementResponse.java`: agregar `long recipientCount, long readCount` (contadores). Poblar en el use case de listado de avisos del docente (`grep -rn "AnnouncementResponse.from" backend/src/main`) con una sola consulta `countReadByAnnouncementIds` (evitar N+1).
   8. [ ] Lista nominal (preceptor/director): MODIFICAR `GET /announcements/{id}/recipients` (hoy solo DOCENTE, `AnnouncementController`) — ver el DTO `AnnouncementRecipientResponse` y agregar `LocalDateTime readAt`; ampliar `@PreAuthorize` a `hasRole('DOCENTE') or hasRole('PRECEPTOR') or hasRole('DIRECTOR')`; **D-L2-06: el docente solo ve contadores**: el endpoint para DOCENTE debe devolver los destinatarios SIN `readAt` (campo nulo para DOCENTE; poblarlo solo si el rol es PRECEPTOR/DIRECTOR; ver `resolveInstructorIdIfTeacher` análogo). Matriz: `GET,/announcements/{id}/recipients,DENY,DENY,ALLOW,ALLOW,DENY,ALLOW,DENY,,`.
   9. [ ] Regenerar openapi.
4. **Checklist (FE):**
   1. [ ] CREAR `FE/features/announcements/hooks/useMarcarAvisoLeido.js` (`POST /me/announcements/${id}/read`).
   2. [ ] Vista del alumno que lista avisos (`FE/features/announcements/hooks/useNovedades.js` y su componente): llamar a `marcarLeido` al abrir el aviso (expandir); optimista.
   3. [ ] MODIFICAR `FE/features/announcements/components/FilaAviso.jsx` y `TablaAvisos.jsx`: chip "Leído por {readCount} de {recipientCount}" (ícono, texto mínimo; barra fina de progreso).
5. **Tests:** BT `announcement/service/AnnouncementReadRecorderTest.markReadSetsReadAtOnce`, `...markReadIsIdempotent`, `...markReadRejectsNonRecipient`; BT `announcement/usecase/ListAnnouncementsServiceTest.responseIncludesReadCounts`; BT `AnnouncementControllerIT.teacherRecipientListHasNoReadAt`, `...preceptorRecipientListHasReadAt`; FE `FilaAviso.test.jsx`: `showsReadCounters`; hook: `marksAnnouncementReadWhenOpened`.
6. **Verificar:** `./mvnw -q test -Dtest='AnnouncementReadRecorderTest,Announcement*Test,AuthorizationMatrix*Test,ArchitectureTest,ModularityTest'`; `npx vitest run src/features/announcements`; CI local.
7. **Toca:** `announcement/**`, matriz, openapi, FE `features/announcements/**`.
8. **Trampas:** `announcement_recipient` está congelado al enviar (destinatarios se materializan al publicar): los avisos viejos quedan con `read_at` nulo (todos "no leídos"); aceptable, documentarlo en el PR. `Announcement` no puede importar `identity.repository` de otro módulo: usar `CurrentStudentService` de `identity.api`. El borrado de aviso (`AnnouncementDeletedEvent`) elimina notificaciones no leídas pero no toca `read_at`.

---

## Paquete 28A-9 — V-15 residual (casilla) + V-16 (KPI de vencimiento)

1. **Objetivo/terminado:** (V-15) la casilla "Avisar de este cambio" arranca tildada solo si cambió título, urgencia o fecha (caducidad); (V-16) la tarjeta "Días para el inicio de cursada" se reemplaza por "Configuraciones por vencer", con vencimiento = inicio del período + N días (D-L2-04, N desde los ajustes del instituto). Terminado = tests FE verdes. Solo front.
2. **Prerrequisitos:** 28A-1 mergeado para V-16 (si no, usar 15 fijo con TODO documentado en la PR, no en código). V-15 no depende de nada.
3. **Checklist V-15:**
   1. [ ] MODIFICAR `FE/features/announcements/lib/formularioDeAviso.js`: agregar
      ```js
      export function cambioQueMerecenAviso(original, actual) {
        return (
          original.title.trim() !== actual.title.trim() ||
          original.urgent !== actual.urgent ||
          (original.expiresAt ?? null) !== (caducidadAFecha(actual) ?? null) ||
          (original.scheduledFor ?? null) !== (actual.scheduledFor ?? null)
        );
      }
      ```
   2. [ ] MODIFICAR `FE/features/announcements/pages/AvisoEditar.jsx`: guardar `const original = useMemo(() => aviso ? desdeAviso(aviso) : null, [aviso])`; reemplazar `useState(false)` de `notificar` (`AvisoEditar.jsx:42`) por estado "tocado por el usuario": `const [notificarManual, setNotificarManual] = useState(null)` y `const notificar = notificarManual ?? (original && valores ? cambioQueMerecenAviso(original, valores) : false)`; el `onCheckedChange` hace `setNotificarManual(value === true)`. Texto de la casilla (`AvisoEditar.jsx:160`): "Avisar a los alumnos de este cambio".
4. **Checklist V-16:**
   1. [ ] MODIFICAR `FE/lib/comisiones.js:48-56`: reemplazar `diasHastaInicioDeCursadaMasProximo` por
      ```js
      export function configuracionesPorVencer(comisiones, diasDeVencimiento, ahora = hoy()) {
        const pendientes = comisiones.filter((c) => ['DRAFT', 'REJECTED'].includes(c.status) && c.termStartDate);
        const vencimientos = pendientes.map((c) => {
          const vence = parsearFecha(c.termStartDate);
          vence.setDate(vence.getDate() + diasDeVencimiento);
          return { comision: c, dias: Math.ceil((vence - ahora) / 86400000) };
        });
        return {
          cantidad: vencimientos.filter((v) => v.dias <= 7).length,
          masProxima: vencimientos.length ? Math.min(...vencimientos.map((v) => v.dias)) : null,
        };
      }
      ```
      (conservar `parsearFecha` ya existente en el mismo archivo; el `status` del DTO es el de `SectionEvaluationConfigStatus`: verificar nombres con `grep -n "enum\|DRAFT" BE/evaluation/entity/SectionEvaluationConfigStatus.java`).
   2. [ ] MODIFICAR `FE/features/workspace/pages/DocenteMisComisiones.jsx:129-152`: usar `useAcademicSettings()` (28A-1) y reemplazar el `StatCard` "Días para el inicio de cursada" por "Configuración por vencer": número grande = `masProxima` (negativo → "Vencida"), color `text-danger` si `<= 3`; tooltip: "La configuración vence N días después del inicio del período".
   3. [ ] Eliminar `diasHastaInicioDeCursadaMasProximo` y sus tests; ajustar `DocenteMisComisiones.test.jsx:49`.
5. **Tests:** FE `formularioDeAviso.test.js`: `changeOfTitleRequiresNotice`, `changeOfUrgencyRequiresNotice`, `changeOfExpiryRequiresNotice`, `changeOfBodyAloneDoesNotRequireNotice`; `AvisoEditar.test.jsx`: `notifyCheckboxStartsUncheckedWithoutRelevantChanges`, `notifyCheckboxChecksItselfWhenUrgencyChanges`, `manualUncheckIsRespected`; `comisiones.test.js`: `dueDateIsTermStartPlusConfiguredDays`, `approvedConfigsAreIgnored`; `DocenteMisComisiones.test.jsx`: `showsNearestConfigurationDeadline`.
6. **Verificar:** `cd frontend && npx vitest run src/features/announcements src/features/workspace src/lib --pool=threads --maxWorkers=2 && npm run lint && npm run build`.
7. **Toca:** solo FE (`AvisoEditar.jsx`, `formularioDeAviso.js`, `lib/comisiones.js`, `DocenteMisComisiones.jsx`).
8. **Trampas:** `valores.scheduledFor` en el form es `'YYYY-MM-DDTHH:mm'` (`desdeAviso` hace `slice(0,16)`); comparar mismo formato. No enviar `notify` para avisos programados (se mantiene: `...(programado ? {} : { notify: notificar })`). "Fecha" de D-L2-08 = caducidad y reprogramación; sin Q formal, ver Q-A9.

---

## Paquete 28A-10 — AV-07 email para avisos urgentes (D-L2-09)

1. **Objetivo/terminado:** un aviso urgente (publicado o editado con `notify`) además de la campana manda email a los destinatarios con email verificado, sin esperar la ventana de cobranza; los no urgentes mandan email solo si el instituto activó el interruptor. Terminado = fila `notification_delivery` EMAIL por destinatario despachada por un job propio.
2. **Prerrequisitos:** #522 (preferencias) mergeado. Migración `V{N}__notification_delivery_announcement_category.sql`. Decisión recomendada Q-A10 para el interruptor: ajuste `announcement_email_enabled` en `institution` (default `false`) editable en la misma pantalla de ajustes que 28A-1.
3. **Hecho verificado:** `EmailDeliveryDispatchJob.dispatchDueEmails` (`notification/delivery/service/EmailDeliveryDispatchJob.java:50-80`) corre solo `0 */10 9-11 * * MON-FRI`, solo días hábiles, y planifica con `EmailDispatchPlanningService` usando `CollectionReminderEmailDispatchSource` (específico de cobranza). `findDispatchableIds`/`lockDispatchableByPriority` (`NotificationDeliveryRepository.java:42,53`) **no filtran por categoría**: una fila nueva sería recogida por el job de cobranza. `notification_delivery.category` tiene `check (category in ('COLLECTION_REMINDER'))` (`V113__notification_delivery.sql`).
4. **Checklist (BE):**
   1. [ ] CREAR migración:
      ```sql
      alter table notification_delivery drop constraint notification_delivery_category_check;
      alter table notification_delivery add constraint notification_delivery_category_check
          check (category in ('COLLECTION_REMINDER', 'ANNOUNCEMENT'));
      alter table institution add column announcement_email_enabled boolean not null default false;
      ```
      Antes, confirmar el nombre real del constraint: `\d notification_delivery` en una base local o `grep -n "category" V113__notification_delivery.sql` (si es `check` en línea, el nombre autogenerado es `notification_delivery_category_check`).
   2. [ ] MODIFICAR `BE/notification/delivery/domain/DeliveryCategory.java`: `COLLECTION_REMINDER, ANNOUNCEMENT`.
   3. [ ] MODIFICAR `BE/notification/delivery/repository/NotificationDeliveryRepository.java`: agregar el parámetro/condición de categoría a las dos consultas (`and d.category = :category`) y adaptar los llamadores: `EmailDeliveryDispatchJob`, `EmailDispatchPlanningService` (usa `DeliveryCategory.COLLECTION_REMINDER` en `:131`) y `warnIfPendingAfterWindowClosed`. Todos los de cobranza pasan `COLLECTION_REMINDER`.
   4. [ ] CREAR `BE/notification/delivery/service/AnnouncementEmailDispatchJob.java`: `@Scheduled(cron = "0 * * * * *", zone = "${app.timezone}")`, `@SchedulerLock(name = "AnnouncementEmailDispatchJob", lockAtMostFor = "PT5M", lockAtLeastFor = "PT20S")`; busca ids `ANNOUNCEMENT` en estado esperando (ver `DeliveryStatus.isWaitingForDispatch`) con `scheduledFor = hoy` y llama `emailChannel.dispatchDelivery(id)` capturando excepciones con `ScheduledJobFailureCounter` (copiar de `EmailDeliveryDispatchJob`). No usa ventana ni día hábil (urgente).
   5. [ ] CREAR `BE/notification/AnnouncementEmailListener.java` (`@Component`): `@ApplicationModuleListener` sobre `AnnouncementPublishedEvent` y `AnnouncementUpdatedEvent` (ya llevan `studentPersonIds`, `announcementId`, `sectionName`; agregar `boolean urgent` y `String title` a ambos eventos en `BE/announcement/events/` y a `AnnouncementEventFactory`): si `urgent || settings.announcementEmailEnabled()`, para cada destinatario: `deliveryService.enqueue(new DeliveryRequest(new DeliveryEnvelope("announcement:" + announcementId + ":" + personId + ":" + kind, DeliveryCategory.ANNOUNCEMENT, "ANNOUNCEMENT_" + kind, 1, personId, "Announcement", announcementId, LocalDate.now(clock)), null, null, DeliveryContent.forEmail(subject, bodyText, null), false))` con `kind` = `PUBLISHED`/`UPDATED`; dentro de `effectGuard.runEffectOnce(DerivedEventIdentity.of(event), HANDLER, ...)`. Asunto: `"Aviso urgente: " + title` / `"Aviso: " + title`.
   6. [ ] Preferencias: los avisos urgentes son **obligatorios** (D-L2-09): `EmailDeliveryChannel.enqueue` evalúa `PreDueEmailOptOutPolicy` solo con `emailPrecedesDueDate` (false aquí → no aplica) y `VerifiedEmailRequiredPolicy` (suprime sin email verificado: correcto). Los no urgentes deben respetar `NotificationPreferenceFinder` canal EMAIL para `INSTITUTIONAL_NOTICE`: leer `identity/api/NotificationPreferenceFinder.java` y filtrar en el listener con su método de email (agregar `isEmailEnabled(personId, NotificationEvent)` si no existe, en `identity/api`).
   7. [ ] Lector del interruptor: extender `InstitutionAcademicSettings` (28A-1) con `boolean announcementEmailEnabled` y `InstitutionAcademicSettingsReader`; actualizar `AcademicSettingsRequest/Response`. **Si 28A-1 ya está mergeado, esta migración y el cambio de DTO van en este paquete.**
   8. [ ] Matriz: sin endpoints nuevos salvo el PUT de ajustes (cambia el body de ejemplo).
5. **Checklist (FE):** campo "Enviar también por email los avisos no urgentes" en la pantalla de ajustes (Q-A2); aviso nuevo urgente: leyenda "También se enviará por email" en la tira de consecuencias (`FE/features/announcements/components/TiraDeConsecuencias.jsx`).
6. **Tests:** BT `notification/AnnouncementEmailListenerTest.urgentAnnouncementEnqueuesEmailPerRecipient`, `...nonUrgentSkippedWhenSwitchOff`, `...nonUrgentSentWhenSwitchOn`, `...nonUrgentRespectsEmailPreference`, `...sameEventTwiceEnqueuesOnce` (dedup); BT `notification/delivery/service/AnnouncementEmailDispatchJobTest.dispatchesImmediatelyOutsideCollectionWindow` (Clock sábado 22:00); BT `EmailDeliveryDispatchJobTest.collectionJobIgnoresAnnouncementDeliveries`; `NotificationDeliveryRepositoryIT.dispatchableQueriesFilterByCategory`.
7. **Verificar:** `./mvnw -q test -Dtest='AnnouncementEmailListenerTest,AnnouncementEmailDispatchJobTest,EmailDeliveryDispatchJobTest,EmailDispatchPlanningServiceTest,NotificationDeliveryRepositoryIT,ArchitectureTest,ModularityTest'`; CI local. Gateway: solo `MockTransactionalEmailGateway` (provider `mock`): el buzón `GET /notification-deliveries/simulated` (perfiles `local`/`demo`) permite probar a mano.
8. **Toca:** `notification/delivery/**`, `notification/AnnouncementEmailListener.java`, `announcement/events/*` y `AnnouncementEventFactory`, `identity/api/*` (settings, preferencias), migración, FE mínimo.
9. **Trampas:** `EmailDeliveryChannel.enqueue` es `REQUIRES_NEW` y deduplica por `(dedup_key, channel)` con índice único (`uq_notification_delivery_dedup`); dedup_key máx 120 caracteres (`DeliveryEnvelope.MAX_DEDUP_KEY_LENGTH`). `DeliveryEnvelope.scheduledFor` es `LocalDate` no nulo. `EmailDispatchPlanningService` asume `CollectionReminderEmailDispatchSource`: verificar que `suppressBeforeSending`/`isStillApplicable` no se invoque para filas ANNOUNCEMENT (por eso el job propio llama directo a `dispatchDelivery`). No ampliar el cron de cobranza. Reenviar a no leídos (AV-02) usaría este mismo canal: fuera de alcance.

---

## Paquete 28A-11 — Asistencia online manual (D-L2-14)

1. **Objetivo/terminado:** las comisiones online/híbridas toman asistencia exactamente igual que las presenciales (manual); la pantalla indica la modalidad; sin QR ni integración con videollamada (quedan como add-on futuro). Terminado = chip de modalidad en Tomar asistencia, sin cambios de contrato de asistencia.
2. **Prerrequisitos:** **MD-01 mergeado** (modalidad en `SubjectSection`/`CourseSubjectSection`; hoy no existe, grep `modality` sin resultados en `backend/src/main`). Sin migración propia. Q1 de Modalidad: las clases online llevan a un Moodle aparte; no se modela enlace.
3. **Checklist:**
   1. [ ] BE: confirmar que MD-01 expone `modality` en `ClassSessionResponse` o en el DTO de la comisión que ya consume Tomar asistencia (`FE/features/attendance/hooks/useDocenteAsistencia.js`). Si no, agregarlo (campo `String modality` derivado de la comisión) en `BE/attendance/dto/ClassSessionResponse.java`.
   2. [ ] FE: MODIFICAR `FE/features/attendance/pages/DocenteTomarAsistencia.jsx`: `StatusPill` "Clase online"/"Híbrida" junto al título de la sesión; sin lógica distinta; la validación de feriado (`ClassOnHolidayException`) sigue igual.
   3. [ ] Verificar que MD-01 no obligue `classroom` en `ClassSession`/asistencia; si hoy lo exige, quitarlo en `ClassSessionUpserter`.
4. **Tests:** FE `DocenteTomarAsistencia.test.jsx`: `showsOnlineBadgeForOnlineSection`, `takesAttendanceTheSameWayWhenOnline`; BT `ClassSessionUpserterTest.upsertDoesNotRequireClassroomForOnlineSection` (si aplica).
5. **Verificar:** `cd frontend && npx vitest run src/features/attendance && npm run lint`.
6. **Toca:** FE `DocenteTomarAsistencia.jsx` (en serie después de 28A-2 y 28A-4), posiblemente `ClassSessionResponse.java`.
7. **Trampas:** no abrir QR ni endpoints nuevos (decisión explícita); si MD-01 cambia nombres de campos, ajustar este paquete en vez de duplicar modelo.

---

## Preguntas abiertas (con recomendación)

| # | Pregunta | Recomendación |
|---|---|---|
| Q-A1 | D-L2-12 dice "el preceptor ve solo sus comisiones" pero no existe asignación preceptor-comisión (solo `StaffVisibilityPolicy`). | Diferir esa parte; mientras tanto preceptor y administrativo ven la cola completa. Abrir ítem de modelo (preceptor asignado por carrera/ciclo) antes de filtrar. **Decidido (5-nov): QA1, el preceptor está a cargo de una carrera o curso; cierra Q-A1.** |
| Q-A2 | ¿Dónde edita el Director los ajustes académicos (justificación, vencimiento, email de avisos)? | Sección "Ajustes académicos" en la pantalla de configuración del instituto del Director; mockup con ux-advisor. Mientras tanto el backend ya sirve defaults. |
| Q-A3 | "Faltas permitidas" (DC-06) depende de clases futuras (el límite es un porcentaje). | Calcular sobre clases dictadas (`floor(max * dictadas) - faltas`), mostrar "al día de hoy" en el tooltip. |
| Q-A4 | NT-01: ¿la corrección de una nota ya publicada se re-publica sola con aviso? ¿Las notas FINAL de mesa pasan por "Publicar"? | Sí a lo primero; el FINAL de mesa se publica al cargarse (el acta es la publicación oficial). Q-A4b: la condición de la materia (REGULAR/APROBADA) avanza con notas en borrador; solo se oculta la nota. **Decidido (5-nov): QA4, corregir una nota publicada la re-publica sola con aviso.** |
| Q-A5 | Revertir una nota final que ya generó solicitud de egreso (`GraduationRequestTriggerPort`). | Bloquear la reversión si existe `GraduationRequest` activa (`REVERT_BLOCKED_BY_GRADUATION_REQUEST`) hasta que Dirección la rechace. Requiere puerto de consulta en `graduation.api`. **Decidido (5-nov): QA5, bloquear revertir hasta cancelar la solicitud de egreso.** |
| Q-A6 | Acta: ¿solo PDF o también Excel? | Solo PDF en esta ronda. **Decidido (5-nov): el acta en PDF es descargable como borrador antes de cerrar la mesa.** |
| Q-A7 | Reenviar un aviso solo a quien no lo abrió. | Después de AV-02 y AV-07, como ítem aparte (reusa 28A-10). |
| Q-A8 | ¿Se muestra la corrección del mismo día en el historial ("corregida")? | Sí, chip en la celda del historial; requiere exponer `attendance_correction`. Ítem chico aparte, no bloquea nada. |
| Q-A9 | "Fecha" en D-L2-08 (re-notificar al editar). | Interpretado como caducidad y fecha de envío programada (ver 28A-9); confirmar. |
| Q-A10 | Interruptor de email de avisos no urgentes (D-L2-09). | Columna en `institution`, default apagado, editable por Director. |

---

## Diseño decidido de 28A-5 (6-nov)

**BLOQUEADO hasta la ventana de migraciones (después del corte del release).** Develop congelado: no se abre ningún PR con migración antes. Este diseño reemplaza la publicación por comisión del paquete 28A-5 de arriba (el resto del paquete —eventos, notificación, matriz— sigue valiendo).

### Decisiones
1. Publicación por ÍTEM (columna = tipo + secuencia dentro de una comisión), como el mockup aprobado v4. No por comisión.
2. Una celda vacía al publicar el ítem queda bloqueada como "Ausente / No rindió". Cargarla o corregirla después exige motivo, igual que cualquier nota publicada.
3. Al publicar, el ítem queda bloqueado para carga (sigue visible). Corregir exige motivo, queda en historial y re-avisa al alumno.
4. El backfill deja TODAS las notas existentes publicadas (nadie pierde notas).
5. `grade_item_audit` es reutilizable por 28A-6b (`kind = FINAL_REVERT`).
6. Notas FINAL cargadas por mesa (`examBoardId`) se publican al cargarse (default Q-A4).
7. La condición del alumno (REGULAR/APPROVED) sigue calculándose con todas las notas; lo que se oculta al alumno es la nota, no su situación.

### Esquema propuesto (migración V184+, número se asigna al abrir el PR; V183 reservada por #561)
```sql
create table section_grade_item_publication (
    id bigint generated by default as identity primary key,
    section_kind varchar(20) not null,          -- PROGRAM | COURSE
    section_id bigint not null,
    grade_item_type varchar(40) not null,       -- mismo dominio que grade_item.type
    sequence_number integer not null default 1,
    published_at timestamp(6) not null,
    published_by_id bigint not null references person (id),
    constraint uq_section_grade_item_publication
        unique (section_kind, section_id, grade_item_type, sequence_number)
);
create table grade_item_audit (
    id bigint generated by default as identity primary key,
    grade_item_id bigint,                       -- null si la celda estaba vacía (sin fila)
    section_kind varchar(20) not null,
    section_id bigint not null,
    enrollment_id bigint not null,
    grade_item_type varchar(40) not null,
    sequence_number integer not null,
    previous_score <tipo de grade_item.score>,
    new_score <tipo de grade_item.score>,
    reason varchar(255) not null,
    changed_by_id bigint not null references person (id),
    changed_at timestamp(6) not null,
    kind varchar(20) not null                   -- CORRECTION | FINAL_REVERT
);
create index ix_grade_item_audit_item on grade_item_audit (grade_item_id);
create index ix_grade_item_audit_section on grade_item_audit (section_kind, section_id);
```
- Backfill: insertar una fila en `section_grade_item_publication` por cada (sección, type, sequence) distinto existente en `grade_item`, con `published_at = coalesce(min(date), now())` y `published_by_id` = docente titular de la comisión (si no se resuelve, persona de sistema ya usada por otras migraciones; verificar al implementar). Copiar el tipo real de `grade_item.type` y `score` de la migración que creó la tabla.
- En entidades/DTOs, `previous/new score` va como `Grade` (VO + convertidor JPA existente), nunca `BigDecimal` con nombre grade/score (regla ArchUnit).
- Respetar `UniqueSlot` (enrollment, type, sequence) de `grade_item`.
- Estado "publicado" de una celda = existe fila en `section_grade_item_publication` para su (sección, tipo, secuencia). No se agrega columna a `grade_item`.

### Contrato aditivo previsto (OpenApiSnapshotTest + oasdiff sin breaking)
- `POST /program-sections/{id}/grade-items/publish` y `POST /course-sections/{id}/grade-items/publish`, body `{ "gradeType": ..., "sequenceNumber": ... }`, respuesta `{ gradeCount, studentCount }`. Docente solo de su comisión (OWNER `section-instructor` / ALLOW en curso, filas en la matriz). Errores nuevos: `NO_PENDING_GRADES_TO_PUBLISH` (ítem ya publicado, 409), `GRADE_ITEM_PUBLISHED_LOCKED`, `GRADE_CORRECTION_REASON_REQUIRED` (400) → ErrorCatalogTest.
- `GradeGridCellResponse` + `published` (boolean, NOT_REQUIRED). Grilla: columna con `published`/`publishedAt`.
- `CreateGradeItemRequest` + `correctionReason` (NOT_REQUIRED, nullable, máx 255).
- `GradeItemView`/vista del alumno: solo ítems publicados; `GradeItemResponse` solo agrega `published` si hace falta.
- Historial: `GET /program-sections/{id}/grade-items/audit` y equivalente de curso (docente titular y dirección).
- Eventos `GradesPublishedEvent` / `GradeCorrectedEvent` → `GRADES_PUBLISHED`, `GRADE_CORRECTED` → preferencia `GRADE_POSTED`; listener con `ProcessedEffectGuard`.
- Patrón Épica 22: use cases delgados sin `@Transactional`; un especialista `@Transactional` por escritura atómica (`SectionGradeItemPublisher`, `PublishedGradeCorrector`); excepciones en servicios.

### Tests clave
- `SectionGradeItemPublisherTest`: publicar un ítem emite un evento por comisión; ítem ya publicado → conflicto; comisión ajena → `NotOwnSectionException`; celda vacía queda bloqueada.
- IT sin tx de test: cargar nota en ítem publicado sin motivo → 400; con motivo → fila de auditoría y evento de corrección; nota nueva en ítem no publicado → permitida; el alumno no ve ítems no publicados (sabotear una vez: quitar el filtro y verificar que falla).
- `GradeItemFinderTest.studentViewHidesUnpublishedGrades`; listener: una notificación por alumno y respeta preferencia `GRADE_POSTED`; migración: backfill deja todo publicado; matriz de autorización; ArchitectureTest/ModularityTest/QualityRulesTest.

### Paquetes
- **Paquete 1 (~90k):** migración (ambas tablas + backfill), publicación y bloqueo por ítem, endpoint publish, `published` en la grilla, vista del alumno filtrada, notificación `GRADES_PUBLISHED` y preferencia, matriz, openapi y catálogo.
- **Paquete 2 (~70k):** corrección con motivo, `GradeItemAudit` + historial, `GradeCorrectedEvent`/`GRADE_CORRECTED` y re-aviso, bloqueo de celdas vacías con motivo, endpoint de historial. Depende del paquete 1. 28A-6b depende de ambos.
