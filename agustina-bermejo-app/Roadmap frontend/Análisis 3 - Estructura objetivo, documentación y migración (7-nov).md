---
proyecto: agustina-bermejo-app
tipo: análisis (solo lectura, sin cambios en el repo)
agente: 3 de 3 (estructura objetivo, documentación y migración)
fecha: 2026-11-07
base: origin/develop (git fetch del 7-nov; todo leído con git ls-tree / git show / git grep, sin Maven ni tests)
backlog: "Backlog - Reorganización de carpetas y naming del backend (7-nov)"
---

# Análisis 3 - Estructura objetivo, documentación y migración

Los números salen de `origin/develop`. Al final está la lista de lo que NO verifiqué. Este análisis se hizo sin las notas de los agentes 1 y 2: la parte de anomalías y de vocabulario fino es un relevamiento propio y acotado (attendance, academicrecord/announcement y billing).

## 0. Resumen ejecutivo

- **Recomendación (opción A):** conservar `api`, `events`, `usecase`, `controller`, `repository`, `entity`, `dto`; renombrar `service/` a `specialist/` (los especialistas internos); reservar el sufijo `Service` solo para la implementación de un caso de uso (`XxxService implements XxxUseCase`); todo especialista lleva un sustantivo de rol (`Finder`, `Reader`, `Recorder`...); `Port` queda solo para interfaces invertidas; y agregar `package-info.java` documentado en cada paquete (excepción aprobada) más una regla ArchUnit que fije la convención.
- **Por qué no `Port`/`Adapter` en toda `api`:** el ADR 0002 (D1, aprobada por Gabriel el 30-oct) dice que `api` son especialistas concretos sin interfaz. Un `Port` es una interfaz; llamar `Port` a una clase concreta sería falso y entra en conflicto con la regla R7 ya congelada (una interfaz en `api` debe llamarse `*Port`). El malentendido de Gabriel ("los especialistas se ven dentro de api") se resuelve con documentación + naming de rol, no con otro vocabulario.
- **Costo:** unos 900 archivos movidos (610 main + 289 test dentro de carpetas `service/`), 762 archivos Java con imports a reescribir (de 5.233), unas 77 clases `*Service` que no son casos de uso a renombrar, y ~1.560 líneas de tiendas congeladas de ArchUnit más las líneas base de Modulith a reescribir con el mismo mapeo. Estimado: **unos 22 a 26 paquetes de ≤100k tokens**, de los cuales billing son ~8. Un camino barato (opción C, solo documentación y regla para código nuevo) cuesta 3 paquetes.
- **Riesgo principal:** las tiendas congeladas guardan nombres completos de clase; mover una clase sin reescribir su línea la convierte en "violación nueva" y rompe el CI. Se mitiga reescribiendo las tiendas con el mismo mapeo (script) en el mismo PR, y verificando que el número de líneas no crezca.

## 1. Estado actual relevado (datos)

### 1.1 Tamaño de módulos (archivos Java main / test, tokens aproximados = bytes/3,5)

| Módulo | main | test | tokens main+test aprox. |
|---|---|---|---|
| academicrecord | 34 | 4 | 14k |
| announcement | 96 | 14 | 61k |
| platform | 136 | 14 | 74k |
| attendance | 166 | 26 | 110k |
| graduation | 156 | 20 | 98k |
| evaluation | 165 | 23 | 126k |
| notification | 138 | 49 | 160k |
| identity | 256 | 64 | 166k |
| academicstructure | 334 | 69 | 262k |
| enrollment | 264 | 60 | 274k |
| billing | 2.067 | 618 | 2,47M |
| shared / config / repository | 123 / 28 / 1 | 68 / 29 / 1 | no se tocan (ver 4.5) |

`repository/` en la raíz sigue existiendo pero solo contiene `der/DDL-v2.png` (un PNG, sin clases). Se puede borrar o mover a `docs/`; no es un módulo.

### 1.2 Sufijos en todo el backend (main)

`Service` 381 (304 son implementación de caso de uso dentro de `usecase/`; **77 viven fuera de `usecase/`**: son los "Service que no deberían serlo" de Gabriel), `UseCase` 302, `Policy` 205, `Repository` 113, `Controller` 111, `Event` 105, `Command` 80, `Reader` 63, `Finder` 59, `View` 32, `Resolver` 30, `Port` 22, `Recorder` 20, `Loader` 17, `Lookup` 15, `Guard` 15, `Calculator` 12, `Factory` 11, y una cola de `Validator`, `Builder`, `Gateway`, `Access`, `Writer`, `Adapter`, `Lister`, `Queries`, `Mapper`, `Client`.

Los 77 `*Service` fuera de `usecase/` por paquete: billing/service 11, academicstructure/service 10, billing/invoice/service 9, enrollment/service 7, billing/payment/service 7, billing/collections/service 6, evaluation/service 4, billing/account/service 4, billing/discount/service 3, y 1 a 2 en shared/mail, notification, identity, graduation, attendance (`AttendanceExportService`).

### 1.3 Anomalías de estructura que vi (lista parcial; el inventario completo es del agente 1)

1. `academicrecord/usecase/studentrecord/` (20 archivos): el subpaquete de `usecase` se llama por un concepto que no es el del módulo y el módulo tiene un solo flujo. Es el caso que nombró Gabriel.
2. Subpaquete de `usecase` con el mismo nombre del módulo: `attendance/usecase/attendance/` (70 archivos de 82), `announcement/usecase/announcement/` (25 de 31). Hace que `usecase.attendance` parezca un módulo dentro del módulo.
3. Módulos con subestructura propia distinta: `graduation/certificate/{regular,engine,source,usecase,service,...}` (92 archivos con sus propios `usecase` y `service`), `notification/{delivery,reporting}` (58), `platform/{guard,model,domain,infrastructure}`, y **billing**, que tiene 14 subdominios (`payment` 349 archivos, `discount` 211, `configuration` 188, `collections` 181, `run` 167, `invoice` 137, `note` 109, `pricing` 84, `annualupfront` 79, `planning` 69, `reporting` 60, `account` 52, `authorization` 50, `operation` 43), cada uno con su propio `service/usecase/policy/domain/dto/exception`, más un nivel superior `billing/{usecase,service,dto,controller,...}` heredado (D-173).
4. `attendance.usecase` está anotado `@NamedInterface("api")` (`attendance/usecase/package-info.java`) y `academicstructure.usecase` también. Contradice la prosa del ADR 0002 ("los casos de uso no se exponen"); hoy es lo que permite ciertas llamadas heredadas y está sostenido por la línea base. Es una pieza que cualquier reorganización tiene que decidir (ver pregunta Q7).
5. Entidades "model" expuestas siguen en `entity/` y se marcan con `@NamedInterface("model")` a nivel de tipo. Salvo `platform/model` (4 archivos), no hay un paquete físico `model`. El ADR habla de "paquete model", lo cual desorienta.
6. Identificadores en castellano en DTOs nuevos de attendance (`CargarAsistenciaRequest`, `JustificarAsistenciaRequest`): lo señalo, es tema del agente 1.
7. Clases sin rol claro en `service/`: `AttendanceChangeRequestSubmission`, `AttendanceSectionAccess`, `AttendanceSameDayCorrectionPolicy` (una policy dentro de `service/`, cuando existe `policy/`).

### 1.4 Spring Modulith hoy (verificado en los `package-info.java`)

- Módulo: `@ApplicationModule(displayName = "...", allowedDependencies = {...})` en `<modulo>/package-info.java` (por ejemplo attendance permite `shared`, `identity :: *`, `academicstructure :: *`, `enrollment :: *`). `shared` es `Type.OPEN`.
- Interfaces con nombre: `@NamedInterface("api")` en `<modulo>/api/package-info.java` y, además, en `usecase` de academicstructure/attendance/announcement/enrollment/evaluation/graduation/identity; `@NamedInterface("events")` en `events/`; `model` a nivel de tipo.
- Hay 37 `package-info.java` en main hoy (ninguno con javadoc: son 3 líneas de anotación + import).
- **Compatibilidad:** el javadoc de un `package-info.java` va ANTES de la anotación del paquete; Spring Modulith lo ignora (solo lee la anotación). Mover `service/` a `specialist/` no toca Modulith porque ninguno de los dos es una interfaz con nombre; lo que sí cambia son los textos de la línea base (`backend/src/test/resources/modulith-baseline/*.txt`), que contienen nombres completos de clase.

### 1.5 Reglas ArchUnit y tiendas congeladas (verificado)

- Tienda: `backend/src/test/resources/archunit-frozen/` con 38 archivos de violaciones + `stored.rules` (39 líneas, mapea la **descripción de la regla** a un UUID). `archunit.properties`: `allowStoreCreation=true`, `allowStoreUpdates=false`, `refreeze=false`: una violación que no está escrita se vuelve fallo; una escrita que desaparece no falla.
- Total: **1.562 líneas congeladas**. Las más grandes: use case depende solo de su subdominio en billing (281), controllers (265), ídem en identity (178), ciclos de billing (147), ídem en enrollment/announcement/academicstructure (131/118/107), `@Transactional` fuera de service/operation/repository/api (55).
- Cada línea es del estilo `com.red_escuela.backend.academicstructure.usecase.cycle.ApproveCycleService.approve(java.lang.Long) declares @Transactional`: guarda el **nombre completo de la clase**. Mover o renombrar la clase cambia el texto.
- Las descripciones (clave de `stored.rules`) incluyen patrones de paquete (`..service..`, `..usecase..`, `com.red_escuela.backend.identity.usecase..`). Si se cambia un patrón, cambia la descripción y ArchUnit crea una tienda nueva vacía; ya pasó con D4 (ADR 0002, nota de implementación).
- Reglas con paquete "service" escrito a mano: R3 (`ModulePatternRules.specialistsDoNotDependOnUseCases`), la lista blanca de R1 (`ArchitectureRules` ~línea 230-242, con `…service..`, `…policy..`, etc. para cada módulo), `@Transactional` (`TRANSACTION_BOUNDARY_PACKAGES`: `..service..`, `..operation..`, `..repository..`, `..api..`), y la de controllers (lista de colaboradores compartidos `identity.service.CurrentPersonService`, `identity.service.CurrentStudentService`, `academicstructure.service.CurrentInstructorService`). Unas 15 cadenas con `"..service.."` / `"..usecase.."` / `"..api.."` en los tests de `architecture/` (contadas por grep).
- Hay un test que lee fuentes: `SourceFileNameMatchesTypeTest` (el nombre del archivo debe igualar el tipo): rename de clase = rename de archivo, es compatible.
- `ModularityTest` + `modulith-baseline/` (líneas base por módulo, 1.151 violaciones declaradas en el ADR): mensajes con nombres completos.
- Otros consumidores de nombres completos fuera de Java (grep de `com.red_escuela.backend` fuera de `src/main/java`/`src/test/java`/`.md`): `backend/pom.xml`, `logback-spring.xml`, `META-INF/spring.factories`, `META-INF/services/...LauncherSessionListener`, `backend/dev-test`, `.github/scripts/coverage-usecase-summary.py` (+ su test), `OpenApiConfig`/`OpenApiSecurityConfig`, `karate-config.js`. Hay que revisarlos uno por uno en cada PR (ver 3.5).

## 2. Estructura objetivo

### 2.1 Opción RECOMENDADA (A): "service pasa a specialist; api se queda; roles en el nombre"

Principio: **la carpeta dice la figura de la cadena** (ADR 0002: coordinador, caso de uso, especialista, herramienta) y **el sufijo dice el rol exacto**.

| Carpeta | Figura | Contenido | Se puede ver desde otro módulo |
|---|---|---|---|
| `controller/` | coordinador | `XxxController` | no |
| `usecase/<flujo>/` | caso de uso | `XxxUseCase`, `XxxService` (impl), `XxxCommand` | no |
| `specialist/` | especialista interno (antes `service/`) | `Finder`, `Reader`, `Recorder`, `Resolver`, `Calculator`, `Loader`, `Builder`, `Validator`, `Guard`, `Factory` | no |
| `api/` | especialista expuesto + records de lectura + `*Port` invertidos | `Finder`/`Reader`/`Submitter` concretos, `XxxView`, `XxxPort` | sí (`@NamedInterface("api")`) |
| `events/` | contrato asíncrono | `XxxEvent` | sí (`@NamedInterface("events")`) |
| `entity/` | herramienta (modelo persistente) | entidades; las referenciadas por otro módulo llevan `@NamedInterface("model")` | solo las marcadas |
| `repository/` | herramienta | `XxxRepository` y proyecciones | no |
| `policy/` | regla pura | `XxxPolicy` sin Spring | no |
| `domain/` | valores y enums de dominio | VOs, enums, máquinas de estado | no |
| `dto/` | contrato HTTP | `XxxRequest`/`XxxResponse` records | no |
| `exception/` | errores | `XxxException` | no |
| `infrastructure/` | clientes y adaptadores de lo externo | `XxxClient`, `XxxGateway`, `XxxAdapter` | no |

Cambios respecto de hoy: (1) `service` -> `specialist`; (2) subpaquetes de `usecase` por flujo/agregado y **nunca con el nombre del módulo ni de un concepto que no es un flujo**; si el módulo tiene un único flujo, `usecase/` va plano (caso `academicrecord`); (3) toda `Policy` en `policy/` (no en `specialist/`); (4) `util/` y similares prohibidos; (5) no se crea `port/` ni `adapter/` como carpeta: `Port` es un sufijo de interfaz invertida dentro de `api`, y su implementación (en el módulo superior) se llama `<Nombre>PortAdapter` y vive en `specialist/` de ese módulo.

Qué responde a cada reclamo de Gabriel:
- "Los especialistas se ven dentro de api": `specialist/` contiene los internos, `api/` los expuestos, y el `package-info` de ambos dice la diferencia en una frase ("el mismo rol, distinta visibilidad").
- "¿`service` podría ser `specialist`?": sí, es esta opción.
- "`api` podría quedar, pero con `Port`/`Adapter`": `api` queda; `Port` solo para interfaz invertida (hoy son 22 clases con sufijo `Port` y 15 `Lookup`, más `Queries`, que R7 ya obliga a ser `*Port` si son interfaz). Un `Adapter` es la implementación de un `Port` o un cliente de lo externo.
- Ambigüedad de `Service`: pasa a significar una sola cosa (implementación de un caso de uso).
- "`usecase/studentrecord`": regla 2 de arriba; `academicrecord` queda con `usecase/` plano.

### 2.2 Opción ALTERNATIVA (B): "todos los especialistas bajo specialist/, con `specialist/api` publicado"

```
<modulo>/
  specialist/            internos
  specialist/exposed/    antes api  (@NamedInterface("api") aquí)
  usecase/ controller/ events/ entity/ repository/ policy/ domain/ dto/ exception/ infrastructure/
```

Ventaja: lo que Gabriel pidió textualmente ("una carpeta `specialist` con adentro todas las clases que son especialistas") se cumple al pie de la letra; un solo lugar. Costos: mueve también las `api` (en todo el repo hay ~190 archivos `api`: identity 35, enrollment 31, academicstructure 29, billing 27, attendance 12, evaluation 10, platform 5) y todo import cruzado entre módulos (la porción más grande de la línea base de Modulith) cambia; la regla R7 y la de `@Transactional` hay que reescribirlas (`..api..` pasa a `..specialist.exposed..`); y deja de ser obvio que `exposed` es la superficie pública de un módulo, que es el valor del paquete `api` en Modulith (`@NamedInterface("api")`). Mi lectura: se gana poca claridad por mucho costo. Si Gabriel quiere esto, conviene hacerlo en un segundo paso, después de A.

### 2.3 Opción C (barata): "solo documentación y regla para código nuevo"

No se mueve nada. Se agregan los `package-info.java` documentados, el glosario en `docs/context/modules.md` y las reglas de nombres para código nuevo (congeladas con su cuenta actual). `service/` queda con ese nombre pero documentado como "especialistas internos". Costo ~3 paquetes. Resuelve la falta de documentación, no la confusión de nombres.

### 2.4 Árbol de `attendance`: antes y después (opción A)

Antes (166 archivos main; 26 test; verificado en `origin/develop`):

```
attendance/
  package-info.java            @ApplicationModule
  api/                         12  AttendanceProofSubmitter, AttendanceRiskReader, AttendanceRiskView,
                                   AttendanceStandingFinder, AttendanceStandingView, EnrollmentAbsenceCounts,
                                   JustificationDeadlinePolicy, SectionAbsenceCountsReader,
                                   SectionFreeByAbsencesFinder, StudentAttendanceReader, StudentAttendanceView,
                                   package-info
  controller/                  3   AttendanceChangeRequestController, AttendanceController, AttendanceJustificationController
  domain/                      1   AttendanceJustificationStatus
  dto/                         15  ... CargarAsistenciaRequest, JustificarAsistenciaRequest ...
  entity/                      7   Attendance, AttendanceChangeRequest, AttendanceChangeRequestStatus, AttendanceCorrection,
                                   AttendanceStatus, ClassSession, ClassSessionStatus
  events/                      8   7 eventos + package-info
  exception/                   11
  repository/                  5   4 repositories + EnrollmentAttendanceCounts
  service/                     21  AttendanceActorResolver, AttendanceChangeRequestDecisionRecorder, ...Drafter, ...Finder,
                                   ...Submission, AttendanceExportService, AttendanceFinder, AttendanceHistoryBuilder,
                                   AttendanceJustificationLister, ...Recorder, ...Rejector, AttendanceProofRecorder,
                                   AttendanceRiskCalculator, AttendanceSameDayCorrectionPolicy, AttendanceSectionAccess,
                                   ClassSessionCanceller, ClassSessionUpserter, SectionAttendanceLoader,
                                   SectionAttendanceRecorder, SectionRosterBuilder, TeacherAttendanceProofRecorder
  usecase/                     82+package-info (@NamedInterface("api"))
    attendance/                70  (23 casos de uso x UseCase+Service, más 12 Command)
    attendancechangerequest/   11
```

Después (opción A; cantidades iguales salvo lo marcado):

```
attendance/
  package-info.java            módulo (documentado, ver 3.3)
  api/                         igual; EnrollmentAbsenceCounts -> EnrollmentAbsenceCountsView (record de lectura = *View);
                               JustificationDeadlinePolicy se queda (es un especialista que expone la regla)
  controller/                  igual
  domain/                      igual
  dto/                         igual (castellano -> inglés es tema del agente 1)
  entity/                      igual
  events/                      igual
  exception/                   igual
  policy/                      AttendanceSameDayCorrectionPolicy (sale de service/)
  repository/                  igual
  specialist/                  20 (antes service/): AttendanceExportService -> AttendanceExporter,
                               AttendanceChangeRequestSubmission -> AttendanceChangeRequestSubmitter,
                               AttendanceSectionAccess -> AttendanceSectionAccessChecker (nombre a confirmar con el agente 2)
  usecase/                     82+package-info
    classsession/              CancelCourse/ProgramSectionClassSession, GetCourse/ProgramSectionClassSession, GetCourse/ProgramSectionRoster
    record/                    LoadCourse/ProgramSectionAttendance, GetAttendance, ListCourse/ProgramEnrollmentAttendance,
                               GetCourse/ProgramSectionAttendanceHistory, GetCourse/ProgramSectionAbsenceReport,
                               ExportCourse/ProgramSectionAttendance, CalculateCourse/ProgramEnrollmentAttendanceRisk
    justification/             Justify, Approve/Reject/List AttendanceJustification(s), GetAttendanceJustificationAttachment,
                               SubmitAttendanceProof, SubmitTeacherAttendanceProof
    changerequest/             igual a usecase/attendancechangerequest (renombrado)
```

El reparto de `usecase/attendance` en `classsession`, `record` y `justification` es una propuesta mía (agrupé por los nombres de clase, sin leer los cuerpos) y es opcional: la regla "no se llama como el módulo" se cumple igual con un único renombre (`usecase/attendance` -> `usecase/record`). Para minimizar movimientos, recomiendo el renombre único en la primera pasada y el reparto solo si Gabriel lo pide.

### 2.5 Regla de nombres por rol

| Rol | Dónde | Regla del nombre | Ejemplo real hoy | Prohibido |
|---|---|---|---|---|
| Coordinador HTTP | `controller/` | `<Recurso>Controller` | `AttendanceController` | cualquier otro sufijo |
| Interfaz de caso de uso | `usecase/<flujo>/` | `<Verbo><Sustantivo>UseCase`, un único método con el mismo nombre en minúscula | `JustifyAttendanceUseCase.justifyAttendance(...)` | `execute()` |
| Implementación de caso de uso | `usecase/<flujo>/` | `<MismoNombre>Service`, `@UseCase` | `JustifyAttendanceService` | `Impl`; `Service` fuera de `usecase/` |
| Input de caso de uso | `usecase/<flujo>/` | `<MismoNombre>Command` (2+ parámetros) | `JustifyAttendanceCommand` | |
| Especialista que lee y devuelve entidad/objeto de dominio | `specialist/` o `api/` | `<Objeto>Finder` | `AttendanceFinder` | `Service`, `Manager`, `Helper` |
| Especialista que devuelve vistas/conteos | `specialist/` o `api/` | `<Objeto>Reader` -> records `*View` | `StudentAttendanceReader` -> `StudentAttendanceView` | |
| Especialista que escribe | `specialist/` o `api/` | `<Objeto>Recorder`/`Submitter`/`Canceller`/`Upserter` (verbo en agente) | `SectionAttendanceRecorder` | `Process*`, `Handle*`, `Apply*`, `Issue*` sueltos (memoria "naming descriptivo") |
| Cálculo | `specialist/` | `<Objeto>Calculator` | `AttendanceRiskCalculator` | |
| Resolución de contexto | `specialist/` | `<Objeto>Resolver` | `AttendanceActorResolver` | |
| Regla pura | `policy/` | `<Objeto>Policy`, sin Spring ni repositorio | `JustificationDeadlinePolicy` | `Policy` dentro de `specialist/` |
| Puerto invertido | `api/` | `<Capacidad>Port` (interfaz) | `WithdrawalCorrectsLateFeesPort` | interfaz en `api` con otro sufijo (R7) |
| Implementación de puerto | `specialist/` del módulo superior | `<Capacidad>PortAdapter` | (a definir; hoy no hay convención) | |
| Cliente de lo externo | `infrastructure/` | `<Sistema>Client` / `Gateway` / `Adapter` | `MercadoPago...` | usar HTTP/SDK fuera de `infrastructure` (regla existente) |
| Vista de lectura | `api/` | `<Objeto>View` (record) | `AttendanceRiskView` | exponer entidad |
| Evento | `events/` | `<HechoEnPasado>Event` | `AttendanceStatusChangedEvent` | llevar entidades |

El detalle del vocabulario (si `Reader`/`Finder`/`Lookup`/`Queries` se unifican) es del agente 2; esta tabla usa lo que ya es mayoritario en el código (Finder 59, Reader 63).

## 3. Documentación

### 3.1 Excepción a "cero comentarios/javadoc"

Gabriel aprobó el 7-nov la excepción **solo para `package-info.java`**. Hay que dejarla escrita en tres lugares para que el próximo agente no la "limpie": el `CLAUDE.md` del repo (regla 2: "excepto `package-info.java`"), `docs/context/backend.md` y una regla ArchUnit/test (ver 5, regla N6) que falle si aparece javadoc en una clase y no en `package-info`. No encontré hoy ninguna regla automática contra comentarios (grep de "javadoc|comment" en los tests de arquitectura sin resultados útiles), de modo que la regla actual se cumple por convención y hay que decidir si se automatiza (pregunta Q5).

### 3.2 Plantilla de `package-info.java` por tipo de paquete

Formato fijo, en castellano (pedido puntual del usuario), máximo ~15 líneas, cuatro rótulos: **Qué es**, **Expone**, **No hacer**, **Ejemplo**. El javadoc va antes de la anotación; las anotaciones de Modulith no se tocan.

| Paquete | Qué es | Expone | No hacer | Clase típica |
|---|---|---|---|---|
| módulo (`<modulo>`) | Para qué existe el módulo, su capa y a quién puede depender | `api`, `events` y las entidades `model` listadas | No importar `usecase`, `specialist`, `repository` ni `entity` de otro módulo; no depender hacia arriba | `AttendanceController` |
| `api` | Especialistas concretos que otros módulos pueden llamar, y los records que devuelven | todo el paquete | No poner casos de uso; no devolver entidades fuera de `model`; interfaces solo si son `*Port` implementados por otro módulo | `StudentAttendanceReader` |
| `events` | Hechos que el módulo publica | todo el paquete | No llevar entidades JPA, solo ids y valores planos | `AttendanceStatusChangedEvent` |
| `usecase` | El guion de cada flujo que pide un actor | nada (interno) | No llamar a otro caso de uso; no abrir `@Transactional` (vive en el especialista); no tocar repositorios | `JustifyAttendanceService` |
| `specialist` | Colaboradores internos que ejecutan una parte concreta de un flujo | nada | No llamar a `usecase`; no exponer a otros módulos (si otro módulo lo necesita va a `api`); sufijo `Service` prohibido | `AttendanceRiskCalculator` |
| `controller` | Coordinación HTTP | endpoints | Solo casos de uso del propio módulo; nada de lógica; nada de repositorios | `AttendanceController` |
| `repository` | Acceso a datos (herramienta) | nada | Que lo use otro módulo; consultas nativas a tablas de otro módulo | `AttendanceRepository` |
| `entity` | Modelo persistente | solo las marcadas `@NamedInterface("model")` | Exponer en un DTO o evento; setters que rompan invariantes | `ClassSession` |
| `dto` | Contrato HTTP | nada | Entidades; montos como `BigDecimal` sueltos (usar `Money`/`Percentage`) | `AttendanceResponse` |
| `policy` | Reglas puras sin Spring | nada | Inyectar repositorios o `Clock`; lanzar excepciones de negocio con efectos | `JustificationDeadlinePolicy` |
| `domain` | Valores, enums y máquinas de estado | nada | Dependencias de Spring/JPA | `AttendanceJustificationStatus` |
| `exception` | Errores de negocio del módulo | nada | Capturarlos para ocultar un error | `AttendanceNotFoundException` |
| `infrastructure` | Clientes de lo externo | nada | Reglas de negocio | `...Client` |

Para billing, cada subdominio (`payment`, `invoice`, ...) lleva su propio `package-info.java` de subdominio ("Qué es / Qué lo usa / No hacer"), porque es el nivel que Gabriel hoy no entiende en el módulo grande.

### 3.3 Borradores completos

**`attendance/package-info.java`** (módulo; la anotación y los permisos no cambian):

```java
/**
 * Módulo de asistencia: registra la asistencia por clase, sus justificaciones y
 * los pedidos de cambio, y calcula el riesgo de libre por inasistencias.
 *
 * <p><b>Capa</b>: sobre {@code identity}, {@code academicstructure} y {@code enrollment};
 * por debajo de {@code evaluation} y {@code billing}. Depende de ellos solo a través de su
 * {@code api}, sus {@code events} y sus entidades {@code model}.
 *
 * <p><b>Cadena de llamadas</b>: controller -> caso de uso -> especialista -> repositorio.
 * Nunca al revés ni saltando un escalón.
 *
 * <p><b>Qué expone</b>
 * <ul>
 *   <li>{@code attendance.api}: especialistas de lectura y de entrega de comprobantes
 *       ({@code StudentAttendanceReader}, {@code AttendanceStandingFinder}, ...).
 *   <li>{@code attendance.events}: hechos de asistencia (cambio de estado, justificación
 *       aprobada o rechazada, pedido de cambio aprobado o rechazado).
 * </ul>
 *
 * <p><b>Qué NO hacer</b>
 * <ul>
 *   <li>No usar desde otro módulo {@code attendance.usecase}, {@code attendance.specialist},
 *       {@code attendance.repository} ni {@code attendance.entity}; si otro módulo necesita algo,
 *       se agrega un especialista a {@code api}.
 *   <li>No consultar desde acá tablas de otro módulo con SQL; se pide a su {@code api}.
 *   <li>No depender de {@code evaluation}, {@code billing} ni de ningún módulo superior: se
 *       publica un evento o se declara un {@code *Port} en {@code api}.
 * </ul>
 *
 * <p><b>Ejemplo de flujo</b>: {@code AttendanceController} llama a
 * {@code LoadCourseSectionAttendanceUseCase}, que llama a {@code AttendanceSectionAccessChecker}
 * (especialista propio), que llama a {@code SectionTeachingFinder} ({@code academicstructure.api}).
 *
 * <p>Decisión de fondo: ADR 0002. Guía: {@code docs/context/modules.md}.
 */
@ApplicationModule(displayName = "Attendance", allowedDependencies = {"shared", "identity :: *", "academicstructure :: *", "enrollment :: *"})
package com.red_escuela.backend.attendance;

import org.springframework.modulith.ApplicationModule;
```

**`attendance/api/package-info.java`**:

```java
/**
 * Superficie pública de asistencia: especialistas concretos (sin interfaz) y los records
 * de lectura que devuelven. Es lo único de este módulo que otro módulo puede llamar.
 *
 * <p><b>Qué hay acá</b>: lectores ({@code StudentAttendanceReader}, {@code AttendanceRiskReader},
 * {@code SectionAbsenceCountsReader}), buscadores ({@code AttendanceStandingFinder},
 * {@code SectionFreeByAbsencesFinder}), un escritor ({@code AttendanceProofSubmitter}) y la regla
 * pública de plazo ({@code JustificationDeadlinePolicy}). Los records devueltos terminan en
 * {@code View}.
 *
 * <p><b>Diferencia con {@code specialist}</b>: es el mismo rol (hacer una parte concreta del trabajo),
 * con distinta visibilidad. Si solo lo usa el propio módulo va en {@code specialist}; si lo
 * necesita otro módulo de capa superior, va acá.
 *
 * <p><b>Qué NO hacer</b>
 * <ul>
 *   <li>No depender de {@code usecase} ni de {@code controller} de este módulo.
 *   <li>No recibir ni devolver entidades que no estén marcadas {@code @NamedInterface("model")};
 *       usar records {@code *View}.
 *   <li>No declarar interfaces salvo un puerto invertido: se llama {@code *Port} y lo implementa
 *       una clase de un módulo superior.
 *   <li>No llamar hacia arriba (evaluation, billing, notification): se usa un evento.
 * </ul>
 *
 * <p>Clase típica: {@code StudentAttendanceReader.readStudentAttendance(studentId, termId)}
 * devuelve un {@code StudentAttendanceView}. {@code @Transactional} se admite acá.
 */
@NamedInterface("api")
package com.red_escuela.backend.attendance.api;

import org.springframework.modulith.NamedInterface;
```

(El nombre del método `readStudentAttendance` del ejemplo es ilustrativo: no verifiqué la firma real; la versión final tiene que copiar la firma del código al momento de migrar.)

**`attendance/specialist/package-info.java`** (paquete nuevo, sin anotación de Modulith):

```java
/**
 * Especialistas internos de asistencia: cada uno hace una parte concreta de un flujo
 * (armar un padrón, calcular el riesgo, registrar una justificación). Antes se llamaba
 * {@code service}.
 *
 * <p><b>Quién los usa</b>: los casos de uso de {@code attendance.usecase}. Nadie fuera
 * del módulo. Pueden usar repositorios, políticas de {@code attendance.policy} y la
 * {@code api} de módulos inferiores.
 *
 * <p><b>Cómo se nombran</b>: sustantivo de rol, nunca {@code Service}: {@code Finder}
 * (devuelve entidades), {@code Reader} (devuelve vistas), {@code Recorder} (escribe),
 * {@code Calculator}, {@code Resolver}, {@code Loader}, {@code Builder}.
 * El sufijo {@code Service} está reservado a la implementación de un caso de uso.
 *
 * <p><b>Transacciones</b>: {@code @Transactional} vive acá, en el especialista que compone
 * las escrituras (no en el caso de uso). Un caso de uso que escribe en varios lugares
 * necesita un especialista compositor que abra la transacción.
 *
 * <p><b>Qué NO hacer</b>
 * <ul>
 *   <li>No depender de {@code usecase} ni de {@code controller}.
 *   <li>No llamar a otro módulo que no sea a través de su {@code api}.
 *   <li>No poner reglas puras acá: van en {@code policy}.
 *   <li>No exponerlos: si otro módulo los necesita, se mueven a {@code api}.
 * </ul>
 *
 * <p>Clase típica: {@code AttendanceRiskCalculator}.
 */
package com.red_escuela.backend.attendance.specialist;
```

### 3.4 Qué más va en `docs/context/modules.md` (y en el ADR)

1. **ADR 0003** (nuevo, corto): "Estructura de carpetas y naming de roles"; enmienda al 0002 en lo que toca a `service` -> `specialist` y a la excepción de `package-info`. No se reescribe el 0002.
2. **Glosario de roles** (tabla de 2.5 + figuras): qué es coordinador, caso de uso, especialista (interno o expuesto), herramienta, puerto, adaptador, vista, comando; con un ejemplo de clase real de cada uno.
3. **Diagrama por módulo**: un diagrama de cadena de llamadas (mermaid o PlantUML; ya se versiona `docs/architecture/module-*.puml` generado por `ModuleDocumentationTest`). Propongo un bloque por módulo con cuatro cajas (controller -> usecase -> specialist/api -> repository) y las flechas hacia otros módulos tomadas de `docs/architecture/module-<x>.puml`, para no inventarlas. Para billing, un diagrama de subdominios.
4. **Árbol anotado de un módulo tipo** (el de 2.4).
5. **Regla de dónde va cada clase nueva** (árbol de decisión de 6 preguntas: ¿lo pide un actor? -> usecase; ¿lo usa otro módulo? -> api; ¿es pura? -> policy; ...).
6. **Excepción de `package-info`** y la plantilla de 3.2, para que el siguiente agente no invente otro formato.
7. Actualizar `docs/context/backend.md` (hoy describe `service/` como "colaboradores compartidos", y la raíz del paquete) y la fila de `CLAUDE.md`.
8. El test `DocsIndexTest` ya existe: hay que respetar el índice de docs que valida (no verifiqué qué exige).

## 4. Migración incremental

### 4.1 Principios

1. **Mover sin cambiar lógica.** Un PR de migración contiene solo renombres de paquete/clase y reescritura de imports, tiendas congeladas y líneas base. Nada de refactor ni de arreglos de naming de métodos en el mismo PR (así el diff se revisa con `git diff -M --stat` y la prueba es "compila y los tests pasan igual").
2. **Un PR por módulo** (billing por subdominio), de menor a mayor riesgo, con el piloto en un módulo mediano.
3. **Ventana sin PRs abiertos al módulo.** Hoy hay 7 PRs abiertos contra `develop` (#681, #679 `at-4c-attendance-deadline-fields`, #678, #677 `v2-08c-pago-2`, #625, #615, #117). #679 toca asistencia y #677 toca billing: hay que esperar que mergeen o abrir la migración de ese módulo cuando no tengan cambios pendientes. Git sigue renames con `-M`, así que muchos conflictos se resuelven solos, pero los archivos de `archunit-frozen/` y `modulith-baseline/` (texto) conflictúan siempre.
4. Cadencia de releases (CLAUDE.md): la migración no debe quedar entre un `release/*` y las migraciones Flyway: no toca BD, así que es compatible; conviene cortar `release/*` antes de empezar billing.

### 4.2 Orden y costo (tokens por paquete, archivos, esfuerzo)

Archivos "tocados" = los que se mueven más los que cambian solo imports. Tokens estimados = lo que un agente tendría que leer y escribir si hace la tarea con scripts (leer script, correr, corregir errores de compilación, revisar diff), NO el tamaño del módulo; el piso es 40k y el techo 100k. Estimación mía; no medida.

| # | Paquete (PR) | Qué incluye | Archivos movidos (main+test) | Archivos con imports a tocar | Tokens est. |
|---|---|---|---|---|---|
| 0 | Documentación base | ADR 0003, `modules.md`, `backend.md`, `CLAUDE.md` (excepción), ~60 `package-info.java` nuevos/actualizados, sin mover nada | 0 | 0 | 60-90k |
| 1 | Herramienta de migración | Script `scripts/migrate-package.sh` (mapa `viejo->nuevo` FQN, `git mv`, `sed` en `src/**`, `archunit-frozen/*`, `stored.rules`, `modulith-baseline/*`, `docs/architecture`), modo `--dry-run`, verificación; pilotado sobre `academicrecord` (5 + 0 archivos) | 5 | 13 | 60-80k |
| 2 | Reglas ArchUnit nuevas en modo detección | N1-N6 de la sección 5, congeladas con la cuenta actual | 0 | 0 | 50-70k |
| 3 | `academicrecord` + `announcement` | `service`->`specialist`, aplanar `usecase/studentrecord`, `usecase/announcement` | 23 + 24 | 13 + 24 | 50-70k |
| 4 | `attendance` (piloto mediano) | 21 + 10 test, renombres `AttendanceExportService` etc., `usecase/attendance` -> `record` | 31 | 30 | 60-80k |
| 5 | `platform` + `notification` | 20 + 13 | 24 + 18 | 16 + 19 | 50-70k |
| 6 | `evaluation` + `graduation` | 22 + 35 (graduation incluye `certificate/service`) | 35 + 45 | 21 + 27 | 70-90k |
| 7 | `identity` | 29 + 9 test; es el más importado (100 archivos con imports a `identity.service`) | 38 | 100 | 60-80k |
| 8 | `academicstructure` | 44 + 23 test | 67 | 50 | 70-90k |
| 9 | `enrollment` | 40 + 29 test | 69 | 62 | 70-90k |
| 10-17 | `billing`, 8 paquetes por subdominios: (a) `service` raíz + `usecase` raíz y `api`; (b) `payment`; (c) `discount`; (d) `configuration`; (e) `collections` + `note`; (f) `run` + `pricing` + `planning`; (g) `invoice` + `annualupfront`; (h) `account`, `reporting`, `authorization`, `operation` | 363 + 180 test en carpetas `service` | ~543 | 443 | 8 x 60-90k |
| 18 | Renombres de clases `*Service` no caso de uso y roles sin rol (77 + ~20), agrupados por módulo dentro de los PRs 3-17 (no un PR aparte) | ~100 clases | ya contadas | ya contadas | incluidos |
| 19 | Regla ArchUnit definitiva (N1-N5 con cuenta 0 donde se pueda) y limpieza de tiendas | 0 | 0 | 0 | 50-70k |

Total estimado: **22 a 26 paquetes** (0 + 1 + 2 + 7 módulos no billing + 8 de billing + cierre), entre ~1,3M y ~1,9M tokens. Opción B suma ~6 paquetes más (mover `api` entre módulos). Opción C: paquetes 0, 2 y un PR chico de glosario = 3.

El orden respeta: primero lo reversible y chico (docs, herramienta, piloto en módulo de 5 archivos), después módulos medianos, billing al final y por subdominio, porque el motor de facturación está pausado/en curso (memoria "reparto de capacidad": mín. 60% a gestión, resto al motor) y sus PRs (#677 es un v2-08c) chocan.

Cantidades globales (verificadas): carpetas `service/` = 610 archivos main + 289 test; 762 archivos con imports a `…service.…` de 5.233 archivos Java. Los renames de clase cuentan aparte (~100).

### 4.3 Herramientas de rename

| Herramienta | Uso | Ventaja | Límite |
|---|---|---|---|
| `git mv` + `sed -i` sobre `package`/`import`/FQN con mapa explícito | Recomendada para el movimiento de paquete (`..service` -> `..specialist`, no cambia nombres de clase) | Determinista, reproducible, se aplica igual a `.java`, `archunit-frozen`, `modulith-baseline`, `stored.rules`, `docs/architecture/*.puml`, `backend/dev-test`, `coverage-usecase-summary.py` | Hay que anclar el patrón al paquete real (`com.red_escuela.backend.<modulo>.service`) y no tocar `org.springframework.stereotype.Service` ni variables llamadas `service` |
| IntelliJ "Rename"/"Move package" (refactor semántico) | Para los renames de clase (~100) con referencias en tests | Actualiza referencias, nombres de test por sugerencia | Manual, no se puede correr sin IDE y no es reproducible en CI; no toca los textos de tiendas |
| OpenRewrite (`ChangePackage`, `ChangeType`) | Alternativa para ambos | Semántico y reproducible; receta YAML versionable | Hay que agregar el plugin Maven; no toca tiendas de texto ni `.puml`; costo de puesta a punto (~1 paquete) |

Recomendación: `git mv` + `sed` para paquetes (con verificación), IntelliJ u OpenRewrite `ChangeType` para renombres de clase. Siempre cerrar con `./mvnw -f backend/pom.xml test-compile` y la suite completa de arquitectura.

### 4.4 Checklist de cada PR de migración

1. `git fetch`; confirmar que ningún PR abierto toca los archivos del módulo (`gh pr list` + `gh pr diff --name-only`).
2. Correr el script en `--dry-run`; revisar cuántos archivos mueve vs. lo esperado.
3. Aplicarlo (mismo mapa a `src/main`, `src/test`, `archunit-frozen`, `stored.rules` si cambió una descripción, `modulith-baseline`, `docs/architecture`).
4. Compilar y correr: `ModularityTest`, `ArchitectureTest`, `QualityRulesTest`, `ModulePatternRulesTest`, `OpenApiSnapshotTest`, el Karate del módulo y la suite del módulo.
5. **Verificar que el número de líneas congeladas total no aumente** (`wc -l` antes y después; es el criterio de aceptación: "las tiendas solo pueden achicarse", salvo la excepción explícita del paso 0 si se cambian descripciones de reglas).
6. `git diff -M --stat` debe mostrar >95% de renombres.
7. CI local completo (regla del repo) antes de abrir el PR; PR a `develop`, mergea Gabriel.

### 4.5 Qué no se toca

`shared/`, `config/`, la raíz `repository/` (se borra el PNG en el paso 0 si Gabriel quiere), `BackendApplication`, `db/migration`, rutas HTTP y contratos. `shared` tiene `exception`, `domain`, etc., que no son parte de la cadena.

### 4.6 Riesgos y mitigaciones

| # | Riesgo | Efecto | Mitigación |
|---|---|---|---|
| 1 | Tiendas congeladas `archunit-frozen/*`: las líneas guardan el FQN | Mover una clase hace que su violación pase a ser "nueva" y falle el CI | Reescribir las tiendas con el mismo mapa en el mismo PR; criterio: el total de líneas no crece. No usar `freeze.refreeze=true` (borraría la protección) |
| 2 | Descripciones de reglas con `..service..` | Cambia la clave en `stored.rules` y ArchUnit crea una tienda vacía (pasó con D4) | Agregar a la regla un patrón dual temporal (`..service..` o `..specialist..`) en un PR previo (paso 2), y cambiar la descripción solo una vez, en el cierre, reindexando con el mismo mapa; o dejar el nombre lógico de la regla y aceptar la re-indexación como excepción única autorizada por Gabriel |
| 3 | Línea base de `ModularityTest` (`modulith-baseline/*.txt`, con `COUNT <destino> <n>` para billing/enrollment) | Texto desactualizado -> fallo | Mismo script de reescritura; verificar con el test; la excepción COUNT no se toca porque no tiene nombres |
| 4 | PRs abiertos (hoy 7; #679 asistencia, #677 billing) | Conflictos de rename/import en sus ramas | Ventana por módulo; avisar al autor del PR; git sigue renames pero no ediciones dentro de archivos movidos; merge de `develop` en esas ramas antes de migrar su módulo |
| 5 | Nombres de tests (`AttendanceExportServiceTest` -> `AttendanceExporterTest`) | Surefire/`SurefireDiscoversEveryTestClassTest` y `SourceFileNameMatchesTypeTest` fallan si el nombre no coincide | Renombrar test y clase juntos con IntelliJ/OpenRewrite; el test mirror de paquete sigue la clase (`specialist/`) |
| 6 | Imports en tests y `@MockitoBean`/`@Import` con FQN en strings | Falla en runtime y no en compilación | `grep` de `"com.red_escuela.backend"` entre comillas en `src/test`; correr la suite completa, no solo compilar |
| 7 | `contracts/openapi.json` y Karate | El esquema OpenAPI usa nombres simples de DTO; mover paquetes no los cambia, pero renombrar un DTO sí | No renombrar DTOs en estos PRs (los de castellano van aparte, agente 1); correr `OpenApiSnapshotTest` y Karate en cada PR. **No verifiqué** si el snapshot incluye nombres calificados |
| 8 | Scripts y config con FQN fuera de Java | Fallan silenciosamente en CI (cobertura, logback, `spring.factories`) | Incluir en el sed los 8 archivos listados en 1.5; revisar `backend/pom.xml` (excludes de cobertura) y `coverage-usecase-summary.py` |
| 9 | Spring Modulith `@NamedInterface("api")` en `usecase` de 7 módulos | Al aplanar `usecase/studentrecord` se movería un paquete que Modulith considera público | No tocar el `package-info` de `usecase` en estos PRs; decidir su suerte en Q7 |
| 10 | Costo de CI y de revisión por diffs enormes | Revisión superficial | Diffs de pura renombración: checklist 4.4; revisión automática con `git diff -M`; revisión de Gabriel solo en el primer PR de cada tipo |
| 11 | Cola de refactors compite con 60% gestión / 40% motor | Se desfasa el roadmap | Hacerlo en tiempos muertos; el paso 0 y el 2 son baratos y entregan valor ya (docs + regla) aunque el resto se demore |

## 5. Reglas ArchUnit nuevas (fijan la convención)

Todas con el estilo de la casa: `FreezingArchRule`, test negativo de fixture (carpeta `architecture/fixture/...`), entran congeladas con la cuenta de hoy y llegan a cero con la migración.

| # | Regla | Contenido | Estado esperado al cerrar |
|---|---|---|---|
| N1 | `Service` solo para casos de uso | Las clases cuyo nombre termina en `Service` residen en `..usecase..` y tienen interfaz `*UseCase` (excepciones listadas: `FileStorageService`, `EmailService`, `Current*Service`) | cuenta de hoy = 77 (menos las excepciones), llega a 0-5 |
| N2 | Nada de `..service..` | Ninguna clase reside en un paquete cuyo último segmento sea `service` (excepto `shared.mail`/`shared.storage` hasta decidir) | 0 |
| N3 | Sufijo por carpeta | `..specialist..` y `..api..`: nombre termina en `Finder|Reader|Recorder|Resolver|Calculator|Loader|Builder|Validator|Guard|Factory|Submitter|Canceller|Upserter|View|Port|Checker|Exporter|Lister|Rejector|Drafter`, lista cerrada ampliable por PR; `..policy..` termina en `Policy` | cuenta de hoy a medir |
| N4 | Subpaquete de `usecase` no se llama como el módulo ni es un solo caso | `<modulo>.usecase.<x>`: `<x>` != nombre del módulo; si el módulo tiene un único `<x>`, debe ser plano | 0 (sale `usecase/studentrecord`, `usecase/attendance`, `usecase/announcement`) |
| N5 | Policy pura en `policy/` | Las clases `*Policy` residen en `..policy..` (o `..domain..`) y no están anotadas con `@Component` salvo en `api` | cuenta de hoy a medir |
| N6 | Cero javadoc salvo `package-info` | Test que escanea fuentes (mismo mecanismo que `SourceFileNameMatchesTypeTest`): `/**` solo en `package-info.java`; y `package-info` de cada paquete con clases tiene javadoc con los cuatro rótulos (Qué es, Expone, No hacer, Ejemplo) | 0 violaciones; hace cumplir la excepción en ambos sentidos |
| N7 | Documentación obligatoria | Cada paquete de la tabla 3.2 (en cada módulo) tiene `package-info.java` | 0 |
| N8 | `Port` implementado por `*PortAdapter` | La clase que implementa un `*Port` termina en `PortAdapter` y vive en otro módulo | sujeto a Q8 |

Reglas existentes que hay que adaptar al mover `service`: R3 (`ModulePatternRules.specialistsDoNotDependOnUseCases`), la lista blanca de R1 (11 reglas, una por módulo, en `ArchitectureRules` alrededor de las líneas 230-242), `TRANSACTION_BOUNDARY_PACKAGES`, la lista de colaboradores permitidos del controller (3 FQN con `.service.`). Se reemplaza el patrón por uno que acepte ambos (`..service..` o `..specialist..`) durante la transición y se deja solo `specialist` en el cierre.

## 6. Qué NO verifiqué

- No corrí compilación, ArchUnit, Modulith, Karate ni ningún test: los conteos son de `git ls-tree`/`git grep` sobre `origin/develop` y las cuentas de violaciones nuevas (N1-N5) son estimaciones (N1 sí tiene un número real: 77 `*Service` fuera de `usecase/`, incluyendo excepciones legítimas que no restó).
- No leí cuerpos de clases. Los nombres de método de los ejemplos (`readStudentAttendance`, `justifyAttendance`) son ilustrativos. La agrupación de `usecase/attendance` en `classsession`/`record`/`justification` está inferida solo de nombres de clase.
- No verifiqué qué implementa hoy un `*Port` (el grep `implements ... Port` no devolvió resultados útiles; puede ser que las implementaciones estén con el nombre de interfaz en otra forma o que aún no existan, como dice `modules.md` de `EnrollmentPaymentEligibilityPort`). Por eso `PortAdapter` (N8) queda como pregunta.
- No verifiqué si `OpenApiSnapshotTest` o los `.feature` de Karate contienen nombres de paquete (el grep solo mostró que `karate-config.js` y las clases `Karate*` contienen la cadena `com.red_escuela.backend`).
- No leí `DocsIndexTest`, `coverage-usecase-summary.py`, `backend/pom.xml` ni `spring.factories`: solo sé que contienen FQN.
- No leí los PRs abiertos: de #679 y #677 asumo solo por la rama que tocan asistencia/billing.
- No leí ni integré las notas de los agentes 1 y 2 (no existían al momento): anomalías y vocabulario son una muestra, no un inventario.
- Los tokens por módulo se aproximan con bytes/3,5 (heurística, no tokenizador). Las estimaciones de costo de la migración son juicio mío, no medición; la hipótesis de fondo es que el rename se hace por script y no leyendo clases.
- No evalué el frontend ni los otros directorios del repo (el backlog dice "backend primero").

## 7. Preguntas cerradas para Gabriel (con recomendación)

1. **Q1. ¿Opción A (renombrar `service` a `specialist`, `api` se queda)?** Recomiendo **sí**. Alternativas: B (`specialist/exposed`) o C (solo documentación).
2. **Q2. ¿`Service` pasa a significar únicamente la implementación de un caso de uso, y los 77 `*Service` fuera de `usecase` se renombran con sustantivo de rol?** Recomiendo **sí**.
3. **Q3. ¿Se queda el `Port` solo para interfaz invertida y `api` no usa `Port`/`Adapter` para sus especialistas concretos?** Recomiendo **sí** (es lo que pide D1 del ADR 0002).
4. **Q4. ¿Aprobás la excepción de `package-info.java` con la plantilla de cuatro rótulos (Qué es / Expone / No hacer / Ejemplo), en castellano?** Recomiendo **sí**.
5. **Q5. ¿Se automatiza la excepción con la regla N6 (cero javadoc fuera de `package-info`)?** Recomiendo **sí**; hoy se cumple por convención.
6. **Q6. ¿Aplanamos `usecase/studentrecord` y renombramos `usecase/attendance`/`announcement` (regla N4)?** Recomiendo **sí**; en attendance basta con un renombre único (`record`) y el reparto en tres lo decidimos después.
7. **Q7. ¿Qué hacemos con `@NamedInterface("api")` en `usecase` de 7 módulos?** Recomiendo **dejarlo fuera de esta épica** y tratarlo en el paso de migración 3/4 del ADR 0002 (no tocar los `package-info` de `usecase`).
8. **Q8. ¿Las implementaciones de un `*Port` se llaman `<Nombre>PortAdapter`?** Recomiendo **sí**, pero queda para decidir cuando exista la primera (hoy no encontré ninguna).
9. **Q9. ¿Orden y ritmo?** Recomiendo: primero paso 0 y 2 (docs + reglas en detección, 2 a 3 paquetes), después herramienta + piloto en `academicrecord`, `attendance` como primer módulo real, billing al final y por subdominio, un PR por módulo y ventana sin PRs abiertos. ¿Arrancamos solo con el paso 0 y el 2 mientras corre el 60/40 gestión/motor?
10. **Q10. ¿Se borra el PNG de la raíz `repository/der/DDL-v2.png` (o se mueve a `docs/`)?** Recomiendo **moverlo a `docs/`**.

## 8. Resumen del costo

| Opción | Qué entrega | Paquetes ≤100k | Archivos movidos aprox. |
|---|---|---|---|
| A (recomendada) | `specialist` + roles en el nombre + docs + reglas | 22 a 26 (8 son billing) | ~900 + ~100 renombres de clase |
| B | A + `specialist/exposed` en lugar de `api` | 28 a 32 | A + ~190 |
| C | Solo docs, glosario y reglas para código nuevo | 3 | 0 |
