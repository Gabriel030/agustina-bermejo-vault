---
proyecto: agustina-bermejo-app
tipo: spec de implementación
épicas: [4, 9, 10]
fecha: 2026-11-05
estado: lista para implementar (con preguntas abiertas al final)
---

# Pendientes de Épicas 4, 9 y 10

Base verificada: `origin/develop` @ `7711e138` (#535). Última migración en develop: `V179__section_shift_and_code.sql` (siguiente libre: **V180**; re-mirar `origin/develop` y `origin/master` antes de crear una, regla del repo).
Reglas: identificadores en inglés, cero comentarios/javadoc, tests en inglés, ADR 0002 (controller solo depende de UseCases de su módulo; `@Transactional` en el especialista, no en casos de uso nuevos).
Excluido por estar en Épica 28: D-L2, D-L3 (feriados, períodos, conflicto de docente `INSTRUCTOR_SCHEDULE_CONFLICT` #533), calendario/modalidad (`Modalidad de cursada`), disponibilidad de aula (#525/#527), turno/código de comisión (#524).

## 0. Qué está HECHO (no se especifica)

| Épica | Evidencia en código |
|---|---|
| 4 Fase 1 (aula + horario estructurado) | `academicstructure/entity/Classroom.java`, `SectionScheduleSlot.java`; `ClassroomAvailabilityPicker.jsx` |
| 4 Fase 2 (ciclo + aprobación, backend) | `AcademicOfferingCycleController.java:75-148` (create/list/get/sections/submit/approve/reject/modification-request y approve/reject); `usecase/cycle/*`; matrix filas 2-9 |
| 4 Fase 3 y 4 (bandeja, detalle, wizard, Preceptor) | `PreceptorOfertaAcademica.jsx`, `PreceptorDetalleCarrera.jsx`, `PreceptorDetalleCurso.jsx`, `PreceptorNuevoCiclo.jsx`, `RejectionReasonNotice.jsx`, `hooks/useCiclos.js` |
| 9.1 Mi perfil | `PersonController.java:89-133` (password, sessions, notification-preferences, avatar); `MiPerfil.jsx`, `NotificationMatrix.jsx` |
| 9.2/9.3/9.4 Padrón, alta, acciones | `StudentController.java`, `ProspectController.java:43-74` (PUT, send-verification), `VerifyEmailController`, `PadronAlumnos.jsx`, `NuevoAlumno.jsx` + `steps/`, `DarDeBajaModal.jsx`, `ResetPasswordModal.jsx`; tabs Académico/Evaluación reales (commit `e8a7c9d5`) |
| 9.5 Personal | `StaffController.java:66-121` (POST, PUT, GET, GET/{id}, withdraw, reactivate, reset-password), `StaffRoleAssignmentPolicy.java:18-19` (Director crea Administrativo), `GestionPersonal.jsx`, `LegajoPersonal.jsx`, modales de alta/edición/baja/reactivar |
| 10.1 Backend dominio | `Subject.java:50-57` (weeklyHours, weeklyHoursLab, gradeMode), `Program.java:61-75` (visibleInCatalog, graduationProfile, admissionRequirements), `ProgramSubjectCategory`, `ProgramLevel`, `GradeMode`, `SetProgramCatalogVisibility*`, `SetCourseCatalogVisibility*` |
| 10.2/10.3/10.4/10.5 front | `AdministrativoSubjects*.jsx`, `CarreraWizard/Detalle/EditarDatos.jsx`, `CursoWizard/Detalle/EditarDatos.jsx` (toggle `visibleInCatalog` en `CarreraDetalle.jsx` / `CursoDetalle.jsx`) |
| 10.6 Cohortes | `CohortesSection.jsx`, `NuevaCohortDialog.jsx`, `useCohorts.js:31` |
| 10.7 Co-requisitos | `ProgramSubjectCorequisite.java`, `ProgramSubjectController` (matrix 289/294/295), `PanelCorrelativas.jsx` |

## 1. Qué está PENDIENTE (verificado por ausencia)

| # | Pendiente | Épica | Prueba de ausencia |
|---|---|---|---|
| P1 | Director aprueba/rechaza ciclos y pedidos de modificación (front + listado de pedidos) | 4 | `grep approve\|reject\|modification-request` en `frontend/src` (fuera de tests/contract) = 0; `DirectorLayout.jsx:5-14` sin ítem de oferta; `routes.jsx` de academic-structure no tiene rutas `director` de ciclos |
| P2 | Preceptor/Administrativo pide modificación de comisión aprobada (front) | 4 | idem; `PreceptorDetalleCarrera.jsx:53` solo muestra el badge "Modificación pendiente" |
| P3 | Tab Comisiones del legajo de personal | 9.5 | `LegajoPersonal.jsx:182-183` texto "Disponible en la Épica 10"; endpoint `GET /staff/{id}/assignments` ya existe (`StaffAssignmentController.java`) y no tiene consumidor en front |
| P4 | Reasignación de comisiones tras baja de docente | 9.5 / 10 | `WithdrawStaffService.java:34-45` no mira asignaciones; no existe endpoint de reasignación |
| P5 | Copiar configuración del cuatrimestre anterior al abrir ciclo | 4 (gap 29-ago) | grep `copyFrom\|previousTerm\|copiar` en backend/front = 0 |
| P6 | Dashboard de gestión académica | 10.0 | no hay ruta `inicio` de gestión académica; `AdministrativoLayout.jsx:16` apunta directo al banco de materias |

Sin pendiente real: 9.1, 9.2, 9.3, 9.4, 10.1-10.7, 4 Fases 1-4 base. `EvaluationScheme` en el wizard (gap de Épica 4) queda en Preguntas abiertas (Q3). `FinancieroTab` "Disponible próximamente" (`FinancieroTab.jsx:263`) es el caso `puedeHabilitar=false` (rol sin permiso), no un faltante (Q5).

## Orden y paquetes

| Paquete | Contenido | Depende de | Tipo | Estimado |
|---|---|---|---|---|
| PK-A | P1 backend: listado de pedidos de modificación pendientes | — | BE | ~35k |
| PK-B | P1 front Director: bandeja y decisión de ciclos y pedidos | PK-A | FE | ~70k |
| PK-C | P2 front: pedir modificación | — (usa endpoint existente) | FE | ~40k |
| PK-D | P3 tab Comisiones del legajo | — | FE | ~30k |
| PK-E | P4 reasignación (BE + FE) | PK-D | BE+FE | ~80k |
| PK-F | P5 copiar cuatrimestre anterior (BE + FE) | — | BE+FE | ~85k |
| PK-G | P6 dashboard | — | FE | ~40k |

Paralelizables: A, C, D, F, G. B tras A. E tras D.

---

# PK-A — Listado de pedidos de modificación pendientes (BE)

## 1. Objetivo y terminado
- `GET /academic-offering-cycles/pending-modifications` devuelve los pedidos `PENDING` de todas las comisiones, para Director.
- Terminado: endpoint en OpenAPI + matrix + tests en verde, `./mvnw clean verify` verde.
- Sin cambios de esquema.

## 2. Prerrequisitos
Ninguno. Migración: **no necesita**.

## 3. Pasos
1. Crear `backend/src/main/java/com/red_escuela/backend/academicstructure/dto/PendingModificationSummaryResponse.java`:
```java
public record PendingModificationSummaryResponse(
        Long sectionId,
        String sectionName,
        String subjectName,
        @Schema(nullable = true) String programName,
        @Schema(nullable = true) String courseName,
        Long cycleId,
        String termName,
        boolean replacesSchedule,
        LocalDateTime requestedAt) {}
```
2. Modificar `academicstructure/repository/SectionModificationProposalRepository.java` (si no existe el nombre, `grep -rl "SectionModificationProposal" academicstructure/repository`): agregar `List<SectionModificationProposal> findByStatus(SectionModificationStatus status);` y dejarlo `@EntityGraph(attributePaths = {"subjectSection","subjectSection.subject"})` para evitar N+1.
3. Crear `academicstructure/usecase/cycle/ListPendingSectionModificationsUseCase.java`:
```java
public interface ListPendingSectionModificationsUseCase {
    List<PendingModificationSummaryResponse> listPendingSectionModifications();
}
```
4. Crear `academicstructure/usecase/cycle/ListPendingSectionModificationsService.java` (`@UseCase`, `@Transactional(readOnly = true)` NO: ADR 0002, ponerlo en un colaborador `service/PendingModificationLister.java` con `@Transactional(readOnly = true)` y que el use case lo delegue, igual que `StaffAssignmentLister`). El lister resuelve para cada propuesta: la comisión (`proposal.getSubjectSection()`), su ciclo (buscar con `AcademicOfferingCycleRepository` por `term` + `program`: reutilizar la forma en que `GetCycleSectionsService` resuelve el ciclo de la comisión; si no hay relación directa, ordenar por `requestedAt` asc y devolver `cycleId` de la query existente de `SubjectSection -> cycle`). Verificar la relación real antes de escribir (`grep -n "cycle" entity/SubjectSection.java`).
5. Modificar `controller/AcademicOfferingCycleController.java`: agregar antes de `@GetMapping("/academic-offering-cycles/{id}")` (línea 92):
```java
@GetMapping("/academic-offering-cycles/pending-modifications")
@PreAuthorize("hasRole('DIRECTOR')")
public List<PendingModificationSummaryResponse> listPendingModifications() {
    return listPendingModifications.listPendingSectionModifications();
}
```
con campo e inyección por constructor del nuevo UseCase.
6. Modificar `backend/src/test/resources/security/authorization-matrix.csv` (cols: `method,path,anonymous,ALUMNO,DOCENTE,PRECEPTOR,ADMINISTRATIVO,DIRECTOR,PLATFORM_ADMIN,ownership,body`):
```
GET,/academic-offering-cycles/pending-modifications,DENY,DENY,DENY,DENY,DENY,ALLOW,DENY,,
```
7. Regenerar contrato: `contracts/openapi.json` (comando de `docs/context/workflow.md`, sección contrato) y `docs/api/error-catalog.md` solo si apareciera excepción nueva (no aparece).

## 4. Tests
- `ListPendingSectionModificationsServiceTest.returnsOnlyPendingProposalsOrderedByRequestDate`: arrange 3 propuestas (PENDING, APPROVED, REJECTED); act; assert 1 elemento.
- `AcademicOfferingCycleControllerIT.directorListsPendingModifications` (200, lista), `precetorGetsForbiddenOnPendingModifications` (403), `pendingModificationsPathIsNotParsedAsCycleId` (200 no 400 por el `{id}`).

## 5. Verificación
```
cd backend && ./mvnw -q test -Dtest='ListPendingSectionModificationsServiceTest,AcademicOfferingCycleControllerIT,AuthorizationMatrixTest,ArchitectureTest'
cd backend && ./mvnw clean verify
```

## 6. Archivos
Crea: DTO, UseCase, Service, `PendingModificationLister`. Modifica: repository, `AcademicOfferingCycleController.java`, `authorization-matrix.csv`, `contracts/openapi.json`.

## 7. Trampas
- Ruta literal vs `{id}`: Spring prioriza la literal, pero el test lo fija.
- `AuthorizationMatrixTest` falla si falta la fila (matriz exhaustiva).
- Regla R4: el controller no inyecta repositorios ni `service/`.
- Modulith: no importar `billing`.

---

# PK-B — Director: bandeja y decisión de oferta (FE)

## 1. Objetivo y terminado
- El Director ve ciclos `PENDING_APPROVAL` y pedidos de modificación pendientes, y los aprueba o rechaza (rechazo con motivo obligatorio, pantalla de cambio Hoy/Nuevo/Diferencia para modificaciones).
- Terminado: rutas, hooks, tests Vitest verdes; sin mockup nuevo no se codea: **mockup obligatorio vía `ux-advisor` + Artifact (skill `vidrio-liquido-mockup`) y aprobación del usuario antes de este paquete** (regla del repo).
- ESLint y tests del feature verdes.

## 2. Prerrequisitos
PK-A mergeado. Sin migración.

## 3. Pasos
1. Modificar `frontend/src/features/academic-structure/hooks/useCiclos.js`, agregar:
```js
export function usePendingCycles() {
  return useCiclos({ status: 'PENDING_APPROVAL' });
}
export function usePendingModifications() {
  return useQuery({ queryKey: ['pending-modifications'], queryFn: () => apiFetch('/academic-offering-cycles/pending-modifications') });
}
export function useApproveCiclo() { /* POST /academic-offering-cycles/${cycleId}/approve, invalida ['ciclos'],['ciclo'],['ciclo-secciones'],['pending-modifications'] */ }
export function useRejectCiclo() { /* POST .../reject body {reason} (RejectCycleRequest.reason) */ }
export function useApproveModification() { /* POST /subject-sections/${sectionId}/modification-request/approve */ }
export function useRejectModification() { /* POST .../modification-request/reject body {reason} */ }
```
   (Mismo patrón que `useSubmitCiclo`, `useCiclos.js:68-77`.)
2. Crear `features/academic-structure/pages/DirectorAprobacionesOferta.jsx`: dos secciones (Ciclos / Modificaciones) con `DataTable` (TanStack v8), estados vacíos, filtro por tipo.
3. Crear `features/academic-structure/pages/DirectorCicloDetalle.jsx`: usa `useCycle`, `useCicloSecciones`; botones "Aprobar" (modal de confirmación) y "Rechazar" (textarea `reason`, requerido, máx 1000).
4. Crear `features/academic-structure/components/ModificationDecisionDialog.jsx`: props `{ open, onClose, request, onApprove, onReject, isPending }`; muestra tabla Hoy/Nuevo/Diferencia reutilizando `identity/components/ChangeDiffTable.jsx` (leer su contrato de props antes).
5. Modificar `features/academic-structure/routes.jsx` (agregar en `role`):
```jsx
{ roles: ['director'], path: 'aprobaciones/oferta', element: <DirectorAprobacionesOferta /> },
{ roles: ['director'], path: 'aprobaciones/oferta/:cycleId', element: <DirectorCicloDetalle /> },
```
6. Modificar `frontend/src/layouts/DirectorLayout.jsx`: el ítem "Aprobaciones" (línea 8) apunta a `/director/aprobaciones`, que hoy pertenece a egresos (`features/graduation/routes.jsx`). **No agregar ítem nuevo**: enlazar desde el hub de aprobaciones (ver Q1) o agregar `{ to: '/director/aprobaciones/oferta', label: 'Oferta pendiente', icon: CalendarRange }`.
7. Actualizar snapshot de rutas: `frontend/src/routes/__snapshots__/routeTable.test.jsx.snap` (`npm test -- routeTable -u` y revisar diff).
8. Mensajes de error en castellano para `CYCLE_NOT_PENDING_APPROVAL` (409), `SECTION_MODIFICATION_NOT_PENDING` (409), `CYCLE_NOT_FOUND` (404), `SLOT_CONFLICT`/aula en uso (ver `error-catalog.md`): mapear en `features/academic-structure/lib/` (archivo `cycleErrors.js`, función `cycleDecisionErrorMessage(err, fallback)`, mismo patrón que `staffActionErrorMessage` en identity).

## 4. Tests (`*.test.jsx`)
- `DirectorAprobacionesOferta.test.jsx`: `listsPendingCyclesAndModifications`, `showsEmptyStateWhenNothingPending`.
- `DirectorCicloDetalle.test.jsx`: `approveButtonCallsApproveEndpoint`, `rejectRequiresReason`, `showsConflictMessageWhenCycleNoLongerPending`.
- `ModificationDecisionDialog.test.jsx`: `showsCurrentAndProposedSlotsDiff`, `rejectSendsReason`.

## 5. Verificación
```
cd frontend && npx vitest run src/features/academic-structure src/routes --maxWorkers=2
cd frontend && npm run lint && npm run build
```

## 6. Archivos
Crea: 2 páginas, 1 componente, `lib/cycleErrors.js`, 3 tests. Modifica: `useCiclos.js`, `routes.jsx`, `DirectorLayout.jsx`, snapshot de rutas.

## 7. Trampas
- `routes.jsx` de academic-structure ya tiene `director/gestion-academica`; no pisar paths.
- Todo texto visible en castellano; enums (`PENDING_APPROVAL` → "Pendiente de aprobación") traducidos en front.
- Montos/ids sin `font-mono`; shadcn solo vía CLI si falta un componente.
- El `reason` del rechazo va a `RejectCycleRequest` (ver `dto/RejectCycleRequest.java`).

---

# PK-C — Pedir modificación de una comisión aprobada (FE)

## 1. Objetivo y terminado
- Preceptor/Administrativo, desde el detalle de carrera/curso, solicita nuevos horarios para una comisión de ciclo aprobado; la comisión queda "Modificación pendiente"; el rechazo muestra `lastRejectionReason`.
- Terminado: acción en `PreceptorDetalleCarrera` y `PreceptorDetalleCurso`, tests verdes.
- Requiere mockup aprobado (mismo trámite que PK-B).

## 2. Prerrequisitos
Ninguno de backend (`POST /subject-sections/{id}/modification-request`, body `ModifySectionRequest(List<ScheduleSlotRequest> slots)`). Hoy solo comisiones de materia (`SubjectSection`); las de curso devuelven `pendingModification=null` en `CycleSectionResponse.fromCourseSection` (Q4).

## 3. Pasos
1. Modificar `hooks/useCiclos.js`: 
```js
export function useRequestSectionModification() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: ({ sectionId, slots }) => apiFetch(`/subject-sections/${sectionId}/modification-request`, { method: 'POST', body: JSON.stringify({ slots }) }),
    onSuccess: () => { queryClient.invalidateQueries({ queryKey: ['ciclo-secciones'] }); },
  });
}
```
2. Crear `components/RequestModificationDialog.jsx`, props `{ open, onClose, section, onSubmit, isPending }`; reutilizar `ClassroomAvailabilityPicker.jsx` y `ClassroomModuleSelector.jsx` para elegir slots; payload `{ slots: [{ dayOfWeek, startTime, endTime, classroomId }] }` (confirmar nombres en `ScheduleSlotRequest.java`).
3. Modificar `pages/PreceptorDetalleCarrera.jsx` (fila de comisión, cerca de la línea 40-60): botón "Pedir cambio de horario" visible si `!seccion.pendingApproval` y ciclo `APPROVED`; si `seccion.lastRejectionReason` mostrar `RejectionReasonNotice`-style aviso.
4. Modificar `pages/PreceptorDetalleCurso.jsx` solo si Q4 se resuelve a favor; si no, no tocar.
5. Errores: `SECTION_MODIFICATION_ALREADY_PENDING` (409) -> "Ya hay un pedido de cambio pendiente para esta comisión."

## 4. Tests
- `RequestModificationDialog.test.jsx`: `submitsProposedSlotsWithClassroom`, `blocksSubmitWithoutSlots`.
- `PreceptorDetalleCarrera.test.jsx` (agregar): `showsRequestChangeButtonOnApprovedSection`, `hidesButtonWhenModificationPending`, `showsLastRejectionReason`.

## 5. Verificación
```
cd frontend && npx vitest run src/features/academic-structure --maxWorkers=2 && npm run lint
```

## 6. Archivos
Crea: diálogo + test. Modifica: `useCiclos.js`, `PreceptorDetalleCarrera.jsx` (+test).

## 7. Trampas
- Enviar slots completos (`replacesSchedule`) tal cual los espera `RequestSectionModificationService`; leerlo antes.
- El Preceptor no ve el ítem hasta que el ciclo esté `APPROVED`.

---

# PK-D — Tab Comisiones del legajo de personal (FE)

## 1. Objetivo y terminado
- `LegajoPersonal.jsx:181-184` muestra las comisiones asignadas con horario, aula, rol y horas semanales totales (`GET /staff/{id}/assignments`).
- Terminado: placeholder removido, test verde.
- Solo lectura (reasignar es PK-E).

## 2. Prerrequisitos
Ninguno. Respuesta: `StaffAssignmentsResponse{ assignments[], totalWeeklyHours }`; cada item `StaffAssignmentResponse{ sectionId, kind, subjectName, sectionName, role, hoursPerWeek, termDescription, termStartDate, termEndDate, sectionStatus, slots[{dayOfWeek,startTime,endTime,classroomName}] }`. Matrix `staff-record`: DOCENTE solo el propio.

## 3. Pasos
1. Crear `frontend/src/features/identity/hooks/useStaffAssignments.js`:
```js
export function useStaffAssignments(staffId, includeClosed = false) {
  return useQuery({
    queryKey: ['staff-assignments', staffId, includeClosed],
    queryFn: () => apiFetch(`/staff/${staffId}/assignments?includeClosed=${includeClosed}`),
    enabled: !!staffId,
  });
}
```
2. Crear `features/identity/components/StaffAssignmentsSection.jsx` props `{ staffId }`: tabla con comisión, materia, período, días/horas/aula, rol; total semanal; switch "Incluir cerradas"; estado vacío "Sin comisiones asignadas".
3. Modificar `features/identity/pages/LegajoPersonal.jsx:181-184`: reemplazar el `<p>` por `<StaffAssignmentsSection staffId={id} />` (mostrar solo si rol de la persona es DOCENTE, ver Q2).
4. Traducir `dayOfWeek` y `role` (`LEAD`, ...) a castellano con helpers de `features/identity/staffRoles.js` o un mapa nuevo ahí.

## 4. Tests
`StaffAssignmentsSection.test.jsx`: `rendersAssignmentsWithSlotsAndTotalHours`, `showsEmptyState`, `includeClosedSwitchRefetches`. `LegajoPersonal.test.jsx` (agregar): `showsAssignmentsSectionForTeacher`.

## 5. Verificación
```
cd frontend && npx vitest run src/features/identity --maxWorkers=2 && npm run lint
```

## 6. Archivos
Crea: hook, componente, test. Modifica: `LegajoPersonal.jsx`, `LegajoPersonal.test.jsx`.

## 7. Trampas
- `kind` distingue comisión de materia vs de curso; el link a inscriptos usa rutas distintas.
- Fechas llegan `LocalDateTime` sin zona; formatear con los helpers de `lib/` existentes.

---

# PK-E — Reasignación de comisiones tras la baja de un docente (BE + FE)

## 1. Objetivo y terminado
- Desde el legajo de un docente (activo o dado de baja) Administrativo/Director reasigna una o varias comisiones a otro docente en una sola operación atómica; si se omite una comisión con conflicto, no se aplica nada.
- La baja informa cuántas comisiones abiertas quedan (`openAssignments`) sin bloquearla.
- Terminado: endpoint + matrix + front + tests; `./mvnw clean verify` verde.

## 2. Prerrequisitos
PK-D. Migración: **no**. Regla fija: la baja preserva FKs y no desasigna (decisión de Épica 9.5).

## 3. Pasos
1. Crear `academicstructure/dto/ReassignAssignmentsRequest.java`:
```java
public record ReassignAssignmentsRequest(
        @NotNull Long targetInstructorId,
        @NotEmpty List<@Valid SectionRef> sections) {
    public record SectionRef(@NotNull Long sectionId, @NotNull SectionKind kind) {}
}
```
   y `ReassignAssignmentsResponse(int reassigned)`.
2. Crear `academicstructure/usecase/staffassignment/ReassignStaffAssignmentsUseCase.java`:
```java
public interface ReassignStaffAssignmentsUseCase {
    ReassignAssignmentsResponse reassignStaffAssignments(Long fromInstructorPersonId, ReassignAssignmentsRequest request);
}
```
   y `ReassignStaffAssignmentsService` (`@UseCase`), que delega en un colaborador `academicstructure/service/StaffAssignmentReassigner.java` (`@Transactional`) que por cada sección: valida que el origen esté asignado (`SubjectSectionInstructorRepository.findByInstructorId`, línea 18 del repo), que el destino exista y esté activo, hace `removeInstructor` + `assignInstructor` del service de comisión correspondiente (conserva `role`, `hoursPerWeek`, `startAt`, `endAt`) para reutilizar la validación `INSTRUCTOR_SCHEDULE_CONFLICT` de #533.
3. Excepciones nuevas en `academicstructure/exception/`: `AssignmentNotFoundForInstructorException extends NotFoundException` (404, code `ASSIGNMENT_NOT_FOUND_FOR_INSTRUCTOR`) y `ReassignTargetInactiveException extends ConflictException` (409, `REASSIGN_TARGET_INACTIVE`). Regenerar catálogo: `./mvnw test -Dtest=ErrorCatalogTest -Derror-catalog.write=true`.
4. Modificar `controller/StaffAssignmentController.java`: 
```java
@PostMapping("/staff/{id}/assignments/reassign")
@PreAuthorize("hasRole('ADMINISTRATIVO') or hasRole('DIRECTOR')")
public ReassignAssignmentsResponse reassign(@PathVariable Long id, @Valid @RequestBody ReassignAssignmentsRequest request) {
    return reassignStaffAssignmentsUseCase.reassignStaffAssignments(id, request);
}
```
5. Matrix, fila nueva:
```
POST,/staff/{id}/assignments/reassign,DENY,DENY,DENY,DENY,ALLOW,ALLOW,DENY,,"{""targetInstructorId"":1,""sections"":[{""sectionId"":1,""kind"":""PROGRAM""}]}"
```
   (verificar los valores reales de `SectionKind` en `academicstructure/dto` o `entity`; si existe `OwnershipFixtures`, no hace falta porque es sin ownership).
6. Baja informativa: en `identity` no se puede importar `academicstructure` (modulith). Exponer en `StaffRecordResponse` ya existente no corresponde; en front, antes de confirmar la baja, consultar `useStaffAssignments` (PK-D) y mostrar el aviso con el conteo.
7. Front, crear `features/identity/components/ReassignAssignmentsModal.jsx` props `{ open, onClose, staffId, assignments }`: multiselección de comisiones, selector de docente destino (`useInstructores`, `hooks/useInstructores.js`, excluye al origen e inactivos), confirmación Hoy/Nuevo/Diferencia; hook `useReassignAssignments(staffId)` en `features/identity/hooks/useStaffAssignments.js` (POST, invalida `['staff-assignments']`).
8. Modificar `StaffAssignmentsSection.jsx` (PK-D): botón "Reasignar" si el usuario es Administrativo/Director; modificar `DarDeBajaPersonalModal.jsx` para mostrar "Tiene N comisiones abiertas. Reasignalas desde el legajo".
9. Mensajes: `INSTRUCTOR_SCHEDULE_CONFLICT`, `ASSIGNMENT_NOT_FOUND_FOR_INSTRUCTOR`, `REASSIGN_TARGET_INACTIVE`.

## 4. Tests
- `StaffAssignmentReassignerTest.reassignsAllSectionsKeepingRoleAndHours`, `rollsBackAllWhenOneSectionConflicts`, `failsWhenSourceNotAssigned`, `failsWhenTargetInactive`.
- `StaffAssignmentControllerIT.administrativoReassignsAssignments`, `docenteGetsForbiddenOnReassign`.
- Front: `ReassignAssignmentsModal.test.jsx`: `disablesConfirmUntilTargetSelected`, `showsConflictErrorMessage`; `DarDeBajaPersonalModal.test.jsx`: `warnsAboutOpenAssignments`.

## 5. Verificación
```
cd backend && ./mvnw -q test -Dtest='StaffAssignmentReassignerTest,StaffAssignmentControllerIT,AuthorizationMatrixTest,ErrorCatalogTest,ArchitectureTest,ModulithVerificationTest' && ./mvnw clean verify
cd frontend && npx vitest run src/features/identity --maxWorkers=2 && npm run lint
```

## 6. Archivos
Crea: 2 DTO, UseCase, Service, `StaffAssignmentReassigner`, 2 excepciones, modal front, tests. Modifica: `StaffAssignmentController.java`, `authorization-matrix.csv`, `error-catalog.md` (generado), `contracts/openapi.json`, `StaffAssignmentsSection.jsx`, `DarDeBajaPersonalModal.jsx`.

## 7. Trampas
- Máx. 2 procesos Maven concurrentes (memoria del repo).
- `@Transactional` en el colaborador, no en el use case nuevo.
- Reasignar con `endAt` pasado: ignorar asignaciones cerradas (`includeClosed=false`).
- El destino necesita fila `Instructor`; si el docente no tiene, `InstructorNotFound` ya existe: mapearlo a 404.

---

# PK-F — Copiar la configuración del cuatrimestre anterior (BE + FE)

## 1. Objetivo y terminado
- Al armar un ciclo `DRAFT`, el usuario elige un ciclo previo del mismo programa/curso y trae sus comisiones (nombre, capacidad, `maxAbsencePercent`, turno, descripción, horario, docente titular) como propuesta editable.
- Terminado: endpoint, informe de copiadas/omitidas con motivo, botón en el wizard, tests verdes.

## 2. Prerrequisitos
Ninguno de otros paquetes. Sin migración. Depende de Q6 (docente y aula).

## 3. Pasos
1. DTOs en `academicstructure/dto/`: `CopyCycleSectionsRequest(@NotNull Long sourceCycleId, List<Long> sectionIds)` y `CopyCycleSectionsResponse(List<Long> copiedSectionIds, List<Skipped> skipped)` con `record Skipped(Long sourceSectionId, String sectionName, String reasonCode)`.
2. `usecase/cycle/CopyCycleSectionsUseCase.java`: `CopyCycleSectionsResponse copyCycleSections(Long targetCycleId, CopyCycleSectionsRequest request);` y `CopyCycleSectionsService` (`@UseCase`) que llama a `service/CycleSectionCopier.java` (`@Transactional`).
3. `CycleSectionCopier`: valida ciclo destino `DRAFT` (`CycleNotEditableException` existente), mismo `programId`/`courseId` que el origen, origen distinto del destino y de otro término; para cada comisión origen arma un `CreateCycleSectionRequest(name, subjectId, courseSubjectId, capacity, slots, maxAbsencePercent, shift, description)` y llama al `CreateCycleSectionUseCase.createSection` (para reaplicar los chequeos de aula y docente); cada fallo de negocio se captura **por comisión** y va a `skipped` con el `code` de la excepción (sin cortar el resto); copia titular vía `assignInstructor` con `role=LEAD` solo si Q6 = sí.
   Rama en `try/catch` de `BusinessException`/`ConflictException`: ver la jerarquía en `shared/exception`.
4. Controller: `AcademicOfferingCycleController.java`:
```java
@PostMapping("/academic-offering-cycles/{id}/sections/copy")
@PreAuthorize("hasRole('PRECEPTOR') or hasRole('ADMINISTRATIVO')")
public CopyCycleSectionsResponse copySections(@PathVariable Long id, @Valid @RequestBody CopyCycleSectionsRequest request)
```
5. Matrix:
```
POST,/academic-offering-cycles/{id}/sections/copy,DENY,DENY,DENY,ALLOW,ALLOW,DENY,DENY,,"{""sourceCycleId"":1}"
```
6. Errores nuevos: `CycleCopySourceInvalidException extends BadRequestException` (400, `CYCLE_COPY_SOURCE_INVALID`); regenerar `error-catalog.md`.
7. Front: `hooks/useCiclos.js` -> `useCopyCycleSections(cycleId)`; en `pages/PreceptorNuevoCiclo.jsx` (paso Materias) agregar `components/CopyPreviousCycleDialog.jsx` (selector de ciclo origen vía `useCiclos({ programId })` excluyendo el actual, lista con checkboxes, resultado con omitidas y motivos); al terminar, invalidar `['ciclo-secciones']`.

## 4. Tests
- `CycleSectionCopierTest.copiesSectionsWithScheduleAndSettings`, `skipsSectionWithClassroomConflictAndContinues`, `rejectsNonDraftTargetCycle`, `rejectsSourceFromDifferentProgram`.
- `AcademicOfferingCycleControllerIT.preceptorCopiesSectionsFromPreviousCycle`, `alumnoGetsForbiddenOnCopy`.
- `CopyPreviousCycleDialog.test.jsx`: `listsOtherCyclesOfSameProgram`, `showsSkippedSectionsWithReason`.

## 5. Verificación
```
cd backend && ./mvnw -q test -Dtest='CycleSectionCopierTest,AcademicOfferingCycleControllerIT,AuthorizationMatrixTest,ErrorCatalogTest' && ./mvnw clean verify
cd frontend && npx vitest run src/features/academic-structure --maxWorkers=2 && npm run lint
```

## 6. Archivos
Crea: 2 DTO, UseCase, Service, `CycleSectionCopier`, excepción, diálogo + tests. Modifica: `AcademicOfferingCycleController.java`, matrix, `error-catalog.md`, `openapi.json`, `useCiclos.js`, `PreceptorNuevoCiclo.jsx`.

## 7. Trampas
- Las fechas de la comisión nueva salen del `Term` destino; no copiar fechas del origen.
- `createSection` toma lock ordenado de aulas (`de61df33`); no paralelizar las copias.
- Mismo `code`/identificador de comisión (#524): dejar que lo regenere `createSection`.
- Modulith: sin importar `enrollment` ni `billing`.

---

# PK-G — Dashboard de gestión académica (FE)

## 1. Objetivo y terminado
- Página de inicio de gestión académica para Administrativo y Director con KPIs (carreras activas, cursos activos, materias en el banco, cohortes abiertas) y próximos eventos (cierre de admisión, inicio de cursada) según `Fase 10.0` de Obsidian.
- Terminado: ruta + nav + tests; sin endpoint nuevo (agregación en front, ver Q7).

## 2. Prerrequisitos
Ninguno. Mockup: el de 10.0 está en la spec de Obsidian ("listo para implementar"); pasar por `ux-advisor` antes de codificar.

## 3. Pasos
1. Crear `features/academic-structure/hooks/useAcademicManagementOverview.js` que combine `usePrograms`, `useCourses`, `useSubjects` y `useProgramCohorts(programId)` por programa con `useQueries`; devuelve `{ activePrograms, activeCourses, subjectCount, openCohorts, upcomingEvents }` (`openCohorts`: `admissionEnd >= hoy`; eventos: próximas 8 semanas, máx. 8).
2. Crear `pages/GestionAcademicaInicio.jsx` (`StatCard` x4 + lista de eventos + accesos rápidos a banco de materias, carreras, cursos).
3. Modificar `academic-structure/routes.jsx`: nueva ruta `{ roles: ['administrativo','director'], path: 'gestion-academica/inicio', element: <GestionAcademicaInicio /> }` (declarar **antes** de `gestion-academica/:id` para que `inicio` no se interprete como id).
4. Modificar `AdministrativoLayout.jsx:16` y `DirectorLayout.jsx:9`: ítem "Gestión académica" -> `/…/gestion-academica/inicio`.
5. Snapshot de rutas actualizado.

## 4. Tests
`GestionAcademicaInicio.test.jsx`: `showsKpisFromData`, `listsUpcomingAdmissionDeadlinesSorted`, `showsEmptyEventsMessage`.

## 5. Verificación
```
cd frontend && npx vitest run src/features/academic-structure src/routes src/layouts --maxWorkers=2 && npm run lint
```

## 6. Archivos
Crea: hook, página, test. Modifica: `routes.jsx`, 2 layouts (+ tests de layout), snapshot.

## 7. Trampas
- Orden de rutas `inicio` vs `:id`.
- N+1 de cohortes (una request por programa): aceptable con pocas carreras; si crece, endpoint agregado (Q7).

---

# Preguntas abiertas (con recomendación)

| # | Pregunta | Recomendación |
|---|---|---|
| Q1 | ¿Dónde vive el acceso del Director a la oferta pendiente? `/director/aprobaciones` es de egresos (`graduation/routes.jsx`) | Ítem propio "Oferta pendiente" en `DirectorLayout`; unificar un hub de aprobaciones queda para Épica 28 |
| Q2 | ¿La sección Comisiones se muestra para Preceptor/Administrativo del personal? Solo los docentes dictan | Mostrarla solo si el staff tiene rol DOCENTE |
| Q3 | `EvaluationScheme` al crear comisión en el wizard (gap de Épica 4): ¿se asigna en el ciclo o lo sigue configurando el docente (Épica 3 F5, ruta `/director/esquemas-evaluacion`)? | Mantener como hoy (docente/Director) y no meterlo al wizard; cerrar el gap en Obsidian |
| Q4 | Ciclos de Curso: ¿1 comisión por curso o N? `CycleSectionResponse.fromCourseSection` no soporta modificación | Mantener "N comisiones" ya implementado y diferir modificación de comisiones de curso hasta confirmar |
| Q5 | `FinancieroTab` para rol sin permiso dice "Disponible próximamente": ¿ocultar la pestaña? | Ocultar la pestaña (texto engañoso, regla "sin contenido falso") |
| Q6 | PK-F: ¿copiar también docente titular y aula? | Copiar aula/horario y titular, y reportar en `skipped` si hay choque (el usuario edita luego) |
| Q7 | PK-G: ¿endpoint agregado `GET /academic-management/overview` en vez de N requests? | Empezar con agregación en front; backend solo si se mide lentitud (memoria: caché solo con medición) |
| Q8 | ¿Se bloquea la baja de docente con comisiones abiertas? | No bloquear (decisión 9.5: baja reversible y FKs preservadas); avisar y ofrecer reasignar |
