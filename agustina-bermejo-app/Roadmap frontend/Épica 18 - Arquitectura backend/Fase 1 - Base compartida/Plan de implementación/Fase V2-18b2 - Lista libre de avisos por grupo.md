---
proyecto: agustina-bermejo-app
tipo: fase
estado: diseñada
---

# Fase V2-18b2 — Lista libre de avisos por grupo

Mini-spec (funcional + técnica) del paquete que pasa la configuración de avisos de cobranza de **#202** (5 avisos fijos, D-359) a una **lista libre de avisos por grupo de enseñanza** con **excepciones por carrera o curso** (D-368, que reemplaza a D-359; D-359 queda como plantilla inicial). Solo configuración: el planificador que usa la lista es V2-18d1.

Lee además: [[Fase V2-18 - Avisos de cobranza]] (F1, "Patrón de diseño usado", "Configuración (18b)"), [[Registro de decisiones de facturación]] (manda sobre esta nota), [[Resumen de facturación]]. Mockups aprobados: https://claude.ai/artifact/Kbot1iJB5HLY7GXcGP62w7 (fuente sin commitear en `.claude/worktrees/usecase-architecture-pattern-12bccd/frontend/src/mockups/collectionReminders/`). Código citado: `origin/develop` `8e020284`, rutas relativas a `backend/src/main/java/com/red_escuela/backend/billing/configuration/`.

## Decisiones del 12-oct (prevalecen sobre el resto de esta nota)

Gabriel resolvió las contradicciones C-1 a C-5; quedaron registradas en el [[Registro de decisiones de facturación]] como **D-369 a D-373**. Donde el texto de abajo las contradiga, manda esto:

- **D-369 (C-2): los ajustes de envío son por política y por excepción.** Tope diario, franja, topes por alumno (espaciado y máximo mensual), umbrales de "Para contactar", meses post-baja y aviso al suspender se pueden definir en la política de grupo y en cada excepción; lo no definido hereda del ámbito global `COLLECTION_REMINDERS`. Resolución campo por campo: excepción → grupo → global. Cambios técnicos: `ReminderSchedule` suma `sendingOverrides` (`ReminderSendingOverrides`, los 9 campos opcionales; franja con inicio y fin juntos); `ResolvedReminderSchedule` suma los ajustes ya resueltos (`CollectionReminderSettings`); la Policy de coherencia valida los ajustes definidos con las mismas reglas del global. La decisión técnica 2 ("los 9 ajustes siguen globales") queda sin efecto: siguen existiendo en el global, pero como valor por defecto.
- **D-370 (C-5):** la plantilla de Cursos mensuales son los 5 avisos de D-359, igual que Carreras.
- **D-371 (C-1):** gana el tope por alumno de D-352; el resolutor expone los avisos recortados (`trimmedNotices`: aviso y fecha) cuando se le pasan las fechas de la cuota.
- **D-372 (C-3):** lo "previo al vencimiento" se determina por hito: `ReminderNotice.isBeforeDueDate(fechas)`; hito vencimiento con días negativos, o hito emisión cuya fecha resultante cae antes del vencimiento.
- **D-373 (C-4):** meses de resumen post-baja de 1 a 24, en el global, la política y la excepción.

## Depende de

- **#202 (V2-18b, mergeado):** ámbito global `COLLECTION_REMINDERS` con `CollectionReminderSettings` de 14 campos (`domain/CollectionReminderSettings.java:5-24`), `CollectionReminderScopeHandler` (`service/CollectionReminderScopeHandler.java:13-40`), `CollectionReminderSettingsCoherencePolicy` (`policy/CollectionReminderSettingsCoherencePolicy.java:8-60`), `CollectionReminderEffectiveFromNextDayPolicy` (D-350), endpoints `POST …/changes`, `POST …/validation`, `GET …/versions` (`controller/CollectionReminderSettingsController.java:26-68`) y la migración `V106__collection_reminder_configuration.sql`.
- **V2-06a (mergeado):** `ConfigurationVersion` con columnas `program_id` y `course_id` (`domain/ConfigurationVersion.java:47,53`; FK en `V94__configuration_version.sql:5-7`), `ConfigurationTopic` (`domain/ConfigurationTopic.java:5-50`), circuito común de propuesta / aprobación / publicación (`usecase/ProposeBillingConfigurationChangeUseCase`).
- **No depende de V2-05a**, pero la modalidad de cobro por curso (pago único / mensual, D-361) **todavía no existe**: `academicstructure/entity/Course.java` no tiene ningún campo de modalidad. Ver riesgo R-1.

**Queda abierto al terminar:** quién lee la lista (V2-18d1, planificador), el impacto "N alumnos con un aviso que cambia" (V2-18d2) y la pantalla (V2-18g1, que se re-alcanza con esta nota).

## Alcance

**Entra:**
1. La cadencia sale del ámbito global `COLLECTION_REMINDERS`: sus 5 campos de cadencia (`emissionReminderEnabled`, `daysAfterIssueReminder`, `daysBeforeDueReminder`, `daysAfterDueReminder`, `daysBeforeSuspensionReminder`) se eliminan. Los otros 9 (aviso al suspender, meses post-baja, espaciado, máximo mensual, franja, tope diario, umbrales de "Para contactar") **siguen globales** en ese ámbito.
2. Dos ámbitos nuevos, uno por grupo: `PROGRAM_REMINDER_SCHEDULE` (Carreras) y `COURSE_REMINDER_SCHEDULE` (Cursos con pago mensual). Cada uno tiene un **tema de grupo** (sin `program_id` / `course_id`) y **un tema por excepción** (con el id de la carrera o del curso).
3. Lista libre de avisos por tema, validada; versión 1 de cada grupo con la plantilla de D-359.
4. Resolución "excepción → grupo → plantilla" para una fecha.
5. Endpoints de los temas, del resumen de políticas y de quitar una excepción.

**No entra:** planificador y envío (18c, 18d1, 18e), impacto en alumnos (18d2), pantalla (18g1), modalidad de cobro por curso (V2-05a).

## Flujos (spec funcional)

### G1. Ver las políticas (D-368)

1. En **Configuración → Avisos de cobranza**, administrativo y director ven: Carreras, Cursos con pago mensual y las excepciones (cada una indica a qué grupo pisa). Cada política muestra su versión vigente, la cantidad de avisos y si tiene una propuesta pendiente.
2. Los cursos de pago único no aparecen: no tienen avisos.

### G2. Editar la lista de un grupo (D-368, D-351, D-350)

1. Sobre la línea de tiempo se agrega, edita, duplica, repite o elimina avisos. Cada aviso tiene: **hito** (emisión, vencimiento o suspensión), **días** antes o después del hito, **canales** (App, Mail o ambos), **repetición opcional** (cada N días hasta el vencimiento o hasta la suspensión) y **tipo de mensaje** (emisión, recordatorio, por vencer, vencida, antes de suspender).
2. El aviso de emisión es fijo: día de emisión, solo App, sin repetición, a lo sumo uno (D-344).
3. El cambio sigue el circuito de configuración: el administrativo propone y el director aprueba, o el director publica directo; confirmación Hoy / Nuevo / Diferencia; vigencia mínima **mañana** (D-350); una propuesta abierta por tema (D-116).

### G3. Crear, editar y quitar una excepción (D-368)

1. "Excepción" → se elige una carrera (pisa a Carreras) o un curso (pisa a Cursos con pago mensual); la lista arranca como copia de la del grupo y se edita igual que en G2. Crear una excepción es la primera versión de su tema, con el mismo circuito.
2. **Quitar la excepción** es una versión más del tema que vuelve a la del grupo, con el mismo circuito y vigencia mínima mañana. Hasta esa fecha sigue rigiendo la excepción.
3. No puede haber dos excepciones para la misma carrera o curso (es el mismo tema).

### G4. Qué lista se aplica a una cuota (D-368, D-350)

Para una fecha de planificación: si la carrera o el curso de la inscripción tiene una excepción vigente ese día (y no está quitada), se usa la excepción; si no, la del grupo; si no hay versión del grupo, la plantilla de D-359. Un curso de pago único no tiene lista.

### Criterios de aceptación

- Dado Carreras con los 5 avisos de D-359 y una excepción para Tecnicatura en Enfermería con 4, cuando se resuelve la lista de una cuota de Enfermería, entonces se usan los 4 de la excepción; para una cuota de otra carrera, los 5 del grupo (D-368).
- Dado un administrativo que propone para Carreras pasar el aviso "por vencer" de −1 a −2 días con vigencia 4/3, entonces queda pendiente, sigue rigiendo −1 y el director recibe el aviso; cuando el director aprueba el 3/3, entonces desde el 4/3 rige −2 (D-351, D-350).
- Dado una propuesta con un aviso de emisión por mail, con dos avisos en el mismo hito y día, con días 61, con un aviso de suspensión +1, o con repetición cada 0 días, entonces 400 con `violations[]` y el campo de cada error.
- Dado una excepción de Enfermería que se quita con vigencia 10/3, entonces el 9/3 rige la excepción y desde el 10/3 la de Carreras; el historial de Enfermería muestra la quita.
- Dado una propuesta abierta en la excepción de Enfermería, entonces se puede proponer en paralelo un cambio en Carreras y en Cursos con pago mensual (temas distintos), pero no otro en Enfermería (409 `PROPOSAL_ALREADY_OPEN`).
- Dado un preceptor, un docente o un alumno, entonces 403 en todos los endpoints; un administrativo que intenta aprobar, 403.

## Patrón de diseño usado

- **Versión inmutable con vigencia + Strategy por ámbito (reutilizado de V2-06a y #202 tal cual).** Cada grupo es un `ConfigurationScope` más con su `ConfigurationScopeHandler`; una excepción es otro **tema** del mismo ámbito, distinguido por `program_id` / `course_id`, que son columnas que `configuration_version` ya tiene. Así una excepción hereda gratis el circuito, el historial, la regla de una propuesta abierta por tema y la vigencia; no se escribe otro circuito ni otra tabla.
- **Value Object.** `ReminderSchedule` (lista ordenada de `ReminderNotice`) y `ReminderNotice` / `ReminderRepetition`, inmutables, con forma válida en el constructor (nulos, rangos de tipo). La coherencia de negocio (duplicados, aviso de emisión, hitos) va en una Policy para devolver `violations[]` en vez de una excepción en el primer error.
- **Specification / Policy (reutilizado de V2-00b).** `CollectionReminderScheduleCoherencePolicy`, pura sobre `shared.domain.policy`, registrada en `ConfigurationPolicySetsConfiguration` como las de #202.
- **Chain of Responsibility mínima para la resolución** (excepción → grupo → plantilla) en `ReminderScheduleResolver`, puro: recibe las versiones ya leídas y devuelve `ResolvedReminderSchedule` con su origen. No es un patrón con clases por eslabón: son tres pasos fijos; se nombra para que 18d1 lo use sin repetir el `if`.

## Decisiones de diseño (técnicas, con su motivo)

1. **Dos ámbitos y no uno con "grupo" en el tema.** `ConfigurationTopic` solo distingue por `programId`, `termId`, `courseId` y `cohortId` (`ConfigurationTopic.java:5`). Con un ámbito por grupo, "grupo" = tema sin id y "excepción" = tema con id, sin columnas nuevas ni otra clave.
2. **Los 9 ajustes de envío siguen globales.** El tope diario (D-343), la franja (D-342), los topes por alumno (D-352) y los umbrales de "Para contactar" (D-339) son del instituto o del alumno, no de una cuota: no tienen sentido por carrera. Ver la contradicción C-2 con el mockup.
3. **Quitar una excepción = versión con `followsGroupSchedule = true`.** Las versiones son inmutables y auditables; borrar filas rompería el historial y la vigencia "desde mañana". El resolutor salta esa versión y cae al grupo.
4. **`noticeKey` estable por aviso.** El cliente la genera para un aviso nuevo y la conserva al editar; el servidor la completa si falta. Permite la comparación Hoy / Nuevo / Diferencia (agregado, editado, eliminado) igual que el mockup (`noticeChanges` en `reminderPolicyData.js`) y le da a 18d1 una identidad por aviso para su registro.
5. **El tipo de mensaje es independiente del hito**, como en D-368 y en el diálogo del mockup (`NoticeDialog.jsx`, tipo y "hito de referencia" por separado). La validación estática solo cubre lo que no depende de la cuota (ver Policy). Que un aviso caiga antes de la emisión o después de la suspensión depende de las fechas de cada cuota: lo descarta 18d1 al planificar, no esta validación.
6. **Plantilla inicial igual para los dos grupos** (D-368: D-359 es la plantilla de Carreras y de Cursos mensuales). El mockup muestra 3 avisos para cursos solo como dato de ejemplo.
7. **La migración no reescribe propuestas abiertas**: si hay una versión `PROPOSED` o `SCHEDULED` de `COLLECTION_REMINDERS`, la migración aborta con un mensaje claro (ver Migración). Al 12-oct no hay datos productivos (todo local / demo), así que es una salvaguarda, no un caso esperado.

## Diseño técnico

### Modelo

```java
public enum ReminderMilestone { ISSUANCE, DUE_DATE, SUSPENSION }
public enum ReminderChannel { IN_APP, EMAIL }
public enum ReminderMessageType { ISSUANCE_NOTICE, AFTER_ISSUE_REMINDER, BEFORE_DUE_REMINDER, AFTER_DUE_REMINDER, BEFORE_SUSPENSION_REMINDER }

public record ReminderRepetition(int everyDays, ReminderMilestone until) { }
public record ReminderNotice(String noticeKey, ReminderMessageType messageType, ReminderMilestone milestone, int offsetDays,
                             Set<ReminderChannel> channels, ReminderRepetition repetition) { }
public record ReminderSchedule(boolean followsGroupSchedule, List<ReminderNotice> notices) {
    public static ReminderSchedule initial()          // D-359: ISSUANCE+0 [IN_APP]; ISSUANCE+5, DUE_DATE−1, DUE_DATE+10, SUSPENSION−1 [IN_APP, EMAIL]
    public static ReminderSchedule followingGroup()   // true, []
}

public record ProgramReminderSchedule(ReminderSchedule schedule) implements ConfigurationValues { scope() = PROGRAM_REMINDER_SCHEDULE }
public record CourseReminderSchedule(ReminderSchedule schedule) implements ConfigurationValues { scope() = COURSE_REMINDER_SCHEDULE }

public enum TeachingGroup { PROGRAMS, MONTHLY_COURSES }
public record ReminderScheduleTarget(TeachingGroup group, Long targetId) { }
public record ResolvedReminderSchedule(ReminderScheduleSource source, Long configurationVersionId, List<ReminderNotice> notices) { }
public enum ReminderScheduleSource { EXCEPTION, GROUP, TEMPLATE }
```

`ReminderMessageType` usa los nombres de `ReminderKind` de la spec V2-18 (§"Avisos y cadencia por defecto") para que 18d1 no traduzca. `offsetDays` negativo = antes del hito. `channels` como `EnumSet` (orden estable en JSON). `notices` se guarda ordenada por (hito, días).

Cambios en lo existente (fragmentos):
- `CollectionReminderSettings`: pierde los 5 campos de cadencia; `initial()` queda `(true, 6, 3, 4, 09:00, 11:00, 250, 14, 2)`. `CollectionReminderSettingsValues`, `CollectionReminderSettingsVersionResponse` y `CollectionReminderSettingsCoherencePolicy` pierden lo mismo (`policy/CollectionReminderSettingsCoherencePolicy.java:24-35` se borra).
- `ConfigurationScope` suma `PROGRAM_REMINDER_SCHEDULE`, `COURSE_REMINDER_SCHEDULE`.
- `ConfigurationTopic` (`:9-14` y `:41-46`): `PROGRAM_REMINDER_SCHEDULE` válido con `termId`, `courseId`, `cohortId` nulos y `programId` opcional; `COURSE_REMINDER_SCHEDULE` con `programId`, `termId`, `cohortId` nulos y `courseId` opcional. `key()`: `scope` o `scope + ":P" + programId` / `scope + ":C" + courseId`. Fábricas `ofReminderScheduleGroup(TeachingGroup)` y `ofReminderScheduleException(TeachingGroup, Long targetId)`.
- `ConfigurationValues` (`:7-24`): los dos records en `permits` y `@JsonSubTypes`.
- `BillingConfigurationReader` suma `reminderScheduleFor(ReminderScheduleTarget, LocalDate) → ResolvedReminderSchedule` (lee excepción y grupo y delega en `ReminderScheduleResolver`) y `listReminderScheduleTopicsEffectiveOn(TeachingGroup, LocalDate)` para el resumen.
- `ConfigurationVersionRepository` suma `findTopicsByScope(scope)` (temas con alguna versión, para listar excepciones).

### Policies

| Policy | Momento | Regla | Violación | D |
|---|---|---|---|---|
| `CollectionReminderScheduleCoherencePolicy` | `COLLECTION_REMINDER_SCHEDULE` | 0 a 20 avisos; `offsetDays` entre −60 y 60; `ISSUANCE` con días ≥ 0; `SUSPENSION` con días ≤ 0; sin dos avisos con el mismo hito y días; al menos un canal; `ISSUANCE_NOTICE` solo con `ISSUANCE` + 0 + `[IN_APP]` + sin repetición y a lo sumo uno; repetición: cada 1 a 60 días, `until` posterior al hito del aviso (`DUE_DATE` solo si el hito es `ISSUANCE` o `DUE_DATE` con días < 0; `SUSPENSION` si el hito no es `SUSPENSION`); `noticeKey` única en la lista | `INVALID_COLLECTION_REMINDER_SCHEDULE` (una violación por regla, con índice del aviso) | D-368, D-344 |
| `ReminderScheduleFollowsGroupPolicy` | ídem | `followsGroupSchedule = true` solo en un tema de excepción y con la lista vacía | `INVALID_COLLECTION_REMINDER_SCHEDULE` | D-368 |
| `CollectionReminderEffectiveFromNextDayPolicy` (existente) | `COLLECTION_REMINDER_EFFECTIVE_FROM` | se reutiliza en los dos ámbitos nuevos | `EFFECTIVE_FROM_BEFORE_NEXT_DAY` | D-350 |

Handlers: `ProgramReminderScheduleScopeHandler` y `CourseReminderScheduleScopeHandler`, como `CollectionReminderScopeHandler.java:13-40`. Excepción nueva: `InvalidCollectionReminderScheduleException` (400).

### API

Roles: ADMINISTRATIVO y DIRECTOR (como `CollectionReminderSettingsController.java:44,57,64`). Respuesta de `changes`: 201 con la versión (director) o 202 con `authorizationRequestId` (administrativo), igual que #202.

| Método y ruta | Cuerpo / respuesta |
|---|---|
| `GET /billing-configuration/collection-reminder-schedules` | `{ groups: [{ group, versionId, effectiveFrom, noticeCount, hasOpenProposal }], exceptions: [{ group, targetId, versionId, effectiveFrom, noticeCount, hasOpenProposal, followsGroupFrom }] }` (vigentes hoy; `followsGroupFrom` si hay una quita programada) |
| `POST /billing-configuration/collection-reminder-schedules/{group}/changes` · `/validation` · `GET …/versions` | `{ schedule: { notices: [...] }, effectiveFrom, changeReason }` |
| `POST /billing-configuration/collection-reminder-schedules/{group}/exceptions/{targetId}/changes` · `/validation` · `GET …/versions` | mismo cuerpo; la primera versión crea la excepción |
| `POST /billing-configuration/collection-reminder-schedules/{group}/exceptions/{targetId}/removal` | `{ effectiveFrom, changeReason }` → versión con `followsGroupSchedule = true` por el mismo caso de uso |
| `POST /billing-configuration/COLLECTION_REMINDERS/topics/COLLECTION_REMINDERS/changes` (existente) | **contrato cambia**: `values` pierde los 5 campos de cadencia |

`{group}` = `PROGRAMS` | `MONTHLY_COURSES`. Aviso en JSON: `{ noticeKey, messageType, milestone, offsetDays, channels: ["IN_APP","EMAIL"], repetition: { everyDays, until } | null }`. El resumen devuelve ids y no nombres: el front ya tiene `/programs` y `/courses`; así `billing` no suma una dependencia nueva a `academicstructure`. No hay montos en este paquete (Money y Percentage no aplican).

### UI (insumo para V2-18g1; poco texto, `feedback_ui_poco_texto`)

Reproduce el mockup aprobado; esta nota solo fija lo que el backend tiene que servir:
- **Arriba:** chips de política (Carreras, Cursos con pago mensual y una por excepción, con el badge "Pisa a Carreras" / "Pisa a Cursos"), botón "Excepción". Lo de pago único va en un tooltip, no en un párrafo.
- **Línea de tiempo** con los tres hitos y los avisos como fichas (días, tipo, ícono de canal, ícono de repetición); "Agregar aviso" y el diálogo de aviso. Las reglas (qué puede apagar el alumno, silencio con suspendida) en tooltip.
- **Ajustes de envío** en un bloque aparte y global (decisión 2; ver C-2).
- **Barra fija** "N cambios sin publicar" → paso 2 con la tabla Hoy / Nuevo / Diferencia (avisos agregados, editados y eliminados por `noticeKey`), vigencia y motivo. Pestañas segmentadas Vigente / Historial. "Quitar excepción" en la pestaña de la excepción.
- Traducciones en `frontend/src/lib/`: `ReminderMessageType`, `ReminderMilestone`, `ReminderChannel`, `TeachingGroup`.

## Migración

Número: **V111** si nadie lo tomó al abrir el PR. Verificado el 12-oct en `origin/develop` y `origin/master`: la última es `V110__billing_v2_daily_late_fee.sql`; **V108 no existe** pero no se puede usar (Flyway exige números crecientes y V109/V110 ya están aplicadas). V2-09b2b corre en paralelo y puede tomar V111: el primero que mergea se lo queda y el otro renumera **antes** de mergear (nunca renombrar una migración mergeada).

```sql
do $$ begin
  if exists (select 1 from configuration_version where scope = 'COLLECTION_REMINDERS' and status in ('PROPOSED', 'SCHEDULED')) then
    raise exception 'Hay una propuesta o versión programada de Avisos de cobranza: resolverla antes de migrar (D-368)';
  end if;
end $$;
```
1. `scope` check y `ck_configuration_version_topic`: reemplazarlos (como `V106:1-10`) sumando `PROGRAM_REMINDER_SCHEDULE` (`term_id`, `course_id`, `cohort_id` nulos) y `COURSE_REMINDER_SCHEDULE` (`program_id`, `term_id`, `cohort_id` nulos).
2. Insertar la versión 1 `EFFECTIVE` de los dos temas de grupo (`topic_key` = el ámbito), con vigencia `current_date`, `direct_publication = true`, el actor de `V106:12-15` y su fila en `configuration_version_status_change` (`PUBLISH_FOR_TODAY`, `LegacyConfigurationMigration`). La lista se arma con los 5 campos de la versión `EFFECTIVE` de `COLLECTION_REMINDERS` (que hoy valen los defaults de D-359), así un cambio ya aprobado no se pierde; el aviso de emisión solo si `emissionReminderEnabled` era verdadero.
3. `update configuration_version set config_values = config_values - 'emissionReminderEnabled' - 'daysAfterIssueReminder' - 'daysBeforeDueReminder' - 'daysAfterDueReminder' - 'daysBeforeSuspensionReminder' where scope = 'COLLECTION_REMINDERS'` (todas las versiones, para que el codec las lea con el record nuevo).

## Tests

`@Tag("D-368")` en todos, además del D propio. Integración = Testcontainers + MockMvc con la base aislada por clase (#211); los temporales, con `MutableClock`. Se adaptan los 4 tests de #202 (`CollectionReminderSettingsControllerIT`, `CollectionReminderSettingsVersioningIT`, `CollectionReminderPoliciesTest`, `CollectionReminderConfigurationMigrationTest`) a los 9 campos.

| # | Decisión | Dado | Cuando | Entonces | Herramienta |
|---|---|---|---|---|---|
| b2-01 | D-368 | Carreras con 5 avisos y excepción de Enfermería con 4, ambas vigentes | `reminderScheduleFor(PROGRAMS, enfermería, hoy)` / otra carrera | `EXCEPTION` con 4 / `GROUP` con 5 | Testcontainers |
| b2-02 | D-368 | ningún tema de cursos con versión | `reminderScheduleFor(MONTHLY_COURSES, curso, hoy)` | `TEMPLATE` con los 5 de D-359 | JUnit (resolver) |
| b2-03 | D-368, D-350 | quita de la excepción de Enfermería aprobada el 8/3 con vigencia 10/3 | se resuelve el 9/3 y el 10/3 | 9/3 `EXCEPTION`; 10/3 `GROUP`; el historial tiene la quita | MutableClock + Testcontainers |
| b2-04 | D-351, D-117 | administrativo | propone en Carreras "por vencer" −2 con vigencia 4/3 | 202, `PROPOSED`, rige −1, aviso al director | MockMvc |
| b2-05 | D-351, D-095, D-350 | director | aprueba el 3/3 / publica directo con vigencia 4/3 / con vigencia 3/3 | `SCHEDULED` y el 4/3 rige −2 / 201 / 400 `EFFECTIVE_FROM_BEFORE_NEXT_DAY` | MutableClock + MockMvc |
| b2-06 | D-368, D-344 | lista con: emisión por mail; emisión +1; dos emisiones; dos avisos `DUE_DATE` −1; días 61 y −61; `SUSPENSION` +1; `ISSUANCE` −1; sin canales; repetición cada 0 y 61; `until = DUE_DATE` desde `DUE_DATE` +3; `until = SUSPENSION` desde `SUSPENSION`; `noticeKey` repetida; 21 avisos | validación | una violación por caso, con el índice del aviso | JUnit parametrizado + PIT |
| b2-07 | D-368 | `followsGroupSchedule = true` en el tema de grupo; `true` con avisos | validación | `INVALID_COLLECTION_REMINDER_SCHEDULE` | JUnit + PIT |
| b2-08 | D-116 | propuesta abierta en la excepción de Enfermería | otra en Enfermería / una en Carreras / una en Cursos | 409 `PROPOSAL_ALREADY_OPEN` / 202 / 202 | MockMvc |
| b2-09 | D-368 | sin excepción de Radiología | `POST …/PROGRAMS/exceptions/{radiología}/changes` (director, vigencia mañana) | 201; el resumen lista la excepción con `noticeCount` | MockMvc |
| b2-10 | D-368 | `targetId` inexistente; `MONTHLY_COURSES` con id de carrera | `changes` | 404 / 404 (FK y tema no coinciden) | MockMvc |
| b2-11 | D-110 | PRECEPTOR, DOCENTE, ALUMNO; administrativo que aprueba | cada endpoint | 403 | MockMvc matriz |
| b2-12 | — | `ProgramReminderSchedule` y `CourseReminderSchedule` con repetición y sin ella | ida y vuelta por `ConfigurationValuesCodec` | sin pérdida, `channels` en orden estable | JUnit |
| b2-13 | D-368 | base con V110 y la versión `EFFECTIVE` de V106 con `daysBeforeDueReminder = 2` | se aplica la migración | grupos v1 con "por vencer" −2; `COLLECTION_REMINDERS` sin las 5 claves y legible con el record nuevo; los `check` aceptan grupo y excepción y rechazan `COURSE_REMINDER_SCHEDULE` con `program_id` | Testcontainers (migración) |
| b2-14 | D-368 | base con una versión `PROPOSED` de `COLLECTION_REMINDERS` | se aplica la migración | falla con el mensaje de la salvaguarda | Testcontainers (migración) |
| b2-15 | D-351 | settings globales sin los campos de cadencia | `POST …/COLLECTION_REMINDERS/…/changes` con tope 280; con un campo viejo `daysBeforeDueReminder` | 202; el campo viejo se ignora o da 400 según `FAIL_ON_UNKNOWN_PROPERTIES` del `ObjectMapper` (verificar y fijarlo en el test) | MockMvc |
| b2-16 | D-368 | Carreras, Cursos y 2 excepciones, una con quita programada | `GET …/collection-reminder-schedules` | 2 grupos y 2 excepciones; la quitada con `followsGroupFrom` | MockMvc |

## Partición en paquetes (≤ 100k cada uno, ya con × 1,5)

| Paquete | Alcance | Tests | Depende de | Base → × 1,5 |
|---|---|---|---|---|
| **V2-18b2a** Modelo, resolución y migración | VOs, ámbitos, `ConfigurationTopic`, Policies, handlers, settings sin cadencia (adaptar #202), `ReminderScheduleResolver`, reader, migración V111, registro D-368 en `docs/billing/decision-registry.md`, catálogo de Policies | b2-01…b2-03, b2-06, b2-07, b2-12…b2-14 + adaptar los 4 de #202 | #202 ✅ | ~60k → **~90k** |
| **V2-18b2b** API | 3 grupos de endpoints + resumen + quita, DTOs, contrato OpenAPI regenerado (job `backend-contract`, #192), Karate | b2-04, b2-05, b2-08…b2-11, b2-15, b2-16 | 18b2a | ~50k → **~75k** |

Modelo: Sonnet medio para los dos. 18b2b puede ir en el mismo PR que 18b2a si el agente llega con margen bajo 100k; si no, dos PRs seguidos. Después: V2-18c → 18d1, que pasa a leer `reminderScheduleFor` en vez de los 5 campos y guarda en `collection_reminder` también el id de la versión de la lista (la tabla borrador de 18d1 tiene un solo `configuration_version_id`).

## Verificación

- `./mvnw clean verify` con el semáforo de Maven; PIT ≥ 90 % en las Policies nuevas y en `ReminderScheduleResolver`; `BillingDecisionCoverageTest` con D-368; fila en `docs/testing/local-test-log.md`; guardarraíles de CI (#215).
- `git grep -n "daysBeforeDueReminder" origin/<rama> -- backend/src/main` = 0.
- QA endpoint por endpoint (G1–G4) con los usuarios `.demo`; en la base demo (5433), comprobar que la migración arma los dos grupos.

## Riesgos y mitigaciones

| # | Riesgo | Mitigación |
|---|---|---|
| R-1 | La modalidad de cobro por curso (D-361) no existe hasta V2-05a: hoy no se puede saber si un curso es de pago único | 18b2 no filtra por modalidad: el resolutor recibe el grupo y 18d1 decide si la cuota es de un curso mensual. V2-05a suma la Policy "la excepción de curso solo para cursos con pago mensual" y el filtro en el resumen. Hasta entonces, se trata a todos los cursos como mensuales |
| R-2 | Cambio de contrato de `COLLECTION_REMINDERS` (5 campos menos) | no hay front que lo consuma (`git grep` sin resultados en `frontend/src`); se regenera el contrato OpenAPI en el mismo PR |
| R-3 | Colisión de número de migración con V2-09b2b | tomar el número al abrir el PR; el segundo renumera antes de mergear |
| R-4 | Con repetición, una lista puede generar muchos mails por cuota | los topes globales de D-352 (a confirmar) siguen como salvaguarda en 18d1; ver C-1 |
| R-5 | Excepción a una carrera o curso dado de baja | la FK mantiene el historial; el resumen la muestra igual; quitarla es una acción explícita |

## Preguntas abiertas

- **Q-1. Lista vacía en un grupo.** ¿Se permite dejar Carreras o Cursos sin ningún aviso? Recomendado: sí (es una decisión del instituto), con la confirmación Hoy / Nuevo / Diferencia mostrando "sin avisos". *No bloquea:* la Policy acepta 0.
- **Q-2. Tope de 20 avisos por lista.** Es un número técnico de protección, no está en ninguna D-xxx. *No bloquea.*

## Contradicciones detectadas (resueltas el 12-oct: D-369 a D-373)

- **C-1 · D-368 (repetición) contra D-359 y D-352.** D-359 decía "cinco avisos por cuota, como máximo"; D-368 la reemplaza con una lista libre y repetición cada N días (el ejemplo de cursos del mockup repite "vencida" cada 7 días hasta la suspensión). D-352 (a confirmar) limita a 4 mails de recordatorio por mes y 3 días de espaciado: con repeticiones, los topes recortan en silencio avisos que el director configuró. Hace falta definir qué gana.
- **C-2 · Mockup contra D-339, D-342, D-343 y D-352.** En el mockup cada política, incluida cada excepción, edita los ajustes de envío (tope diario, franja, espaciado, mails por mes, umbrales de "Para contactar"): `reminderPolicyData.js` copia `SETTINGS_DEFAULTS` en cada política y `ReminderPolicyPage.jsx:286` muestra `ReminderSettings` dentro del editor de cada una. Las D-xxx los definen como valores del instituto (tope diario 250, franja 09–11, umbrales 14 días / 2 cuotas) y D-368 solo habla de la lista de avisos. Esta nota los deja globales (decisión 2); confirmar con Gabriel antes de 18g1.
- **C-3 · D-340 contra D-368 (tipo independiente del hito).** D-340 deja apagar los "mails previos al vencimiento"; el mockup lo ata al **tipo** de mensaje ("Recordatorio" y "Por vencer" se pueden apagar). Como D-368 permite elegir tipo e hito por separado, un aviso de tipo "Por vencer" puede caer después del vencimiento (p. ej. emisión + 15 días con vencimiento a 10) y sería apagable aunque ya no sea previo. Definir si la preferencia sigue al tipo o a la fecha real; impacta en 18c.
- **C-4 · Mockup contra #202 en meses post-baja.** El mockup valida 1 a 24 meses (`ReminderPolicyPage.jsx:40`); la Policy de #202 acepta ≥ 0 sin máximo (`CollectionReminderSettingsCoherencePolicy.java:48`). D-338 fija el default (6), no el rango.
- **C-5 · D-368 contra la plantilla de cursos del mockup.** D-368 dice que D-359 es la plantilla inicial de Carreras **y** de Cursos mensuales (5 avisos); el mockup muestra 3 avisos en Cursos (`COURSE_POLICY`). Esta nota sigue a D-368 (decisión 6).


## Estado al 15-oct-2026
- **18b2a** ✅ #218 (modelo, resolutor, policies, V111).
- **18b2b** ✅ #222 (API: resumen, changes, validation, versions, removal por grupo y excepción).
- **18b2c (nuevo, pendiente):** Karate de los endpoints de billing-configuration. No existe ningún feature de billing-configuration (solo `evaluacion-y-asistencia`), así que hay que armar autenticación y fixtures desde cero. Diferido desde 18b2b.
- Observaciones de la revisión de #222 anotadas en el PR, sin arreglar: N+1 en `reminderScheduleTopicState`, orden de excepciones por clave como string, excepciones con propuesta abierta o programada fuera del resumen, `followsGroupFrom` solo con la quita más temprana, `required` del OpenAPI con campos nullable, doble violación en un aviso de emisión mal armado.
- `/validation` con `followsGroupSchedule = true` responde 400 (no 200 con violations[]).
