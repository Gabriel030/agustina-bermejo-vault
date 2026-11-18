---
proyecto: agustina-bermejo-app
tipo: spec de fase
estado: diseñada, no implementada
---

> [!warning] Archivada (7-oct-2026): fase mergeada, es historia; las reglas de negocio viven en el Registro. Vigente: [[Plan de implementación - Base compartida]], [[Registro de decisiones de facturación]]

# Fase 18.3 — Limpieza de paquetes raíz

Parte de [[Plan de implementación - Base compartida]]. Leer también sus "Convenciones
compartidas".

## Depende de

- Nada de esta épica. Conviene hacerla **antes** de la 18.9, para que la línea base de
  ArchUnit sea chica.
- **Queda sin resolver al terminar:** `MeAcademicRecordController` se mueve, pero su lógica
  de negocio (validación de dueño y de archivo dentro del controller) se arregla en la
  Fase 2 de la épica, proceso P4.

## Qué resuelve (funcional)

Nada visible para el usuario. Las rutas HTTP no cambian. Para quien mantiene el sistema:
después de la migración a package-by-feature quedaron clases sueltas en los paquetes de
raíz (`entity/`, `service/`, `dto/`, `controller/`, `repository/`, `util/`, `exception/`).
Algunas no se usan, otras las usa una sola feature y otras son realmente compartidas. Hoy
no se distingue una cosa de la otra.

Criterios de aceptación:

- Dado el árbol de paquetes al terminar, entonces en la raíz de
  `com.red_escuela.backend` solo quedan `BackendApplication`, `config/`, `exception/`
  (solo el handler y `ErrorCodeResponse`), `shared/` y los paquetes de cada feature.
- Dada cualquier ruta HTTP existente, cuando se llama, entonces responde igual que antes.
- Dado el contexto de Spring, cuando arranca, entonces levanta sin errores (los moves no
  rompen el component scan ni las entidades).

## Patrón de diseño usado

No aplica un patrón nombrado. Es aplicar el criterio de package-by-feature que ya está en
`docs/context/backend.md`: lo que usa una feature vive en esa feature, lo compartido de
verdad vive en `shared/`.

## Inventario y destino

Contenido de la raíz en `develop` (`51edd2e`). La columna "Uso" viene de la revisión de
acoplamiento y **hay que reconfirmarla con grep antes de mover cada clase**.

| Clase | Uso | Destino |
|---|---|---|
| `entity/Events`, `entity/StudyProgram`, `entity/StudyProgramCourse` | Sin referencias | Borrar, con migración `DROP TABLE` si las tablas están vacías. Si tienen datos, preguntar antes |
| `dto/DebtSummaryResponse` | Sin referencias | Borrar |
| `exception/AttendanceAlreadyRecordedException` | Hoy la usa `Attendance.record()` (#124) | Mover a `attendance/exception` |
| `repository/der/DDL-v2.png` | Imagen de 450 KB en `src/main/java` | Sacar del código. Si sirve, a `docs/` |
| `entity/StatusType`, `entity/Address`, `entity/YearMonthAttributeConverter` | Varias features | `shared/persistence` o `shared/domain` |
| `service/FileStorageService` | 4 features | `shared/storage` |
| `service/EmailService`, `service/BrevoEmailService` | Cross-feature | `shared/mail` |
| `exception/UnsupportedFileTypeException` | Va con `FileStorageService` | `shared/storage` |
| `service/RecurringFeeWindowService`, `dto/ProductRef` | billing | `billing/` |
| `entity/ExceptionType`, `entity/ReinstatementDecision`, `exception/InvalidProgramEnrollmentApplicationStateException` | enrollment | `enrollment/` |
| `exception/NotOwnEnrollmentException` | billing | `billing/exception` |
| `util/TokenHashUtil`, `dto/LogoutRequest`, `dto/UpdateOwnProfileRequest`, `dto/VerifyResetCode*`, `repository/AddressRepository`, `repository/PersonSpecifications`, `repository/StudentSpecifications`, `exception/PersonNotFoundException`, `exception/UsernameAlreadyExistsException`, `exception/RoleNotAssignableByActorException`, `exception/RoleNotFoundException`, `exception/InstitutionNotFoundException` | identity (verificar `InstitutionNotFound`, puede ser academicstructure) | `identity/` |
| `service/CurrentInstructorService`, `service/TeachingSectionService`, `dto/TeachingSectionResponse`, `controller/MeTeachingSectionController` | academicstructure | `academicstructure/` |
| `controller/MeAcademicRecordController` | Combina attendance, evaluation, enrollment e identity | Nuevo paquete de composición `academicrecord/` (solo controller, sin entidades) |

`Address` lo usa más de una feature pero conceptualmente es de `identity`: decidir en la
implementación entre `identity/entity` (y que las otras features importen de ahí) o
`shared/domain`. Recomendación: `shared/domain`, porque una dirección no tiene identidad
propia fuera de la persona y se comporta como Value Object.

## Migración

Solo si se borran `Events`, `StudyProgram` y `StudyProgramCourse`: un `V{N}__drop_legacy_tables.sql`
con `DROP TABLE` de sus tablas. Antes, verificar que estén vacías en local y preguntarle a
Gabriel por producción.

## Tests

No hacen falta tests nuevos. Toda la suite existente (JUnit + Karate) tiene que quedar en
verde: es la prueba de que los moves no cambiaron comportamiento.

## Verificación

- [ ] `./mvnw -f backend/pom.xml verify` en verde, incluido Karate.
- [ ] `ls backend/src/main/java/com/red_escuela/backend/{entity,service,dto,controller,repository,util}`
      no existe o está vacío.
- [ ] `docs/context/backend.md` actualizado: sacar las menciones a clases "en la raíz" y
      documentar `shared/` y sus subpaquetes.
