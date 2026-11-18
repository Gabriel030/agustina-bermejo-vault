---
proyecto: agustina-bermejo-app
tipo: auditoría
estado: 24.4a hecha (análisis, sin cambios de código), 3-nov-2026
---

# Auditoría de endpoints (24.4a)

Leído de `origin/develop` (fetch del 3-nov-2026). **420 endpoints** en 92 `@RestController` (extraídos por script de las anotaciones; rutas con prefijo de clase incluido). Archivos relativos a `backend/src/main/java/com/red_escuela/backend/`; la columna de archivo da el controller y la línea del mapping. Resumen de hallazgos y tests: [[Hallazgos de seguridad nuevos (24.4a)]].

**Cobertura honesta:** `sí` 78 (ownership leído en código o en la matriz), `NO` 1 (hallazgo A1), `no aplica` 191 (catálogos/ABM globales, públicos, `/platform`), `no verificado` 150 (casi todo billing, `/me/*` de inscripción/exámenes/reembolsos, listados de staff con ids). "No aplica" significa que la instancia es de un solo instituto y el rol de staff ve todo por diseño; no es un veredicto sobre el contenido de la respuesta. Los roles se derivan de `@PreAuthorize` o, si no hay, de la matriz (`authorization-matrix.csv`, que **en develop ya tiene columna `PLATFORM_ADMIN`**: corrige parte de H14). Un "ALLOW" de la matriz significa solo "no 401/403", no "ve datos".

| Endpoint | Método | Roles permitidos | Ownership verificado | Riesgo | Hallazgo | Archivo:línea | Propuesta |
|---|---|---|---|---|---|---|---|
| `/me/section-enrollments/{id}/attendance` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí | bajo |  | academicrecord/controller/MeAcademicRecordController:45 |  |
| `/me/section-enrollments/{id}/attendance/risk` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí | bajo |  | academicrecord/controller/MeAcademicRecordController:50 |  |
| `/me/section-enrollments/{id}/grade-items` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí | bajo |  | academicrecord/controller/MeAcademicRecordController:55 |  |
| `/me/attendance/{id}/justify` | POST | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí | bajo |  | academicrecord/controller/MeAcademicRecordController:60 |  |
| `/me/course-section-enrollments` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no verificado | ? |  | academicrecord/controller/MeCourseSectionEnrollmentController:46 |  |
| `/me/course-section-enrollments/{id}` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí | bajo |  | academicrecord/controller/MeCourseSectionEnrollmentController:51 |  |
| `/me/course-section-enrollments/{id}/attendance` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí | bajo |  | academicrecord/controller/MeCourseSectionEnrollmentController:56 |  |
| `/me/course-section-enrollments/{id}/attendance/risk` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí | bajo |  | academicrecord/controller/MeCourseSectionEnrollmentController:61 |  |
| `/me/course-section-enrollments/{id}/grade-items` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí | bajo |  | academicrecord/controller/MeCourseSectionEnrollmentController:66 |  |
| `/academic-offering-cycles/{id}/submit` | POST | ADMINISTRATIVO/PRECEPTOR | no aplica | bajo |  | academicstructure/controller/AcademicOfferingCycleController:105 |  |
| `/academic-offering-cycles/{id}/approve` | POST | DIRECTOR | no aplica | bajo |  | academicstructure/controller/AcademicOfferingCycleController:112 |  |
| `/academic-offering-cycles/{id}/reject` | POST | DIRECTOR | no aplica | bajo |  | academicstructure/controller/AcademicOfferingCycleController:119 |  |
| `/academic-offering-cycles/{id}/sections` | GET | autenticado | no aplica | bajo |  | academicstructure/controller/AcademicOfferingCycleController:126 |  |
| `/subject-sections/{id}/modification-request` | POST | ADMINISTRATIVO/PRECEPTOR | no aplica | bajo |  | academicstructure/controller/AcademicOfferingCycleController:132 |  |
| `/subject-sections/{id}/modification-request/approve` | POST | DIRECTOR | no aplica | bajo |  | academicstructure/controller/AcademicOfferingCycleController:139 |  |
| `/subject-sections/{id}/modification-request/reject` | POST | DIRECTOR | no aplica | bajo |  | academicstructure/controller/AcademicOfferingCycleController:146 |  |
| `/academic-offering-cycles` | POST | ADMINISTRATIVO/PRECEPTOR | no aplica | bajo |  | academicstructure/controller/AcademicOfferingCycleController:75 |  |
| `/academic-offering-cycles` | GET | autenticado | no aplica | bajo |  | academicstructure/controller/AcademicOfferingCycleController:82 |  |
| `/academic-offering-cycles/{id}` | GET | autenticado | no aplica | bajo |  | academicstructure/controller/AcademicOfferingCycleController:92 |  |
| `/academic-offering-cycles/{id}/sections` | POST | ADMINISTRATIVO/PRECEPTOR | no aplica | bajo |  | academicstructure/controller/AcademicOfferingCycleController:98 |  |
| `/classrooms` | POST | ADMINISTRATIVO/PRECEPTOR | no aplica | bajo |  | academicstructure/controller/ClassroomController:46 |  |
| `/classrooms` | GET | autenticado | no aplica | bajo |  | academicstructure/controller/ClassroomController:53 |  |
| `/classrooms/{id}/deactivate` | POST | ADMINISTRATIVO/PRECEPTOR | no aplica | bajo |  | academicstructure/controller/ClassroomController:59 |  |
| `/terms/{id}/classrooms/availability` | GET | autenticado | no aplica | bajo |  | academicstructure/controller/ClassroomController:66 |  |
| `/courses` | POST | ADMINISTRATIVO | no aplica | bajo |  | academicstructure/controller/CourseController:43 |  |
| `/courses/{id}` | PUT | ADMINISTRATIVO | no aplica | bajo | catálogo/ABM global; mass assignment en Update* sin @Valid (A4) | academicstructure/controller/CourseController:50 |  |
| `/courses/{id}/deactivate` | POST | ADMINISTRATIVO | no aplica | bajo |  | academicstructure/controller/CourseController:56 |  |
| `/courses/{id}/activate` | POST | ADMINISTRATIVO | no aplica | bajo |  | academicstructure/controller/CourseController:63 |  |
| `/courses` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no aplica | bajo |  | academicstructure/controller/CourseController:70 |  |
| `/courses/{id}/catalog-visibility` | PUT | ADMINISTRATIVO | no aplica | bajo | catálogo/ABM global; mass assignment en Update* sin @Valid (A4) | academicstructure/controller/CourseController:76 |  |
| `/courses/{id}` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no aplica | bajo |  | academicstructure/controller/CourseController:83 |  |
| `/courses/{id}/pricing` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no aplica | bajo |  | academicstructure/controller/CourseController:88 |  |
| `/course-subjects/{id}/sections` | POST | ADMINISTRATIVO/PRECEPTOR | no aplica | bajo |  | academicstructure/controller/CourseSectionController:35 |  |
| `/course-sections/{id}` | PUT | ADMINISTRATIVO/PRECEPTOR | no aplica | bajo | catálogo/ABM global; mass assignment en Update* sin @Valid (A4) | academicstructure/controller/CourseSectionController:42 |  |
| `/course-sections/{id}/deactivate` | POST | ADMINISTRATIVO/PRECEPTOR | no aplica | bajo |  | academicstructure/controller/CourseSectionController:48 |  |
| `/course-sections/{id}/activate` | POST | ADMINISTRATIVO/PRECEPTOR | no aplica | bajo |  | academicstructure/controller/CourseSectionController:55 |  |
| `/course-subjects/{id}/sections` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no aplica | bajo |  | academicstructure/controller/CourseSectionController:62 |  |
| `/course-sections/{id}` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no aplica | bajo |  | academicstructure/controller/CourseSectionController:67 |  |
| `/course-sections/{id}/instructors` | POST | ADMINISTRATIVO/PRECEPTOR | no aplica | bajo |  | academicstructure/controller/CourseSectionController:72 |  |
| `/course-sections/{id}/instructors` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no aplica | bajo |  | academicstructure/controller/CourseSectionController:80 |  |
| `/course-sections/{id}/instructors/{assignmentId}` | DELETE | ADMINISTRATIVO/PRECEPTOR | no aplica | bajo |  | academicstructure/controller/CourseSectionController:85 |  |
| `/courses/{id}/subjects` | POST | ADMINISTRATIVO | no aplica | bajo |  | academicstructure/controller/CourseSubjectController:31 |  |
| `/course-subjects/{id}` | PUT | ADMINISTRATIVO | no aplica | bajo | catálogo/ABM global; mass assignment en Update* sin @Valid (A4) | academicstructure/controller/CourseSubjectController:38 |  |
| `/courses/{id}/subjects` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no aplica | bajo |  | academicstructure/controller/CourseSubjectController:44 |  |
| `/course-subjects/{id}` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no aplica | bajo |  | academicstructure/controller/CourseSubjectController:49 |  |
| `/course-subjects/{id}/deactivate` | POST | ADMINISTRATIVO | no aplica | bajo |  | academicstructure/controller/CourseSubjectController:54 |  |
| `/course-subjects/{id}/activate` | POST | ADMINISTRATIVO | no aplica | bajo |  | academicstructure/controller/CourseSubjectController:61 |  |
| `/elective-groups` | POST | ADMINISTRATIVO | no aplica | bajo |  | academicstructure/controller/ElectiveGroupController:32 |  |
| `/elective-groups/{id}` | PUT | ADMINISTRATIVO | no aplica | bajo | catálogo/ABM global; mass assignment en Update* sin @Valid (A4) | academicstructure/controller/ElectiveGroupController:39 |  |
| `/elective-groups` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no aplica | bajo |  | academicstructure/controller/ElectiveGroupController:45 |  |
| `/elective-groups/{id}` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no aplica | bajo |  | academicstructure/controller/ElectiveGroupController:50 |  |
| `/programs/{id}/elective-groups` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no aplica | bajo |  | academicstructure/controller/ElectiveGroupController:55 |  |
| `/programs/{id}/elective-groups` | POST | ADMINISTRATIVO | no aplica | bajo |  | academicstructure/controller/ElectiveGroupController:60 |  |
| `/programs/{id}/elective-groups/{groupId}` | DELETE | ADMINISTRATIVO | no aplica | bajo |  | academicstructure/controller/ElectiveGroupController:66 |  |
| `/holidays` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no aplica | bajo |  | academicstructure/controller/HolidayController:19 |  |
| `/instructors` | GET | ADMINISTRATIVO/DIRECTOR/PRECEPTOR | no aplica | bajo |  | academicstructure/controller/InstructorController:20 |  |
| `/me/teaching-sections` | GET | DOCENTE | no verificado | ? |  | academicstructure/controller/MeTeachingSectionController:24 |  |
| `/programs` | POST | ADMINISTRATIVO | no aplica | bajo |  | academicstructure/controller/ProgramController:40 |  |
| `/programs/{id}` | PUT | ADMINISTRATIVO | no aplica | bajo | catálogo/ABM global; mass assignment en Update* sin @Valid (A4) | academicstructure/controller/ProgramController:47 |  |
| `/programs/{id}/deactivate` | POST | ADMINISTRATIVO | no aplica | bajo |  | academicstructure/controller/ProgramController:53 |  |
| `/programs/{id}/activate` | POST | ADMINISTRATIVO | no aplica | bajo |  | academicstructure/controller/ProgramController:60 |  |
| `/programs` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no aplica | bajo |  | academicstructure/controller/ProgramController:67 |  |
| `/programs/{id}/catalog-visibility` | PUT | ADMINISTRATIVO | no aplica | bajo | catálogo/ABM global; mass assignment en Update* sin @Valid (A4) | academicstructure/controller/ProgramController:73 |  |
| `/programs/{id}` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no aplica | bajo |  | academicstructure/controller/ProgramController:80 |  |
| `/programs/{id}/pricing` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no aplica | bajo |  | academicstructure/controller/ProgramController:85 |  |
| `/program-subjects/corequisites/{id}` | DELETE | ADMINISTRATIVO | no aplica | bajo |  | academicstructure/controller/ProgramSubjectController:104 |  |
| `/programs/{id}/subjects` | POST | ADMINISTRATIVO | no aplica | bajo |  | academicstructure/controller/ProgramSubjectController:36 |  |
| `/program-subjects/{id}` | PUT | ADMINISTRATIVO | no aplica | bajo | catálogo/ABM global; mass assignment en Update* sin @Valid (A4) | academicstructure/controller/ProgramSubjectController:43 |  |
| `/programs/{id}/subjects` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no aplica | bajo |  | academicstructure/controller/ProgramSubjectController:49 |  |
| `/program-subjects/{id}` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no aplica | bajo |  | academicstructure/controller/ProgramSubjectController:54 |  |
| `/program-subjects/{id}/deactivate` | POST | ADMINISTRATIVO | no aplica | bajo |  | academicstructure/controller/ProgramSubjectController:59 |  |
| `/program-subjects/{id}/activate` | POST | ADMINISTRATIVO | no aplica | bajo |  | academicstructure/controller/ProgramSubjectController:66 |  |
| `/program-subjects/{id}/prerequisites` | POST | ADMINISTRATIVO | no aplica | bajo |  | academicstructure/controller/ProgramSubjectController:73 |  |
| `/program-subjects/{id}/prerequisites` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no aplica | bajo |  | academicstructure/controller/ProgramSubjectController:80 |  |
| `/program-subjects/prerequisites/{id}` | DELETE | ADMINISTRATIVO | no aplica | bajo |  | academicstructure/controller/ProgramSubjectController:85 |  |
| `/program-subjects/{id}/corequisites` | POST | ADMINISTRATIVO | no aplica | bajo |  | academicstructure/controller/ProgramSubjectController:92 |  |
| `/program-subjects/{id}/corequisites` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no aplica | bajo |  | academicstructure/controller/ProgramSubjectController:99 |  |
| `/subjects` | POST | ADMINISTRATIVO | no aplica | bajo |  | academicstructure/controller/SubjectController:34 |  |
| `/subjects/{id}` | PUT | ADMINISTRATIVO | no aplica | bajo | catálogo/ABM global; mass assignment en Update* sin @Valid (A4) | academicstructure/controller/SubjectController:41 |  |
| `/subjects/{id}/submit-for-approval` | POST | ADMINISTRATIVO | no aplica | bajo |  | academicstructure/controller/SubjectController:47 |  |
| `/subjects/{id}/approve` | POST | DIRECTOR | no aplica | bajo |  | academicstructure/controller/SubjectController:53 |  |
| `/subjects/{id}/reject` | POST | DIRECTOR | no aplica | bajo |  | academicstructure/controller/SubjectController:59 |  |
| `/subjects/{id}/deactivate` | POST | ADMINISTRATIVO/DIRECTOR | no aplica | bajo |  | academicstructure/controller/SubjectController:65 |  |
| `/subjects/{id}/activate` | POST | ADMINISTRATIVO/DIRECTOR | no aplica | bajo |  | academicstructure/controller/SubjectController:72 |  |
| `/subjects` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no aplica | bajo |  | academicstructure/controller/SubjectController:79 |  |
| `/subjects/{id}` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no aplica | bajo |  | academicstructure/controller/SubjectController:84 |  |
| `/subjects/{id}/sections` | POST | ADMINISTRATIVO/PRECEPTOR | no aplica | bajo |  | academicstructure/controller/SubjectSectionController:35 |  |
| `/program-sections/{id}` | PUT | ADMINISTRATIVO/PRECEPTOR | no aplica | bajo | catálogo/ABM global; mass assignment en Update* sin @Valid (A4) | academicstructure/controller/SubjectSectionController:42 |  |
| `/program-sections/{id}/deactivate` | POST | ADMINISTRATIVO/PRECEPTOR | no aplica | bajo |  | academicstructure/controller/SubjectSectionController:48 |  |
| `/program-sections/{id}/activate` | POST | ADMINISTRATIVO/PRECEPTOR | no aplica | bajo |  | academicstructure/controller/SubjectSectionController:55 |  |
| `/subjects/{id}/sections` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no aplica | bajo |  | academicstructure/controller/SubjectSectionController:62 |  |
| `/program-sections/{id}` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no aplica | bajo |  | academicstructure/controller/SubjectSectionController:67 |  |
| `/program-sections/{id}/instructors` | POST | ADMINISTRATIVO/PRECEPTOR | no aplica | bajo |  | academicstructure/controller/SubjectSectionController:72 |  |
| `/program-sections/{id}/instructors` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no aplica | bajo |  | academicstructure/controller/SubjectSectionController:80 |  |
| `/program-sections/{id}/instructors/{assignmentId}` | DELETE | ADMINISTRATIVO/PRECEPTOR | no aplica | bajo |  | academicstructure/controller/SubjectSectionController:85 |  |
| `/terms/{id}/enrollment/open` | POST | ADMINISTRATIVO/PRECEPTOR | no aplica | bajo |  | academicstructure/controller/TermController:100 |  |
| `/terms/{id}/enrollment/close` | POST | ADMINISTRATIVO/PRECEPTOR | no aplica | bajo |  | academicstructure/controller/TermController:107 |  |
| `/terms/{id}/enrollment/clear-override` | POST | ADMINISTRATIVO/PRECEPTOR | no aplica | bajo |  | academicstructure/controller/TermController:114 |  |
| `/terms` | POST | ADMINISTRATIVO/PRECEPTOR | no aplica | bajo |  | academicstructure/controller/TermController:63 |  |
| `/terms/{id}` | PUT | ADMINISTRATIVO/PRECEPTOR | no aplica | bajo | catálogo/ABM global; mass assignment en Update* sin @Valid (A4) | academicstructure/controller/TermController:70 |  |
| `/terms/{id}/deactivate` | POST | ADMINISTRATIVO/PRECEPTOR | no aplica | bajo |  | academicstructure/controller/TermController:76 |  |
| `/terms/{id}/activate` | POST | ADMINISTRATIVO/PRECEPTOR | no aplica | bajo |  | academicstructure/controller/TermController:83 |  |
| `/terms` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no aplica | bajo |  | academicstructure/controller/TermController:90 |  |
| `/terms/{id}` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no aplica | bajo |  | academicstructure/controller/TermController:95 |  |
| `/course-sections/{sectionId}/audience-preview` | POST | DOCENTE | sí | bajo | SectionMembership (sin fila en matriz) | announcement/controller/AnnouncementController:105 |  |
| `/announcements/{id}` | PUT | DOCENTE | sí | bajo | SectionMembership (sin fila en matriz) | announcement/controller/AnnouncementController:111 |  |
| `/announcements/{id}/recipients` | GET | DOCENTE | sí | bajo | SectionMembership (sin fila en matriz) | announcement/controller/AnnouncementController:118 |  |
| `/announcements/{id}` | DELETE | DOCENTE | sí | bajo | SectionMembership (sin fila en matriz) | announcement/controller/AnnouncementController:123 |  |
| `/subject-sections/{sectionId}/announcements` | POST | DOCENTE | sí | bajo | SectionMembership (sin fila en matriz) | announcement/controller/AnnouncementController:63 |  |
| `/course-sections/{sectionId}/announcements` | POST | DOCENTE | sí | bajo | SectionMembership (sin fila en matriz) | announcement/controller/AnnouncementController:70 |  |
| `/subject-sections/{sectionId}/announcements` | GET | DOCENTE | sí | bajo | SectionMembership (sin fila en matriz) | announcement/controller/AnnouncementController:77 |  |
| `/course-sections/{sectionId}/announcements` | GET | DOCENTE | sí | bajo | SectionMembership (sin fila en matriz) | announcement/controller/AnnouncementController:83 |  |
| `/subject-sections/{sectionId}/audience-segments` | GET | DOCENTE | sí | bajo | SectionMembership (sin fila en matriz) | announcement/controller/AnnouncementController:89 |  |
| `/course-sections/{sectionId}/audience-segments` | GET | DOCENTE | sí | bajo | SectionMembership (sin fila en matriz) | announcement/controller/AnnouncementController:94 |  |
| `/subject-sections/{sectionId}/audience-preview` | POST | DOCENTE | sí | bajo | SectionMembership (sin fila en matriz) | announcement/controller/AnnouncementController:99 |  |
| `/me/announcements` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no verificado | ? |  | announcement/controller/MeAnnouncementController:19 |  |
| `/attendance/{id}/change-requests` | POST | DOCENTE | no aplica | - |  | attendance/controller/AttendanceChangeRequestController:54 |  |
| `/attendance/change-requests` | GET | ADMINISTRATIVO/PRECEPTOR | no aplica | - |  | attendance/controller/AttendanceChangeRequestController:64 |  |
| `/me/attendance-change-requests` | GET | DOCENTE | no verificado | ? |  | attendance/controller/AttendanceChangeRequestController:71 |  |
| `/attendance/change-requests/{id}/approve` | POST | ADMINISTRATIVO/PRECEPTOR | no aplica | - |  | attendance/controller/AttendanceChangeRequestController:78 |  |
| `/attendance/change-requests/{id}/reject` | POST | ADMINISTRATIVO/PRECEPTOR | no aplica | - |  | attendance/controller/AttendanceChangeRequestController:84 |  |
| `/program-sections/{id}/attendance` | POST | DOCENTE | sí | bajo | AttendanceSectionAccess | attendance/controller/AttendanceController:135 |  |
| `/course-sections/{id}/attendance` | POST | DOCENTE | sí | bajo | AttendanceSectionAccess; sin fila ownership en matriz (A7) | attendance/controller/AttendanceController:145 |  |
| `/attendance/{id}/justify` | POST | ADMINISTRATIVO/DOCENTE/PRECEPTOR | NO | CRÍTICO | A1: sin ownership; DOCENTE ajeno justifica cualquier ausencia; reason/attachmentUrl sin @Size | attendance/controller/AttendanceController:155 | exigir requireOwn*Section vía sección del registro; fila de matriz |
| `/attendance/{id}/approve-justification` | POST | ADMINISTRATIVO/PRECEPTOR | no aplica | - |  | attendance/controller/AttendanceController:162 |  |
| `/attendance/{id}/reject-justification` | POST | ADMINISTRATIVO/PRECEPTOR | no aplica | - |  | attendance/controller/AttendanceController:168 |  |
| `/section-enrollments/{id}/attendance` | GET | ADMINISTRATIVO/DIRECTOR/PRECEPTOR | no aplica | - |  | attendance/controller/AttendanceController:174 |  |
| `/course-section-enrollments/{id}/attendance` | GET | ADMINISTRATIVO/DIRECTOR/PRECEPTOR | no aplica | - |  | attendance/controller/AttendanceController:180 |  |
| `/section-enrollments/{id}/attendance/risk` | GET | ADMINISTRATIVO/DIRECTOR/PRECEPTOR | no aplica | - |  | attendance/controller/AttendanceController:186 |  |
| `/course-section-enrollments/{id}/attendance/risk` | GET | ADMINISTRATIVO/DIRECTOR/PRECEPTOR | no aplica | - |  | attendance/controller/AttendanceController:192 |  |
| `/program-sections/{id}/roster` | GET | DOCENTE | sí (matriz+código) | bajo |  | attendance/controller/AttendanceController:198 |  |
| `/course-sections/{id}/roster` | GET | DOCENTE | sí | bajo | AttendanceSectionAccess; sin fila ownership en matriz (A7) | attendance/controller/AttendanceController:205 |  |
| `/program-sections/{id}/class-sessions/{date}` | GET | DOCENTE | sí (matriz+código) | bajo |  | attendance/controller/AttendanceController:212 |  |
| `/course-sections/{id}/class-sessions/{date}` | GET | DOCENTE | sí | bajo | AttendanceSectionAccess; sin fila ownership en matriz (A7) | attendance/controller/AttendanceController:220 |  |
| `/program-sections/{id}/class-sessions/{date}/cancel` | POST | DOCENTE | sí (matriz+código) | bajo |  | attendance/controller/AttendanceController:228 |  |
| `/course-sections/{id}/class-sessions/{date}/cancel` | POST | DOCENTE | sí | bajo | AttendanceSectionAccess; sin fila ownership en matriz (A7) | attendance/controller/AttendanceController:235 |  |
| `/program-sections/{id}/attendance/history` | GET | ADMINISTRATIVO/DIRECTOR/DOCENTE/PRECEPTOR | sí (matriz+código) | bajo |  | attendance/controller/AttendanceController:242 |  |
| `/course-sections/{id}/attendance/history` | GET | ADMINISTRATIVO/DIRECTOR/DOCENTE/PRECEPTOR | sí | bajo | AttendanceSectionAccess; sin fila ownership en matriz (A7) | attendance/controller/AttendanceController:249 |  |
| `/program-sections/{id}/attendance/absence-report` | GET | ADMINISTRATIVO/DIRECTOR/DOCENTE/PRECEPTOR | sí (matriz+código) | bajo |  | attendance/controller/AttendanceController:256 |  |
| `/course-sections/{id}/attendance/absence-report` | GET | ADMINISTRATIVO/DIRECTOR/DOCENTE/PRECEPTOR | sí | bajo | AttendanceSectionAccess; sin fila ownership en matriz (A7) | attendance/controller/AttendanceController:264 |  |
| `/program-sections/{id}/attendance/export` | GET | ADMINISTRATIVO/DIRECTOR/DOCENTE/PRECEPTOR | sí | bajo | AttendanceSectionAccess | attendance/controller/AttendanceController:272 |  |
| `/course-sections/{id}/attendance/export` | GET | ADMINISTRATIVO/DIRECTOR/DOCENTE/PRECEPTOR | sí | bajo | AttendanceSectionAccess; sin fila ownership en matriz (A7) | attendance/controller/AttendanceController:280 |  |
| `/attendance/justifications` | GET | ADMINISTRATIVO/PRECEPTOR | no aplica | - |  | attendance/controller/AttendanceJustificationController:30 |  |
| `/attendance/{id}/justification-attachment` | GET | ADMINISTRATIVO/PRECEPTOR | no aplica | - |  | attendance/controller/AttendanceJustificationController:38 |  |
| `/students/{studentId}/current-account/allocations` | POST | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/account/controller/CurrentAccountAllocationController:21 |  |
| `/me/program-enrollments/{id}/annual-upfront/quote` | GET | ALUMNO | sí (matriz+código) | bajo |  | billing/annualupfront/controller/AnnualUpfrontQuoteController:19 |  |
| `/program-enrollments/{id}/annual-upfront/quote` | GET | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/annualupfront/controller/AnnualUpfrontQuoteController:24 |  |
| `/me/annual-upfront-requests/{id}/discard` | POST | ALUMNO | sí (matriz+código) | bajo |  | billing/annualupfront/controller/AnnualUpfrontRequestController:32 |  |
| `/me/program-enrollments/{id}/annual-upfront-requests` | POST | ALUMNO | sí (matriz+código) | bajo |  | billing/annualupfront/controller/AnnualUpfrontRequestController:39 |  |
| `/me/annual-upfront-requests` | GET | ALUMNO | no verificado | ? |  | billing/annualupfront/controller/AnnualUpfrontRequestViewController:25 |  |
| `/me/annual-upfront-requests/{id}` | GET | ALUMNO | sí (matriz+código) | bajo |  | billing/annualupfront/controller/AnnualUpfrontRequestViewController:30 |  |
| `/me/program-enrollments/{id}/annual-upfront-requests` | GET | ALUMNO | sí (matriz+código) | bajo |  | billing/annualupfront/controller/AnnualUpfrontRequestViewController:35 |  |
| `/annual-upfront-requests/{id}` | GET | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/annualupfront/controller/AnnualUpfrontRequestViewController:40 |  |
| `/program-enrollments/{id}/annual-upfront-requests` | GET | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/annualupfront/controller/AnnualUpfrontRequestViewController:45 |  |
| `/annual-upfront-requests` | GET | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/annualupfront/controller/AnnualUpfrontRequestViewController:50 |  |
| `/authorization-requests` | GET | ADMINISTRATIVO/DIRECTOR | sí (parcial) | medio | AuthorizationCallerAccess.requireMayDecide (approve/reject); GET{id} visible a todos los roles según matriz: contenido no verificado | billing/authorization/controller/AuthorizationRequestController:48 |  |
| `/authorization-requests/{id}` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí (parcial) | medio | AuthorizationCallerAccess.requireMayDecide (approve/reject); GET{id} visible a todos los roles según matriz: contenido no verificado | billing/authorization/controller/AuthorizationRequestController:59 |  |
| `/authorization-requests/{id}/approve` | POST | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí (parcial) | medio | AuthorizationCallerAccess.requireMayDecide (approve/reject); GET{id} visible a todos los roles según matriz: contenido no verificado | billing/authorization/controller/AuthorizationRequestController:65 |  |
| `/authorization-requests/{id}/reject` | POST | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí (parcial) | medio | AuthorizationCallerAccess.requireMayDecide (approve/reject); GET{id} visible a todos los roles según matriz: contenido no verificado | billing/authorization/controller/AuthorizationRequestController:71 |  |
| `/authorization-requests/{id}/withdraw` | POST | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí (parcial) | medio | AuthorizationCallerAccess.requireMayDecide (approve/reject); GET{id} visible a todos los roles según matriz: contenido no verificado | billing/authorization/controller/AuthorizationRequestController:77 |  |
| `/collection-reminders/impact` | POST | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/collections/controller/CollectionReminderImpactController:25 |  |
| `/program-enrollments/{id}/payment-standing` | GET | ADMINISTRATIVO/DIRECTOR/PRECEPTOR | no verificado (billing superficial) | - |  | billing/collections/controller/EnrollmentPaymentStandingController:26 |  |
| `/course-enrollments/{id}/payment-standing` | GET | ADMINISTRATIVO/DIRECTOR/PRECEPTOR | no verificado (billing superficial) | - |  | billing/collections/controller/EnrollmentPaymentStandingController:33 |  |
| `/program-enrollments/{id}/payment-standing/history` | GET | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/collections/controller/EnrollmentPaymentStandingController:40 |  |
| `/course-enrollments/{id}/payment-standing/history` | GET | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/collections/controller/EnrollmentPaymentStandingController:47 |  |
| `/collection-reminders/contact-list` | GET | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/collections/controller/OverdueContactListController:25 |  |
| `/billing-configuration/collection-reminder-schedules` | GET | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/configuration/controller/CollectionReminderScheduleController:55 |  |
| `/billing-configuration/collection-reminder-schedules/{group}/changes` | POST | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/configuration/controller/CollectionReminderScheduleController:61 |  |
| `/billing-configuration/collection-reminder-schedules/{group}/validation` | POST | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/configuration/controller/CollectionReminderScheduleController:67 |  |
| `/billing-configuration/collection-reminder-schedules/{group}/versions` | GET | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/configuration/controller/CollectionReminderScheduleController:73 |  |
| `/billing-configuration/collection-reminder-schedules/{group}/exceptions/{targetId}/changes` | POST | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/configuration/controller/CollectionReminderScheduleController:79 |  |
| `/billing-configuration/collection-reminder-schedules/{group}/exceptions/{targetId}/validation` | POST | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/configuration/controller/CollectionReminderScheduleController:86 |  |
| `/billing-configuration/collection-reminder-schedules/{group}/exceptions/{targetId}/versions` | GET | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/configuration/controller/CollectionReminderScheduleController:93 |  |
| `/billing-configuration/collection-reminder-schedules/{group}/exceptions/{targetId}/removal` | POST | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/configuration/controller/CollectionReminderScheduleController:99 |  |
| `/billing-configuration/COLLECTION_REMINDERS/topics/COLLECTION_REMINDERS/changes` | POST | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/configuration/controller/CollectionReminderSettingsController:52 |  |
| `/billing-configuration/COLLECTION_REMINDERS/topics/COLLECTION_REMINDERS/validation` | POST | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/configuration/controller/CollectionReminderSettingsController:66 |  |
| `/billing-configuration/COLLECTION_REMINDERS/topics/COLLECTION_REMINDERS/versions` | GET | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/configuration/controller/CollectionReminderSettingsController:73 |  |
| `/bank-transfer-receipts` | GET | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/controller/BankTransferReceiptController:55 |  |
| `/bank-transfer-receipts/{id}/file` | GET | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/controller/BankTransferReceiptController:61 |  |
| `/bank-transfer-receipts/{id}/approve` | POST | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/controller/BankTransferReceiptController:72 |  |
| `/bank-transfer-receipts/{id}/reject` | POST | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/controller/BankTransferReceiptController:80 |  |
| `/billing/configuration-alerts` | GET | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/controller/BillingConfigurationAlertController:21 |  |
| `/billing-periods` | POST | DIRECTOR | no verificado (billing superficial) | - |  | billing/controller/BillingPeriodController:31 |  |
| `/billing-periods/current` | GET | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/controller/BillingPeriodController:38 |  |
| `/financial-dashboard` | GET | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/controller/FinancialDashboardController:30 |  |
| `/financial-dashboard/debtors` | GET | DIRECTOR | no verificado (billing superficial) | - |  | billing/controller/FinancialDashboardController:36 |  |
| `/course-enrollments/{id}/invoices` | GET | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/controller/InvoiceController:28 |  |
| `/program-enrollments/{id}/invoices` | GET | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/controller/InvoiceController:34 |  |
| `/invoices/{id}/price-breakdown` | GET | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/controller/InvoiceController:40 |  |
| `/late-payment-settings` | POST | DIRECTOR | no verificado (billing superficial) | - |  | billing/controller/LatePaymentSettingsController:31 |  |
| `/late-payment-settings/current` | GET | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/controller/LatePaymentSettingsController:38 |  |
| `/me/program-enrollments/{id}/invoices` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí | bajo |  | billing/controller/MeInvoiceController:103 |  |
| `/me/enrollment-payment-status` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no verificado | ? |  | billing/controller/MeInvoiceController:109 |  |
| `/me/invoices/{id}/mp-preference` | POST | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí | bajo |  | billing/controller/MeInvoiceController:70 |  |
| `/me/invoices/{id}/bank-transfer-receipts` | POST | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí | bajo |  | billing/controller/MeInvoiceController:78 |  |
| `/me/bank-transfer-receipts` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no verificado | ? |  | billing/controller/MeInvoiceController:85 |  |
| `/me/invoices/{id}/price-breakdown` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí | bajo |  | billing/controller/MeInvoiceController:91 |  |
| `/me/course-enrollments/{id}/invoices` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí | bajo |  | billing/controller/MeInvoiceController:97 |  |
| `/payments/mp-webhook` | POST | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no aplica | ver H4-H6,H20 | endpoint público (línea base) | billing/controller/MpWebhookController:25 |  |
| `/payment-config` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no aplica | bajo | respuesta con alias/CBU visibles a todos los roles: intencional (pago por transferencia) | billing/controller/PaymentGatewayConfigController:52 |  |
| `/payment-config` | PUT | DIRECTOR | no aplica | bajo | respuesta con alias/CBU visibles a todos los roles: intencional (pago por transferencia) | billing/controller/PaymentGatewayConfigController:58 |  |
| `/payment-config/qr` | POST | DIRECTOR | no aplica | bajo | respuesta con alias/CBU visibles a todos los roles: intencional (pago por transferencia) | billing/controller/PaymentGatewayConfigController:65 |  |
| `/payment-config/qr-image` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no aplica | bajo | respuesta con alias/CBU visibles a todos los roles: intencional (pago por transferencia) | billing/controller/PaymentGatewayConfigController:71 |  |
| `/courses/{id}/payment-plan-options` | POST | DIRECTOR | no verificado (billing superficial) | - |  | billing/controller/PaymentPlanOptionController:31 |  |
| `/programs/{id}/payment-plan-options` | POST | DIRECTOR | no verificado (billing superficial) | - |  | billing/controller/PaymentPlanOptionController:39 |  |
| `/course-enrollments/{id}/payment-plan` | POST | ADMINISTRATIVO/ALUMNO | sí | bajo | guard.validateOwnershipIfStudent | billing/controller/PaymentPlanSelectionController:31 |  |
| `/program-enrollments/{id}/payment-plan` | POST | ADMINISTRATIVO/ALUMNO | sí | bajo | guard.validateOwnershipIfStudent | billing/controller/PaymentPlanSelectionController:39 |  |
| `/year-billing-templates/{id}/configuration` | PATCH | DIRECTOR | no verificado (billing superficial) | - |  | billing/controller/ProgramYearBillingTemplateController:106 |  |
| `/cohorts/{id}/entry-fee-discount` | PATCH | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/controller/ProgramYearBillingTemplateController:113 |  |
| `/programs/{id}/cohorts` | GET | autenticado | no verificado (billing superficial) | - |  | billing/controller/ProgramYearBillingTemplateController:119 |  |
| `/programs/{id}/year-billing-templates` | POST | DIRECTOR | no verificado (billing superficial) | - |  | billing/controller/ProgramYearBillingTemplateController:78 |  |
| `/year-billing-templates/{id}/cohorts` | POST | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/controller/ProgramYearBillingTemplateController:86 |  |
| `/year-billing-templates/{id}/cohorts` | GET | ADMINISTRATIVO/ALUMNO/DIRECTOR | no verificado (billing superficial) | - |  | billing/controller/ProgramYearBillingTemplateController:93 |  |
| `/programs/{id}/year-billing-templates` | GET | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/controller/ProgramYearBillingTemplateController:99 |  |
| `/discount-definitions` | GET | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/discount/controller/DiscountDefinitionController:57 |  |
| `/discount-definitions/{id}` | GET | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/discount/controller/DiscountDefinitionController:65 |  |
| `/discount-definitions` | POST | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/discount/controller/DiscountDefinitionController:75 |  |
| `/discount-definitions/validation` | POST | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/discount/controller/DiscountDefinitionController:84 |  |
| `/discount-definitions/{id}/closure` | POST | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/discount/controller/DiscountDefinitionController:95 |  |
| `/courses/{id}/promotions` | POST | DIRECTOR | no verificado (billing superficial) | - |  | billing/discount/controller/PromotionController:55 |  |
| `/programs/{id}/promotions` | POST | DIRECTOR | no verificado (billing superficial) | - |  | billing/discount/controller/PromotionController:64 |  |
| `/promotions/{id}/close` | POST | DIRECTOR | no verificado (billing superficial) | - |  | billing/discount/controller/PromotionController:73 |  |
| `/promotions` | GET | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/discount/controller/PromotionController:81 |  |
| `/reports/billing/promotions/lost-benefits` | GET | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/discount/controller/PromotionController:87 |  |
| `/student-discounts` | GET | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/discount/controller/StudentDiscountController:104 |  |
| `/students/{studentId}/student-discounts` | GET | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/discount/controller/StudentDiscountController:115 |  |
| `/program-enrollments/{id}/student-discounts/preview` | POST | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/discount/controller/StudentDiscountController:121 |  |
| `/course-enrollments/{id}/student-discounts/preview` | POST | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/discount/controller/StudentDiscountController:127 |  |
| `/student-discounts/{id}/revocation` | POST | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/discount/controller/StudentDiscountController:134 |  |
| `/program-enrollments/{id}/student-discounts` | POST | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/discount/controller/StudentDiscountController:67 |  |
| `/course-enrollments/{id}/student-discounts` | POST | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/discount/controller/StudentDiscountController:77 |  |
| `/program-enrollments/{id}/student-discounts` | GET | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/discount/controller/StudentDiscountController:86 |  |
| `/course-enrollments/{id}/student-discounts` | GET | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/discount/controller/StudentDiscountController:92 |  |
| `/me/student-discounts` | GET | ALUMNO | no verificado | ? |  | billing/discount/controller/StudentDiscountController:98 |  |
| `/invoices/{invoiceId}/credit-notes` | POST | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/note/controller/CreditNoteController:44 |  |
| `/students/{studentId}/credit-notes` | GET | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/note/controller/CreditNoteController:54 |  |
| `/me/credit-notes` | GET | ALUMNO | no verificado | ? |  | billing/note/controller/CreditNoteController:60 |  |
| `/invoices/{invoiceId}/cancellations/preview` | POST | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/note/controller/InvoiceCancellationController:33 |  |
| `/invoices/{invoiceId}/cancellations` | POST | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/note/controller/InvoiceCancellationController:39 |  |
| `/me/bank-transfer-receipts` | POST | ALUMNO | no verificado | ? |  | billing/payment/controller/BankTransferReceiptSubmissionController:44 |  |
| `/students/{studentId}/bank-transfer-receipts` | POST | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/payment/controller/BankTransferReceiptSubmissionController:68 |  |
| `/payments/{paymentId}/approval-revocation` | POST | DIRECTOR | no verificado (billing superficial) | - |  | billing/payment/controller/PaymentReversalController:37 |  |
| `/payments/{paymentId}/chargebacks` | POST | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/payment/controller/PaymentReversalController:48 |  |
| `/chargebacks/{chargebackId}/reversal` | POST | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/payment/controller/PaymentReversalController:60 |  |
| `/payments/{paymentId}/chargebacks/preview` | POST | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/payment/controller/PaymentReversalPreviewController:26 |  |
| `/chargebacks/{chargebackId}/reversal/preview` | POST | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/payment/controller/PaymentReversalPreviewController:35 |  |
| `/payments/{paymentId}/approval-revocation/preview` | POST | DIRECTOR | no verificado (billing superficial) | - |  | billing/payment/controller/PaymentReversalPreviewController:44 |  |
| `/me/refunds` | GET | ALUMNO | no verificado | ? |  | billing/payment/controller/RefundController:102 |  |
| `/students/{studentId}/refund-requests` | GET | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/payment/controller/RefundController:108 |  |
| `/me/refund-requests` | GET | ALUMNO | no verificado | ? |  | billing/payment/controller/RefundController:115 |  |
| `/me/refund-requests` | POST | ALUMNO | no verificado | ? |  | billing/payment/controller/RefundController:50 |  |
| `/students/{studentId}/refund-requests` | POST | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/payment/controller/RefundController:62 |  |
| `/refunds/{refundId}/completion` | POST | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/payment/controller/RefundController:74 |  |
| `/refunds/{refundId}/failure` | POST | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/payment/controller/RefundController:85 |  |
| `/students/{studentId}/refunds` | GET | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/payment/controller/RefundController:95 |  |
| `/me/refund-requests/preview` | POST | ALUMNO | no verificado | ? |  | billing/payment/controller/RefundPreviewController:34 |  |
| `/students/{studentId}/refund-requests/preview` | POST | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/payment/controller/RefundPreviewController:41 |  |
| `/me/refund-eligibility` | GET | ALUMNO | no verificado | ? |  | billing/payment/controller/RefundPreviewController:50 |  |
| `/students/{studentId}/refund-eligibility` | GET | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/payment/controller/RefundPreviewController:56 |  |
| `/me/credit-balance` | GET | ALUMNO | no verificado | ? |  | billing/payment/controller/StudentCreditBalanceController:29 |  |
| `/students/{studentId}/credit-balance` | GET | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/payment/controller/StudentCreditBalanceController:35 |  |
| `/students/{studentId}/cash-payments` | POST | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/payment/controller/StudentPaymentController:46 |  |
| `/students/{studentId}/cash-payments/preview` | POST | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/payment/controller/StudentPaymentController:58 |  |
| `/students/{studentId}/payments` | GET | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/payment/controller/StudentPaymentController:67 |  |
| `/me/payments` | GET | ALUMNO | no verificado | ? |  | billing/payment/controller/StudentPaymentController:73 |  |
| `/price-versions/{priceVersionId}/cancellation` | POST | DIRECTOR | no verificado (billing superficial) | - |  | billing/pricing/controller/PriceController:101 |  |
| `/prices` | GET | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/pricing/controller/PriceController:59 |  |
| `/prices/{priceId}/versions` | GET | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/pricing/controller/PriceController:65 |  |
| `/prices/{priceId}/versions/impact` | POST | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/pricing/controller/PriceController:71 |  |
| `/prices/{priceId}/versions` | POST | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/pricing/controller/PriceController:78 |  |
| `/prices/{priceId}/versions/validation` | POST | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/pricing/controller/PriceController:93 |  |
| `/billing/metrics/first-month` | GET | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/reporting/controller/BillingMetricsController:41 |  |
| `/billing/metrics/{panel}` | GET | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/reporting/controller/BillingMetricsController:46 |  |
| `/students/{id}/billing-overview` | GET | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/reporting/controller/StudentBillingOverviewController:27 |  |
| `/billing-run-alerts` | GET | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/run/controller/BillingRunAlertController:27 |  |
| `/billing-runs` | GET | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/run/controller/BillingRunController:38 |  |
| `/billing-runs/executions` | POST | DIRECTOR | no verificado (billing superficial) | - |  | billing/run/controller/BillingRunController:45 |  |
| `/billing-runs/{nightlyRunId}` | GET | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/run/controller/BillingRunController:52 |  |
| `/billing-runs/{nightlyRunId}/steps/{step}/items` | GET | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/run/controller/BillingRunController:57 |  |
| `/monthly-invoice-runs/manual-issuances` | POST | DIRECTOR | no verificado (billing superficial) | - |  | billing/run/controller/ManualMonthlyInvoiceIssuanceController:29 |  |
| `/monthly-invoice-runs` | GET | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/run/controller/MonthlyInvoiceRunController:47 |  |
| `/monthly-invoice-runs/{monthlyRunId}` | GET | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/run/controller/MonthlyInvoiceRunController:56 |  |
| `/monthly-invoice-runs/{monthlyRunId}/items` | GET | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/run/controller/MonthlyInvoiceRunController:61 |  |
| `/monthly-invoice-runs/{monthlyRunId}/draft-invoices` | GET | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/run/controller/MonthlyInvoiceRunController:70 |  |
| `/monthly-invoice-runs/{monthlyRunId}/items/{itemId}/retries` | POST | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/run/controller/MonthlyInvoiceRunController:76 |  |
| `/monthly-invoice-runs/simulations` | POST | ADMINISTRATIVO/DIRECTOR | no verificado (billing superficial) | - |  | billing/run/controller/MonthlyInvoiceSimulationController:29 |  |
| `/students/{id}/course-enrollments` | POST | ADMINISTRATIVO/PRECEPTOR | no aplica | - |  | enrollment/controller/CourseEnrollmentController:40 |  |
| `/course-enrollments/{id}/withdraw` | POST | ADMINISTRATIVO/DIRECTOR | no aplica | - |  | enrollment/controller/CourseEnrollmentController:47 |  |
| `/students/{id}/course-enrollments` | GET | ADMINISTRATIVO/DIRECTOR/PRECEPTOR | no aplica | - |  | enrollment/controller/CourseEnrollmentController:55 |  |
| `/course-enrollments/{id}` | GET | ADMINISTRATIVO/DIRECTOR/PRECEPTOR | no aplica | - |  | enrollment/controller/CourseEnrollmentController:61 |  |
| `/course-enrollments/{id}/progress` | GET | ADMINISTRATIVO/DIRECTOR/PRECEPTOR | no aplica | - |  | enrollment/controller/CourseEnrollmentController:67 |  |
| `/course-enrollments/{id}/invoices/ad-hoc` | POST | ADMINISTRATIVO | no aplica | - |  | enrollment/controller/CourseEnrollmentController:73 |  |
| `/course-section-enrollments/{id}/withdraw` | POST | ADMINISTRATIVO/PRECEPTOR | no aplica | - |  | enrollment/controller/CourseSectionEnrollmentController:23 |  |
| `/course-enrollments/{id}/section-enrollments` | GET | ADMINISTRATIVO/DIRECTOR/PRECEPTOR | no aplica | - |  | enrollment/controller/CourseSectionEnrollmentController:30 |  |
| `/director-approval-requests` | POST | ADMINISTRATIVO/PRECEPTOR | no aplica | - |  | enrollment/controller/DirectorApprovalRequestController:49 |  |
| `/director-approval-requests` | GET | DIRECTOR | no aplica | - |  | enrollment/controller/DirectorApprovalRequestController:56 |  |
| `/director-approval-requests/{id}` | GET | DIRECTOR | no aplica | - |  | enrollment/controller/DirectorApprovalRequestController:63 |  |
| `/director-approval-requests/{id}/approve` | POST | DIRECTOR | no aplica | - |  | enrollment/controller/DirectorApprovalRequestController:69 |  |
| `/director-approval-requests/{id}/reject` | POST | DIRECTOR | no aplica | - |  | enrollment/controller/DirectorApprovalRequestController:77 |  |
| `/program-enrollments/{id}/enrollment-fee-exemptions` | POST | ADMINISTRATIVO/DIRECTOR | no aplica | - |  | enrollment/controller/EnrollmentFeeController:48 |  |
| `/enrollment-fee-exemptions/{id}/revoke` | POST | ADMINISTRATIVO/DIRECTOR | no aplica | - |  | enrollment/controller/EnrollmentFeeController:55 |  |
| `/program-enrollments/{id}/enrollment-fee-exemptions` | GET | ADMINISTRATIVO/DIRECTOR/PRECEPTOR | no aplica | - |  | enrollment/controller/EnrollmentFeeController:62 |  |
| `/program-enrollments/{id}/enrollment-fee-status` | GET | ADMINISTRATIVO/DIRECTOR/PRECEPTOR | no aplica | - |  | enrollment/controller/EnrollmentFeeController:68 |  |
| `/me/program-enrollments/{id}/enrollment-fee-status` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí (matriz+código) | bajo |  | enrollment/controller/EnrollmentFeeController:74 |  |
| `/me/course-enrollments` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no verificado | ? |  | enrollment/controller/MeCourseEnrollmentController:24 |  |
| `/me/program-enrollments` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no verificado | ? |  | enrollment/controller/MeEnrollmentController:118 |  |
| `/me/program-enrollments/{id}/progress` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí (matriz+código) | bajo |  | enrollment/controller/MeEnrollmentController:125 |  |
| `/me/section-enrollments` | POST | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no verificado | ? |  | enrollment/controller/MeEnrollmentController:133 |  |
| `/me/section-enrollments/{id}/withdraw` | POST | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí (matriz+código) | bajo |  | enrollment/controller/MeEnrollmentController:145 |  |
| `/me/section-enrollments/{id}/change-section` | POST | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no verificado | ? |  | enrollment/controller/MeEnrollmentController:153 |  |
| `/me/section-enrollments` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no verificado | ? |  | enrollment/controller/MeEnrollmentController:160 |  |
| `/me/course-enrollments` | POST | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no verificado | ? |  | enrollment/controller/MeEnrollmentController:73 |  |
| `/me/course-enrollment-applications` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no verificado | ? |  | enrollment/controller/MeEnrollmentController:99 |  |
| `/me/program-enrollment-applications/{id}/documents` | POST | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no verificado | ? |  | enrollment/controller/ProgramEnrollmentApplicationController:105 |  |
| `/me/documents` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no verificado | ? |  | enrollment/controller/ProgramEnrollmentApplicationController:114 |  |
| `/program-enrollment-applications` | GET | ADMINISTRATIVO/PRECEPTOR | no aplica | - |  | enrollment/controller/ProgramEnrollmentApplicationController:121 |  |
| `/program-enrollment-applications/{id}/approve` | POST | ADMINISTRATIVO/PRECEPTOR | no aplica | - |  | enrollment/controller/ProgramEnrollmentApplicationController:128 |  |
| `/program-enrollment-applications/{id}/reject` | POST | ADMINISTRATIVO/PRECEPTOR | no aplica | - |  | enrollment/controller/ProgramEnrollmentApplicationController:136 |  |
| `/me/program-enrollment-applications` | POST | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no verificado | ? |  | enrollment/controller/ProgramEnrollmentApplicationController:85 |  |
| `/me/program-enrollment-applications` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no verificado | ? |  | enrollment/controller/ProgramEnrollmentApplicationController:95 |  |
| `/students/{id}/program-enrollments` | POST | ADMINISTRATIVO/PRECEPTOR | no aplica | - |  | enrollment/controller/ProgramEnrollmentController:42 |  |
| `/program-enrollments/{id}/withdraw` | POST | ADMINISTRATIVO/DIRECTOR | no aplica | - |  | enrollment/controller/ProgramEnrollmentController:49 |  |
| `/students/{id}/program-enrollments` | GET | ADMINISTRATIVO/DIRECTOR/PRECEPTOR | no aplica | - |  | enrollment/controller/ProgramEnrollmentController:57 |  |
| `/program-enrollments/{id}` | GET | ADMINISTRATIVO/DIRECTOR/PRECEPTOR | no aplica | - |  | enrollment/controller/ProgramEnrollmentController:63 |  |
| `/program-enrollments/{id}/progress` | GET | ADMINISTRATIVO/DIRECTOR/PRECEPTOR | no aplica | - |  | enrollment/controller/ProgramEnrollmentController:69 |  |
| `/program-enrollments/{id}/attendance-summary` | GET | ADMINISTRATIVO/DIRECTOR/PRECEPTOR | no aplica | - |  | enrollment/controller/ProgramEnrollmentController:75 |  |
| `/program-enrollments/{id}/advance-billing-year` | POST | ADMINISTRATIVO/PRECEPTOR | no aplica | - |  | enrollment/controller/ProgramEnrollmentController:81 |  |
| `/program-enrollments/{id}/invoices/ad-hoc` | POST | ADMINISTRATIVO | no aplica | - |  | enrollment/controller/ProgramEnrollmentController:87 |  |
| `/prospects` | POST | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no aplica | ver H4-H6,H20 | endpoint público (línea base) | enrollment/controller/ProspectController:37 |  |
| `/prospects/{id}/documents` | POST | ADMINISTRATIVO/PRECEPTOR | no aplica | - |  | enrollment/controller/ProspectController:43 |  |
| `/prospects/{id}/documents` | GET | ADMINISTRATIVO/PRECEPTOR | no aplica | - |  | enrollment/controller/ProspectController:53 |  |
| `/prospects/{id}` | PUT | ADMINISTRATIVO/PRECEPTOR | no aplica | - |  | enrollment/controller/ProspectController:59 |  |
| `/prospects/{id}/confirm` | POST | ADMINISTRATIVO/PRECEPTOR | no aplica | - |  | enrollment/controller/ProspectController:66 |  |
| `/prospects/{id}/send-verification` | POST | ADMINISTRATIVO/PRECEPTOR | no aplica | - |  | enrollment/controller/ProspectController:72 |  |
| `/students/{id}/documents` | GET | ADMINISTRATIVO/DIRECTOR/PRECEPTOR | no aplica | - |  | enrollment/controller/StudentDocumentController:29 |  |
| `/program-enrollments/{id}/section-enrollments` | POST | ADMINISTRATIVO/PRECEPTOR | no aplica | - |  | enrollment/controller/SubjectSectionEnrollmentController:28 |  |
| `/section-enrollments/{id}/withdraw` | POST | ADMINISTRATIVO/PRECEPTOR | no aplica | - |  | enrollment/controller/SubjectSectionEnrollmentController:35 |  |
| `/section-enrollments/{id}/change-section` | POST | ADMINISTRATIVO/PRECEPTOR | no aplica | - |  | enrollment/controller/SubjectSectionEnrollmentController:42 |  |
| `/program-enrollments/{id}/section-enrollments` | GET | ADMINISTRATIVO/DIRECTOR/PRECEPTOR | no aplica | - |  | enrollment/controller/SubjectSectionEnrollmentController:48 |  |
| `/evaluation-schemes` | GET | ADMINISTRATIVO/DIRECTOR | no aplica | - |  | evaluation/controller/EvaluationSchemeController:29 |  |
| `/evaluation-schemes` | POST | ADMINISTRATIVO/DIRECTOR | no aplica | - |  | evaluation/controller/EvaluationSchemeController:37 |  |
| `/evaluation-schemes/{id}` | PUT | ADMINISTRATIVO/DIRECTOR | no aplica | - |  | evaluation/controller/EvaluationSchemeController:45 |  |
| `/exam-boards` | POST | ADMINISTRATIVO/PRECEPTOR | sí | bajo |  | evaluation/controller/ExamBoardController:52 |  |
| `/exam-boards` | GET | ADMINISTRATIVO/DIRECTOR/DOCENTE/PRECEPTOR | sí | bajo |  | evaluation/controller/ExamBoardController:59 |  |
| `/exam-boards/{id}` | GET | ADMINISTRATIVO/DIRECTOR/DOCENTE/PRECEPTOR | sí | bajo |  | evaluation/controller/ExamBoardController:68 |  |
| `/exam-boards/{id}/tribunal` | POST | ADMINISTRATIVO/PRECEPTOR | sí | bajo |  | evaluation/controller/ExamBoardController:75 |  |
| `/exam-boards/{id}/close` | POST | ADMINISTRATIVO/PRECEPTOR | sí | bajo |  | evaluation/controller/ExamBoardController:82 |  |
| `/exam-boards/{id}/registrations` | GET | ADMINISTRATIVO/DIRECTOR/DOCENTE/PRECEPTOR | sí | bajo |  | evaluation/controller/ExamBoardController:89 |  |
| `/exam-boards/{id}/registrations` | POST | ADMINISTRATIVO/PRECEPTOR | no aplica | - |  | evaluation/controller/ExamBoardRegistrationController:24 |  |
| `/exam-board-registrations/{id}/withdraw` | POST | ADMINISTRATIVO/PRECEPTOR | no aplica | - |  | evaluation/controller/ExamBoardRegistrationController:40 |  |
| `/section-enrollments/{id}/grade-items` | POST | DOCENTE | sí | bajo | teaches() en GradeItemService; score/weight sin rango en DTO (A5) | evaluation/controller/GradeItemController:31 |  |
| `/course-section-enrollments/{id}/grade-items` | POST | DOCENTE | sí | bajo | teaches() en GradeItemService; score/weight sin rango en DTO (A5) | evaluation/controller/GradeItemController:39 |  |
| `/section-enrollments/{id}/grade-items` | GET | ADMINISTRATIVO/DIRECTOR/PRECEPTOR | no aplica | - |  | evaluation/controller/GradeItemController:47 |  |
| `/course-section-enrollments/{id}/grade-items` | GET | ADMINISTRATIVO/DIRECTOR/PRECEPTOR | no aplica | - |  | evaluation/controller/GradeItemController:53 |  |
| `/me/exam-boards` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no verificado | ? |  | evaluation/controller/MeExamBoardRegistrationController:48 |  |
| `/me/exam-board-registrations` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no verificado | ? |  | evaluation/controller/MeExamBoardRegistrationController:55 |  |
| `/me/exam-board-registrations` | POST | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no verificado | ? |  | evaluation/controller/MeExamBoardRegistrationController:64 |  |
| `/me/exam-board-registrations/{id}/withdraw` | POST | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no verificado | ? |  | evaluation/controller/MeExamBoardRegistrationController:73 |  |
| `/me/section-evaluation-configs` | GET | DOCENTE | sí | bajo |  | evaluation/controller/MeSectionEvaluationConfigController:53 |  |
| `/me/section-evaluation-configs/{sectionId}` | GET | DOCENTE | sí | bajo |  | evaluation/controller/MeSectionEvaluationConfigController:61 |  |
| `/me/section-evaluation-configs/{sectionId}` | PUT | DOCENTE | sí | bajo |  | evaluation/controller/MeSectionEvaluationConfigController:69 |  |
| `/me/section-evaluation-configs/{sectionId}/submit` | POST | DOCENTE | sí | bajo |  | evaluation/controller/MeSectionEvaluationConfigController:78 |  |
| `/section-evaluation-configs` | GET | ADMINISTRATIVO/DIRECTOR | no aplica | bajo |  | evaluation/controller/SectionEvaluationConfigController:52 |  |
| `/section-evaluation-configs/{sectionId}` | GET | ADMINISTRATIVO/DIRECTOR | no aplica | bajo |  | evaluation/controller/SectionEvaluationConfigController:58 |  |
| `/section-evaluation-configs/{sectionId}/approve` | POST | DIRECTOR | no aplica | bajo |  | evaluation/controller/SectionEvaluationConfigController:64 |  |
| `/section-evaluation-configs/{sectionId}/reject` | POST | DIRECTOR | no aplica | bajo |  | evaluation/controller/SectionEvaluationConfigController:71 |  |
| `/program-sections/{id}/grade-grid` | GET | DOCENTE | sí (matriz+código) | bajo |  | evaluation/controller/TeacherGradeGridController:28 |  |
| `/course-sections/{id}/grade-grid` | GET | DOCENTE | no aplica | - |  | evaluation/controller/TeacherGradeGridController:35 |  |
| `/graduation-requests/{id}/verify-debt` | POST | ADMINISTRATIVO | no aplica | - |  | graduation/controller/GraduationRequestController:49 |  |
| `/graduation-requests/{id}/approve` | POST | DIRECTOR | no aplica | - |  | graduation/controller/GraduationRequestController:55 |  |
| `/graduation-requests/{id}/reject` | POST | ADMINISTRATIVO/DIRECTOR | no aplica | - |  | graduation/controller/GraduationRequestController:61 |  |
| `/program-enrollments/{id}/graduation-requests` | GET | ADMINISTRATIVO/DIRECTOR | no aplica | - |  | graduation/controller/GraduationRequestController:68 |  |
| `/graduation-requests` | GET | ADMINISTRATIVO/DIRECTOR | no aplica | - |  | graduation/controller/GraduationRequestController:75 |  |
| `/graduation-requests/{id}` | GET | ADMINISTRATIVO/DIRECTOR | no aplica | - |  | graduation/controller/GraduationRequestController:81 |  |
| `/me/program-enrollments/{id}/certificates/regular` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí (matriz+código) | bajo |  | graduation/controller/MeCertificateController:32 |  |
| `/me/program-enrollments/{id}/certificates/approved-subjects` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí (matriz+código) | bajo |  | graduation/controller/MeCertificateController:38 |  |
| `/me/program-enrollments/{id}/graduation-request` | POST | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí (matriz+código) | bajo |  | graduation/controller/MeGraduationRequestController:36 |  |
| `/me/program-enrollments/{id}/graduation-request` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí (matriz+código) | bajo |  | graduation/controller/MeGraduationRequestController:44 |  |
| `/auth/refresh` | POST | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no aplica | ver H4-H6,H20 | endpoint público (línea base) | identity/controller/AuthController:109 |  |
| `/auth/logout` | POST | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no aplica | ver H4-H6,H20 | endpoint público (línea base) | identity/controller/AuthController:115 |  |
| `/auth/forgot-password` | POST | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no aplica | ver H4-H6,H20 | endpoint público (línea base) | identity/controller/AuthController:121 |  |
| `/auth/verify-reset-code` | POST | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no aplica | ver H4-H6,H20 | endpoint público (línea base) | identity/controller/AuthController:130 |  |
| `/auth/reset-password` | POST | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no aplica | ver H4-H6,H20 | endpoint público (línea base) | identity/controller/AuthController:139 |  |
| `/auth/register` | POST | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no aplica | ver H4-H6,H20 | endpoint público (línea base) | identity/controller/AuthController:70 |  |
| `/auth/login` | POST | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no aplica | ver H4-H6,H20 | endpoint público (línea base) | identity/controller/AuthController:80 |  |
| `/auth/google` | POST | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no aplica | ver H4-H6,H20 | endpoint público (línea base) | identity/controller/AuthController:90 |  |
| `/auth/google/register` | POST | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no aplica | ver H4-H6,H20 | endpoint público (línea base) | identity/controller/AuthController:99 |  |
| `/institutions` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no aplica | ver H4-H6,H20 | endpoint público (línea base) | identity/controller/InstitutionController:20 |  |
| `/me/sessions` | DELETE | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no verificado | ? |  | identity/controller/PersonController:103 |  |
| `/me/sessions/{id}` | DELETE | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no verificado | ? |  | identity/controller/PersonController:109 |  |
| `/me/notification-preferences` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no verificado | ? |  | identity/controller/PersonController:115 |  |
| `/me/notification-preferences` | PUT | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no verificado | ? |  | identity/controller/PersonController:120 |  |
| `/me/avatar` | POST | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no verificado | ? |  | identity/controller/PersonController:127 |  |
| `/me/avatar` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no verificado | ? |  | identity/controller/PersonController:133 |  |
| `/me` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no verificado | - |  | identity/controller/PersonController:79 |  |
| `/me` | PUT | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no verificado | - |  | identity/controller/PersonController:84 |  |
| `/me/password` | PUT | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no verificado | ? |  | identity/controller/PersonController:89 |  |
| `/me/sessions` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no verificado | ? |  | identity/controller/PersonController:95 |  |
| `/staff/{id}/reactivate` | POST | ADMINISTRATIVO/DIRECTOR | sí | bajo | StaffRoleAssignmentPolicy; ver A8/A9 (cambio de email) | identity/controller/StaffController:106 |  |
| `/staff/{id}/reset-password` | POST | ADMINISTRATIVO/DIRECTOR | sí | bajo | StaffRoleAssignmentPolicy; ver A8/A9 (cambio de email) | identity/controller/StaffController:113 |  |
| `/staff` | POST | ADMINISTRATIVO/DIRECTOR | sí | bajo | StaffRoleAssignmentPolicy; ver A8/A9 (cambio de email) | identity/controller/StaffController:65 |  |
| `/staff/{id}` | PUT | ADMINISTRATIVO/DIRECTOR | sí | bajo | StaffRoleAssignmentPolicy; ver A8/A9 (cambio de email) | identity/controller/StaffController:73 |  |
| `/staff` | GET | ADMINISTRATIVO/DIRECTOR | sí | bajo | StaffRoleAssignmentPolicy; ver A8/A9 (cambio de email) | identity/controller/StaffController:80 |  |
| `/staff/{id}` | GET | ADMINISTRATIVO/DIRECTOR | sí | bajo | StaffRoleAssignmentPolicy; ver A8/A9 (cambio de email) | identity/controller/StaffController:92 |  |
| `/staff/{id}/withdraw` | POST | ADMINISTRATIVO/DIRECTOR | sí | bajo | StaffRoleAssignmentPolicy; ver A8/A9 (cambio de email) | identity/controller/StaffController:99 |  |
| `/students` | GET | ADMINISTRATIVO/DIRECTOR/PRECEPTOR | no aplica | - |  | identity/controller/StudentController:44 |  |
| `/students/{id}` | GET | ADMINISTRATIVO/DIRECTOR/PRECEPTOR | no aplica | - |  | identity/controller/StudentController:54 |  |
| `/students/{id}/withdraw` | POST | ADMINISTRATIVO/DIRECTOR | no aplica | - |  | identity/controller/StudentController:60 |  |
| `/students/{id}/reset-password` | POST | ADMINISTRATIVO/PRECEPTOR | no aplica | - |  | identity/controller/StudentController:67 |  |
| `/verify-email` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no aplica | ver H4-H6,H20 | endpoint público (línea base) | identity/controller/VerifyEmailController:17 |  |
| `/me/notifications` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no verificado | ? |  | notification/controller/MeNotificationController:24 |  |
| `/me/notifications/{id}/read` | POST | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | sí | bajo | A6: 403 vs 404 (enumeración de ids) | notification/controller/MeNotificationController:30 |  |
| `/notification-deliveries/simulated` | GET | ADMINISTRATIVO/DIRECTOR | no aplica | - |  | notification/delivery/controller/SimulatedEmailController:22 |  |
| `/notification-metrics/collection-reminders` | GET | ADMINISTRATIVO/DIRECTOR | no aplica | - |  | notification/reporting/controller/CollectionReminderMetricsController:25 |  |
| `/me/modules` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no aplica | - | solo PLATFORM_ADMIN por SecurityConfig; contenido no leído | platform/controller/ModulesController:21 |  |
| `/public/modules` | GET | ALUMNO/DOCENTE/PRECEPTOR/ADMINISTRATIVO/DIRECTOR | no aplica | ver H4-H6,H20 | endpoint público (línea base) | platform/controller/ModulesController:26 |  |
| `/platform/features/{code}/preview` | GET | (público/ver matriz) | no aplica | - | solo PLATFORM_ADMIN por SecurityConfig; contenido no leído | platform/controller/PlatformFeatureController:33 |  |
| `/platform/features/{code}` | PUT | (público/ver matriz) | no aplica | - | solo PLATFORM_ADMIN por SecurityConfig; contenido no leído | platform/controller/PlatformFeatureController:38 |  |
| `/platform/provisioning/first-director/status` | GET | (público/ver matriz) | no aplica | - | solo PLATFORM_ADMIN por SecurityConfig; contenido no leído | platform/controller/PlatformProvisioningController:30 |  |
| `/platform/provisioning/first-director` | POST | (público/ver matriz) | no aplica | - | solo PLATFORM_ADMIN por SecurityConfig; contenido no leído | platform/controller/PlatformProvisioningController:35 |  |