---
proyecto: agustina-bermejo-app
tipo: análisis (solo lectura, sin cambios en el repo)
agente: 2 de 3 (semántica del patrón y vocabulario)
fecha: 2026-11-06 (backlog pedido el 7-nov)
fuente: origin/develop (git ls-tree / git grep / git show), ADR 0002, modules.md, backend.md, ModulePatternRules, frozen stores
relacionado: "Backlog - Reorganización de carpetas y naming del backend (7-nov)"
---

# Análisis 2: semántica del patrón y vocabulario

## 0. Resumen en 8 líneas

1. El ADR 0002 define cinco figuras (coordinador, caso de uso, especialista, herramienta, máquina) pero **ninguna es una carpeta**: una figura se reparte en varias carpetas y una carpeta mezcla varias figuras.
2. `api` NO es un puerto en sentido clásico: es la **fachada publicada de especialistas concretos** (70 clases `@Component`, 52 records `*View`/de lectura, 1 enum) más **19 interfaces**, de las cuales solo 6 cumplen la regla R7. Las otras 13 están congeladas como violación.
3. Hay **dos significados de "Port"** conviviendo: puerto invertido (lo declara el inferior, lo implementa el superior; 6 casos reales) y "interfaz del proveedor implementada por el mismo módulo" (12 casos, ninguno cumple R7).
4. `service` mezcla en una sola carpeta: especialistas internos, fachadas CRUD "sin caso de uso" (`ProgramService`), adaptadores de puertos de otro módulo (`EnrollmentActivityLookup`) y coordinadores (Jobs y Listeners, al menos 24 por sufijo). Además la palabra `Service` nombra dos roles: la implementación del caso de uso (303 clases en `usecase`) y 72 clases en `service`.
5. `usecase` también está declarado `@NamedInterface("api")` en 7 módulos, aunque el ADR dice que los casos de uso no se exponen (solo 4 imports cruzados entre módulos lo usan hoy, así que el daño es de documentación y no de comportamiento).
6. Spring Modulith **no depende del nombre de las carpetas** salvo del paquete raíz del módulo y de que el `package-info.java` viaje con la carpeta; `allowedDependencies` usa `"modulo :: *"` en todos los módulos, así que el nombre de la interfaz nombrada es irrelevante para renombrar.
7. Lo que sí limita un rename son las reglas de ArchUnit (matchean por `..service..`, `..api..`, `..usecase..`) y los almacenes congelados (413 líneas con `.service.`, 26 con `.api.`, 1.063 con `.usecase.`): los stores solo pueden achicarse, así que mover paquetes exige una excepción explícita de re-congelado.
8. **Recomendación**: alternativa B recortada y en etapas (ver §6): primero documentar y arreglar lo ambiguo (C), después separar `port`/`adapter`, sacar los coordinadores de `service` y recién ahí renombrar `service` a `specialist`. No llamar `*Port` a las clases concretas de `api`.

## 1. Qué significa HOY cada carpeta (ADR vs código real)

Datos: conteo por carpeta y sufijo sobre todo `backend/src/main/java` en origin/develop (3.965 archivos; billing 2.067, academicstructure 334, enrollment 264, identity 256, attendance 166, evaluation 165, graduation 156, notification 138, platform 136, shared 123, announcement 96, academicrecord 34, config 28). Ojo: la carpeta `repository/der` en la raíz es 1 solo archivo (no verifiqué su contenido; el backlog pedía confirmar si la raíz `repository` sigue existiendo: sí, con 1 archivo).

| Carpeta | Qué dice el ADR / modules.md | Qué hay realmente | ¿Coinciden? |
|---|---|---|---|
| `api` | "especialistas concretos, sin interfaz, y los records de lectura"; única excepción de interfaz: `*Port` (modules.md:21) | 142 tipos en 5 módulos con carpeta `api` (academicstructure 29, attendance 12, billing 27, enrollment 31, evaluation 10, identity 35, platform 5): 70 clases `@Component`/`@Service`, 52 records, 19 interfaces, 1 enum. Sufijos: `Finder` 35, `View` 26, `Port` 9, `Query` 9, `Reader` 6, `Checker` 4, `Lookup` 3, `Recorder` 2, `Creator` 2 | Parcial: 13 de 19 interfaces violan R7 (frozen). Hay clases que no son contrato de lectura sino escritura (`StudentOnboarding`, `FirstDirectorCreator`, `AttendanceProofSubmitter`) o política (`JustificationDeadlinePolicy`) |
| `events` | eventos con ids y valores planos | 92 archivos, 71 `*Event`, `@NamedInterface("events")` en 9 módulos | Sí |
| `model` | entidades que otro módulo referencia por JPA, `@NamedInterface("model")` **a nivel de tipo** | NO existe como carpeta salvo `platform/model` (4 clases: 3 `*Code`, 1 `*Kind`). Hay 29 anotaciones `@NamedInterface("model")` sueltas dentro de `entity/` (y 4 enums en `academicstructure.domain`) | Es un concepto sin carpeta: "model" es una etiqueta, no un lugar. Es la fuente de la confusión "no entiendo qué expone cada módulo" |
| `usecase` | `XxxUseCase` (interfaz) + `XxxService` (`@UseCase`); "no se exponen" | 663 archivos: 303 `*Service`, 300 `*UseCase`, 48 `*Command`. Organizada en subcarpetas por subdominio (`usecase/term`, `usecase/studentrecord`, ...). **Pero** `usecase/package-info.java` dice `@NamedInterface("api")` en academicstructure, announcement, attendance, enrollment, evaluation, graduation, identity | Contradicción: está expuesto como "api" en 7 módulos |
| `service` | "especialista": colaboradores compartidos, sin `@UseCase`; usan herramientas propias y `api` de inferiores | 612 archivos (incluye los `billing/<sub>/service`). Sufijos: `Service` 70, `Reader` 56, `Resolver` 26, `Finder` 21, `Query` 19, `Recorder` 15, `Loader` 14, `Job` 12, `Handler` 12, `Listener` 12, `Guard` 11, `Operation` 11, `Describer` 10, `Runner` 10 | Parcial: contiene coordinadores (Job/Listener), adaptadores de puertos ajenos y fachadas CRUD |
| `controller` | coordinador: llama solo a casos de uso de su módulo | 110 `*Controller` | R4 congelada con 265 líneas de violación (controllers que usan `service`/`repository`/use case ajeno) |
| `dto` | request/response como `record` | 382 archivos: 222 `*Response`, 132 `*Request` | Sí |
| `domain` | no está en el ADR; en `backend.md` y billing v2: agregados, VOs, máquinas de estado | 536 archivos (billing 448): `Event` 26, `Status` 21, `Type` 17, `Machine` 16, `Change` 14, `Facts` 11 | Sin definición en el ADR |
| `policy` | decisión pura, `@PolicyRule`, sin Spring (reglas de billing v2) | 299 archivos: `Policy` 196, `Check` 33, `Context` 28, `Rejections` 11 | Definida solo para billing v2 (ArchitectureRules); en otros módulos hay 2-4 clases |
| `entity` | entidades JPA | 132 archivos | Sí; las de `model` se exponen, el resto no |
| `repository` | herramienta, nadie más la toca | 130 archivos (112 `*Repository`) | Sí (R9 congelada) |
| `operation` | billing v2: `BillingOperation` por el `BillingOperationPipeline` | 150 archivos: `Operation` 22, `Step` 19, `Command` 18, `Port` 7, `Job` 6 | Solo en billing; hay 7 `*Port` internos de billing con otro sentido (puerto de salida hacia gateways) |
| `exception` | internas | 431 archivos | Sí |
| `infrastructure` / `gateway` / `adapter` | técnico puro (backend.md) | 15 + `billing/payment/gateway` 12 | Aquí SÍ hay "adaptadores" en sentido hexagonal (mercadopago, manual) |

### Dos organizaciones de carpetas conviven (relevante para el Agente 1 y 3)

- **Rol primero, subdominio dentro** (academicstructure, announcement, attendance, enrollment, evaluation, identity, platform, academicrecord): `usecase/<subdominio>/...`. Ejemplo: `academicrecord/usecase/studentrecord/` (20 archivos = 10 pares UseCase/Service). Es lo que Gabriel ve raro: `studentrecord` es el subdominio del módulo dentro de la carpeta de rol, no un "otro nivel".
- **Subdominio primero, rol dentro** (billing, `graduation/certificate`, `notification/delivery` y `reporting`): `billing/payment/{usecase,service,policy,domain,...}`. Es lo que D-173 fijó como regla para billing nuevo.
- La regla ArchUnit R1 y la R9 hablan de "subdominio" y soportan los dos, pero el `ModulePatternRules` matchea `..usecase..`, por lo que sirve en ambos.

## 2. Definiciones precisas y dónde el código NO las cumple

### 2.1 Definiciones (las que propongo fijar; las 4 primeras son del ADR, el resto las agrego)

| Término | Definición precisa | Dónde vive hoy |
|---|---|---|
| **Coordinador** | Punto de entrada que dispara un flujo y no tiene regla de negocio: controller HTTP, `@Scheduled`/job, listener de evento. Solo llama casos de uso de su módulo. | `controller/` (110), pero también `service/` (Jobs, Listeners) |
| **Caso de uso** | El guion de un flujo que un actor pide. Interfaz `XxxUseCase` con un método + implementación `XxxService` con `@UseCase`. Solo llama especialistas. Nunca otro caso de uso. | `usecase/<subdominio>/` |
| **Especialista** | Clase concreta que hace una cosa con una herramienta (repositorio, mapper, cliente) y la presta a los casos de uso o a otros módulos. No depende de `usecase`. Lleva `@Transactional` (D4). | `service/` (interno) y `api/` (expuesto) |
| **Herramienta** | Repositorio, mapper, cliente. Nadie fuera del especialista la toca. | `repository/`, `infrastructure/`, `gateway/` |
| **Puerto (invertido)** | Interfaz declarada por el módulo **inferior** en su `api`, nombrada `*Port`, que implementa un módulo **superior**; sirve para que el inferior pida algo hacia arriba sin depender de él. | `api/` (interfaces) |
| **Adaptador** | Clase de un módulo que implementa el puerto de **otro** módulo (o un cliente que habla con un sistema externo: Mercado Pago, mail). | hoy en `service/` o incluso en `api/` |
| **Especialista expuesto** | Especialista concreto, sin interfaz, que un módulo superior inyecta directo. Es lo que el ADR llama "api". | `api/` (70 clases) |
| **Lector (Reader)** | Especialista de solo lectura que devuelve datos ya armados (records/listas). `@Transactional(readOnly = true)`. | `service/` 56, `api/` 6 |
| **Buscador (Finder)** | Especialista que localiza **una** cosa por clave y devuelve la entidad/valor o lanza no-encontrado. | `api/` 35, `service/` 21 |
| **Escritor (Recorder/Creator/Loader/Submitter)** | Especialista que escribe un cambio de estado. | `service/` Recorder 15, Loader 14; `api/` Recorder 2, Creator 2 |

### 2.2 Dónde el código no las cumple (con archivo)

1. **"Puerto" tiene dos significados.** Verificado leyendo `implements` en develop:
   - Puerto invertido de verdad (6): `academicstructure/api/SectionEvaluationSetupPort` implementado por `evaluation/service/SectionEvaluationSetup`; `enrollment/api/CourseAdmissionChargePreviewPort` implementado por `billing/invoice/service/CourseAdmissionChargePreviewer`; `evaluation/api/GraduationRequestTriggerPort` implementado por `graduation/service/ProgramGraduationRequestTrigger`; `identity/api/InstructorProfileCreationPort` implementado por `academicstructure/service/InstructorProfileCreator`; `identity/api/StudentEnrollmentActivityPort` implementado por `enrollment/service/EnrollmentActivityLookup`; `enrollment/api/EnrollmentWithdrawalBillingPort` implementado por `billing/api/WithdrawalCorrectsLateFeesPort`.
   - "Interfaz del proveedor" implementada por el **mismo** módulo (12), contraria a la R7: `billing/api/EnrollmentDebtGuard` implementado por `billing/invoice/service/InvoiceDebtEnrollmentGuard`; `billing/api/PaymentFactsQuery` por `billing/payment/service/StoredPaymentFactsQuery`; `enrollment/api/AdmissionApplicationExpiryPort` por `enrollment/service/RepositoryAdmissionApplicationExpiryPort` (consumido por `billing/note/service/AdmissionApplicationExpiryJob`); `enrollment/api/CourseEnrollmentApplicationCancellationPort` por `enrollment/service/RepositoryCourseEnrollmentApplicationCancellationPort`; `academicstructure/api/BusinessDayCalendar` por `academicstructure/service/HolidayBusinessDayCalendar`. Las 13 violaciones congeladas de R7 son exactamente: 11 sin sufijo `Port` + 2 `*Port` sin implementador ajeno (leído del store).
   - Nombre engañoso: `billing/api/WithdrawalCorrectsLateFeesPort` es un **adaptador** (implementa `EnrollmentWithdrawalBillingPort`) con nombre de puerto y vive dentro de `api`. Es el caso más claro de por qué Gabriel no entiende el modelo.
   - `Query` es interfaz en `billing/api/EnrollmentPaymentStandingQuery` y clase concreta en `billing/api/StudentOutstandingDebtQuery`; `Lookup` igual (`AdmissionReceiptLookup` interfaz, `BankTransferAdmissionReceiptLookup` clase en `api`).
2. **`api` no es solo lectura.** `identity/api/StudentOnboarding`, `FirstDirectorCreator`, `InstitutionProvisioner`, `attendance/api/AttendanceProofSubmitter`, `enrollment/api/SectionEnrollmentOutcomeRecorder` escriben. El ADR dice "especialistas y records de lectura que devuelven": la escritura no está contemplada con otro nombre.
3. **`service` mezcla roles.** Coordinadores por sufijo: 12 `*Job` y 12 `*Listener` (ej. `billing/collections/service/LateFeeOnInvoiceSettledListener`, `enrollment/service/AdmissionEnrollmentStalledJob`, `announcement/service/ScheduledAnnouncementDispatchJob`); `Handler` (12) y `Runner` (10) no los clasifiqué (parte son especialistas, p. ej. `billing/configuration/service/*ScopeHandler`). Fachadas CRUD sin caso de uso: `academicstructure/service/ProgramService`, `CourseService`, `SubjectService` (los controllers las llaman directo; `backend.md` lo justifica como "cohesivo"). Adaptadores: `EnrollmentActivityLookup`.
4. **`Service` es la palabra más sobrecargada**: 303 `*Service` en `usecase` (el guion de un flujo, `@UseCase`) y 72 `*Service` en `service`. `ModulePatternRules.USE_CASE_IMPLEMENTATION` identifica un caso de uso por "`@UseCase` o termina en `Service`" dentro de `..usecase..`; el sufijo sigue siendo la señal operativa.
5. **R3/R4 congeladas**: 11 líneas de `service` que dependen de `usecase`; 265 de controllers que usan service/repository/use case ajeno.
6. **`Current*Service`** (`identity/service/CurrentPersonService`, `CurrentStudentService`, `academicstructure/service/CurrentInstructorService`) no están en `api`, como dice `modules.md`; están en `service` y se permiten a los controllers por la lista blanca `NAMED_CONTROLLER_COLLABORATORS` en `ModulePatternRules.java`. La doc está desactualizada o la lista blanca es la excepción de hecho (no pude confirmar la intención).

## 3. Ambigüedades y contradicciones del ADR

| # | Tema | Qué dice | Qué pasa | Gravedad |
|---|---|---|---|---|
| 1 | Especialista expuesto vs puerto | `api` = especialistas concretos, "única excepción de interfaz: `*Port`" | Las 12 interfaces del proveedor no son excepciones válidas. Hay que decidir si pasan a clase concreta (paso 3 del ADR) o a puerto real | Alta |
| 2 | Qué es un caso de uso expuesto | "Los casos de uso no se exponen" (ADR) | 7 `usecase/package-info.java` dicen `@NamedInterface("api")`; modules.md aclara que billing queda fuera pero no menciona los otros 7. Hoy solo hay 4 imports cruzados a `usecase` | Media |
| 3 | `service` interno vs "especialista" | El ADR llama especialista a lo de `service/` y a lo de `api/` | Mismo nombre para lo interno y lo expuesto; Gabriel lo dice textual: "los especialistas se ven dentro de `api`" | Alta |
| 4 | `model` | "Un módulo expone tres paquetes" | `model` es un paquete virtual: no existe como carpeta, es una anotación sobre 29 entidades en `entity/` | Alta |
| 5 | Dónde va el adaptador | El ADR no define "adaptador"; dice "cero adaptadores" en consultas hacia abajo | Hay adaptadores reales (los 6 puertos invertidos) sin lugar declarado; viven en `service` o `api` | Alta |
| 6 | Coordinadores | "Coordinador = controller, @Scheduled, listeners, receivers; llaman solo casos de uso" | Los listeners y jobs viven en `service` y llaman especialistas o repositorios directo (no verifiqué cuántos llaman a un caso de uso) | Media |
| 7 | Dos formas de organizar subdominios | D-173: billing subdominio primero | El resto es rol primero (`usecase/<sub>`); no hay una regla única | Media |
| 8 | `@Transactional` | Vive en el especialista (D4); R10 ratchet con ~100 casos de uso congelados | El store de R10 tiene 55 líneas hoy (cuenta que baja), y `@Transactional(readOnly = true)` se pone a nivel de clase en `api` | Baja |
| 9 | `domain` / `policy` / `operation` | Se mencionan como "internos" | No hay definición en el ADR; las reglas de billing v2 viven en otro lado (backend.md "Motor de facturación v2") | Media |

## 4. Cómo se apoya Spring Modulith y qué limita un rename

Verificado en los `package-info.java` de develop:

- **Módulo = paquete de primer nivel** bajo `com.red_escuela.backend` (13 módulos). `@ApplicationModule(displayName, allowedDependencies)` está en `<modulo>/package-info.java`. Todos usan `allowedDependencies = {"shared", "identity :: *", ...}` con comodín `:: *` (todas las interfaces nombradas).
- **Interfaces nombradas**: 30 `@NamedInterface("api")` (paquete `api` en 7 módulos, paquete `usecase` en 7 más 16 anotaciones a nivel de tipo, p. ej. los records), 9 `@NamedInterface("events")` en `events/package-info.java` y 29 `@NamedInterface("model")` a nivel de tipo en entidades. Varias carpetas pueden compartir el nombre `"api"` (ya pasa: `api` y `usecase`).
- **Lo que NO limita**: el nombre de las carpetas hijas. Para Modulith, `attendance.api` y `attendance.port` son equivalentes si ambos llevan `@NamedInterface`. El `package-info.java` debe moverse con la carpeta o se pierde la exposición silenciosamente (la baseline lo detectaría como nuevas violaciones "depends on non-exposed type").
- **Lo que SÍ limita**:
  - `ModularityTest` + `modulith-baseline/` (11 archivos): los mensajes llevan FQN; solo 2 líneas mencionan `.service.`, ninguna `.api.`, así que un rename de carpeta casi no toca la baseline (los archivos de billing y enrollment guardan `COUNT` por destino, no texto).
  - Regenerar `docs/architecture/*.puml|*.adoc` (`ModuleDocumentationTest -Dmodulith.docs.update=true`): salida determinista, el diff mostraría los renames.
  - Mover una entidad con `@NamedInterface("model")` a una carpeta `model` real no cambia nada en Modulith pero rompe todos los imports (359 imports cruzados de `entity` hoy; no verifiqué cuántos son legítimos).
  - Modulith 1.4.13 y el registro de eventos usan nombres de clase serializados en la tabla de publicaciones (`event_publication`): renombrar paquetes de **eventos** impacta eventos pendientes. Es una suposición que no verifiqué en el código; conviene confirmarla antes de mover `events`.

### Efecto en ArchUnit (lo que realmente se rompe)

| Regla | Matchea por | Se rompe si... |
|---|---|---|
| R2 `useCasesDoNotDependOnOtherUseCases` | `..usecase..` y nombre `*Service`/`@UseCase` | se renombra `usecase` o el sufijo `Service` del caso de uso |
| R3 `specialistsDoNotDependOnUseCases` | `..service..` | se renombra `service`; además cambia la **descripción** de la regla, y el store congelado se indexa por descripción: hay que re-congelar (11 líneas) |
| R4 controllers | regex `.*\.(service|repository)(\..*)?` y `NAMED_CONTROLLER_COLLABORATORS` con FQN `identity.service.CurrentPersonService` | se renombra `service`; 265 líneas de store |
| R5/R6/R7 y `apiSignaturesExposeNoRepository` | `..api..` | se parte `api` en `api` + `port`: hay que extender los selectores |
| R10 `@Transactional` | `TRANSACTION_BOUNDARY_PACKAGES = service, operation, repository, api` (QualityRules) | se renombra `service` o se crea `port`/`adapter` |
| R1 (caso de uso depende de su subdominio) | `ArchitectureRules.java` usa `.service` 14 veces como literal | se renombra `service` |
| Reglas de billing v2 (D-173) | rutas `billing.<sub>.service` en 14 literales | idem, y los fixtures en `architecture/fixture/**/service/` (16 clases) también |
| Frozen stores | FQN completos | 413 líneas con `.service.`, 26 con `.api.`, 1.063 con `.usecase.` (mover `studentrecord` no altera el prefijo `.usecase.` salvo que cambie el subpaquete) |

Los stores solo pueden achicarse (`allowStoreUpdates=false`, `freeze.refreeze=false` en `archunit.properties`); cualquier rename de paquete necesita una excepción explícita del tipo de la de D4.

## 5. Propuestas de vocabulario

Convención para los ejemplos: `antes` es el archivo real en develop; `después` es el nombre propuesto.

### Alternativa A: nombres nuevos, estructura casi igual

`api` se queda; `service` pasa a `specialist`; las interfaces de `api` son `*Port`; los adaptadores quedan dentro de `specialist` con sufijo `Adapter`.

| # | Antes | Después |
|---|---|---|
| 1 | `attendance/service/AttendanceSectionAccess` | `attendance/specialist/AttendanceSectionAccess` |
| 2 | `academicstructure/api/SectionTeachingFinder` | se queda (clase concreta, no es Port) |
| 3 | `academicstructure/api/BusinessDayCalendar` (interfaz) | `academicstructure/api/BusinessDayCalendarPort` + `specialist/HolidayBusinessDayCalendarAdapter` |
| 4 | `billing/api/WithdrawalCorrectsLateFeesPort` (adaptador) | `billing/specialist/EnrollmentWithdrawalAdapter` |
| 5 | `enrollment/service/EnrollmentActivityLookup` | `enrollment/specialist/StudentEnrollmentActivityAdapter` |

- **ArchUnit**: reemplazar `..service..` por `..specialist..` en R3, R4, R10, billing v2 y fixtures; re-congelar ~413 líneas y renombrar las descripciones; R7 se mantiene.
- **Modulith**: sin cambio (las carpetas `specialist` no llevan `@NamedInterface`).
- **Ventajas**: respuesta directa a lo que pidió Gabriel; costo moderado.
- **Desventajas**: `specialist` seguiría conteniendo coordinadores (Jobs, Listeners) y fachadas CRUD; sigue habiendo especialistas en `api` y en `specialist` con el mismo nombre de figura; no resuelve las 12 interfaces del proveedor.

### Alternativa B: roles separados por carpeta (recomendada, en etapas)

Una carpeta por rol: `api` (especialistas expuestos + records), `port` (interfaces invertidas), `adapter` (implementaciones de puertos ajenos y clientes externos), `specialist` (internos), `usecase`, `controller`, y los coordinadores no HTTP en `listener/` y `job/`.

| # | Antes | Después |
|---|---|---|
| 1 | `academicstructure/api/SectionEvaluationSetupPort` | `academicstructure/port/SectionEvaluationSetupPort` |
| 2 | `evaluation/service/SectionEvaluationSetup` | `evaluation/adapter/SectionEvaluationSetupAdapter` |
| 3 | `billing/api/WithdrawalCorrectsLateFeesPort` | `billing/adapter/EnrollmentWithdrawalBillingAdapter` |
| 4 | `billing/collections/service/LateFeeOnInvoiceSettledListener` | `billing/collections/listener/LateFeeOnInvoiceSettledListener` |
| 5 | `enrollment/api/AdmissionApplicationExpiryPort` (+ `enrollment/service/RepositoryAdmissionApplicationExpiryPort`) | clase concreta `enrollment/api/AdmissionApplicationExpiryFinder` (ADR paso 3: se elimina la interfaz) |

Además `attendance/service/AttendanceSectionAccess` pasaría a `attendance/specialist/AttendanceSectionAccess`.

- **ArchUnit**: R7 se reescribe más simple: toda interfaz en `..port..` se llama `*Port` y su implementación vive en `..adapter..` de **otro** módulo (y deja de aplicar a `api`, que pasa a "sin interfaces", lo cual endurece D1). R3/R4/R10 apuntan a `..specialist..`. Re-congelar ~413 + 26 líneas. Nueva regla: nada en `..adapter..` es llamado por un caso de uso.
- **Modulith**: `port/package-info.java` con `@NamedInterface("api")` (mismo nombre que `api`, como ya hace `usecase`); `adapter` y `specialist` internos. `allowedDependencies` no cambia.
- **Ventajas**: cada figura del ADR tiene su carpeta; Gabriel puede abrir una carpeta y saber qué es; elimina que un adaptador tenga nombre de puerto.
- **Desventajas**: es la que más archivos toca (612 en `service` más 19 en `api`); `port` tiene solo 6-7 archivos reales (el resto de las 19 interfaces se vuelven clases o se borran); el sufijo `Adapter` puede confundirse con los adaptadores de pasarelas de pago de billing (`gateway/mercadopago`).

### Alternativa C: mínima, documentar y arreglar lo ambiguo

Sin renombrar carpetas. Solo: (a) `package-info.java` y glosario en `modules.md`; (b) arreglar las 13 violaciones de R7 (12 interfaces del proveedor pasan a clase concreta o a `*Port` real; renombrar el adaptador `WithdrawalCorrectsLateFeesPort`); (c) sacar `@NamedInterface("api")` de los 7 `usecase/package-info.java`; (d) corregir el párrafo de `Current*Service` en `modules.md`.

| # | Antes | Después |
|---|---|---|
| 1 | `billing/api/EnrollmentDebtGuard` (interfaz) + `InvoiceDebtEnrollmentGuard` | clase concreta `billing/api/EnrollmentDebtGuard` (se elimina `InvoiceDebtEnrollmentGuard`) |
| 2 | `billing/api/WithdrawalCorrectsLateFeesPort` | `billing/service/EnrollmentWithdrawalBillingAdapter` |
| 3 | `academicstructure/api/BusinessDayCalendar` | clase concreta (hoy tiene un `default` y una sola implementación) |
| 4 | `enrollment/api/AdmissionApplicationExpiryPort` | clase concreta |
| 5 | `academicstructure/usecase/package-info.java` | sin `@NamedInterface` |

- **ArchUnit**: baja el store de R7 de 13 a 0 y se puede descongelar; ningún rename de paquete. R7 se queda igual.
- **Modulith**: se reduce la superficie expuesta (usecase deja de ser "api"); la baseline podría subir si algún consumidor usaba `usecase` (solo hay 4 imports cruzados, no verifiqué si todos pasan por la interfaz nombrada).
- **Ventajas**: casi sin riesgo, un PR por módulo, cierra las ambigüedades y baja deuda congelada.
- **Desventajas**: no responde a "service podría ser specialist"; Gabriel va a seguir viendo `service` con coordinadores adentro.

### Comparación

| Criterio | A | B | C |
|---|---|---|---|
| Archivos tocados (orden de magnitud) | ~620 + tests | ~700 + tests | ~25 |
| Re-congelado de stores | 413 líneas | 413 + 26 | baja (13 menos) |
| Riesgo de conflicto con PRs abiertos | alto | alto | bajo |
| Resuelve "adaptador vs puerto" | no | sí | parcial |
| Resuelve "coordinadores en service" | no | sí | no |
| Resuelve "especialistas en api" | parcial | parcial (queda `api` como fachada publicada) | no |
| Cabe en paquetes ≤100k tokens | 4 a 6 | 8 a 12 | 1 a 2 |

(Estimaciones de paquetes: mi criterio, no medidas.)

## 6. Recomendación

**B, ejecutada en 3 etapas, empezando por C:**

1. **Etapa 1 (C)**: documentar (`package-info` + glosario), pasar las 12 interfaces del proveedor a clases concretas (D1 y paso 3 del ADR ya lo piden), renombrar `WithdrawalCorrectsLateFeesPort`, quitar `@NamedInterface("api")` de `usecase`. Motivo: baja deuda real, es reversible y no conflicta con nada.
2. **Etapa 2**: crear `port/` y `adapter/`. Los 6-7 puertos invertidos reales pasan a `port/`, sus implementaciones a `adapter/` con sufijo `Adapter`. Motivo: es la parte de B con menos archivos y la que más aclara el modelo.
3. **Etapa 3**: sacar Jobs y Listeners de `service` y renombrar `service` a `specialist`. Motivo: recién ahí `specialist` es honesto; antes mezclaría coordinadores.

**No recomiendo** que las clases concretas de `api` terminen en `Port` (idea de Gabriel): un `SectionTeachingFinder` es un especialista concreto llamado directo, sin interfaz (D1); llamarlo `Port` contradice la definición y empeora la confusión actual.

**Alternativa corta si Gabriel solo quiere un cambio visible ya**: A solo con el rename `service` a `specialist`. Se pierde la separación de coordinadores y adaptadores, pero responde a su pedido textual.

## 7. Preguntas cerradas para Gabriel (con recomendación)

1. ¿Las clases concretas de `api` deben terminar en `Port`? **Recomendación: no.** `Port` solo para interfaces. Las clases concretas siguen con `Finder`/`Reader`/`Recorder`.
2. ¿Se renombra `service` a `specialist`? **Recomendación: sí, pero después de sacar los Jobs y Listeners** (etapa 3), no antes.
3. ¿Creamos las carpetas `port` y `adapter` para separar puertos invertidos y sus implementaciones? **Recomendación: sí** (etapa 2); son pocos archivos.
4. Las 12 interfaces del proveedor en `api` (`EnrollmentDebtGuard`, `PaymentFactsQuery`, ...) ¿pasan a clase concreta (ADR paso 3) o se mantienen como puertos por testeabilidad? **Recomendación: clase concreta** salvo que billing quiera mantener el contrato para el motor de facturación v2 (motor pausado).
5. ¿Se saca `@NamedInterface("api")` de los `usecase/package-info.java` de 7 módulos? **Recomendación: sí**, es lo que dice el ADR.
6. ¿Una sola organización de subdominios (rol primero o subdominio primero)? Esta pregunta es del Agente 3 pero impacta el vocabulario: **recomendación provisoria: subdominio primero** (como billing), para que `usecase/studentrecord` desaparezca como anomalía.
7. ¿Los Jobs y Listeners van en carpetas `job/` y `listener/` o en una sola `coordinator/`? **Recomendación: `listener/` y `job/`** (se entienden sin leer el ADR; `coordinator` es jerga).
8. ¿Se permite `package-info.java` con javadoc como excepción a "cero comentarios"? Pregunta del Agente 3; mi análisis de §1 muestra que es la única forma de explicar `model` (que no tiene carpeta).

## 8. Qué no verifiqué

- No ejecuté Maven, ArchUnit ni Modulith: los conteos de violaciones salen de los archivos de `archunit-frozen/` y `modulith-baseline/` en develop, no de una corrida.
- No clasifiqué `Handler`/`Runner` de `service` (22 clases): parte son coordinadores, parte especialistas.
- No leí tests (`src/test/java/.../service|api`) ni cuántos paquetes de tests espejan a producción; un rename los arrastra.
- No verifiqué si `event_publication` guarda nombres de clase de eventos (afecta mover `events`).
- No abrí `repository/der` (1 archivo en la raíz) ni `platform/model`.
- Conteos del `ArchitectureRules`/`QualityRules` (14 literales `.service`) son de grep, no de lectura completa.
- El conteo "70 clases / 52 records / 19 interfaces / 1 enum" clasifica la primera declaración de tipo de cada archivo en `api`; los records anidados no se cuentan.
- No leí los mensajes de commit ni el estado de PRs abiertos; los riesgos de conflicto son por tamaño, no medidos.
