---
proyecto: agustina-bermejo-app
tipo: spec de fase
estado: diseñada, no implementada
---

# Fase M5 — Corte de dependencias por módulo

Parte de [[Plan de implementación - Modularización]] (ola 4). **Nueve paquetes de trabajo
en paralelo**, uno por módulo **consumidor**: M5.identity, M5.academicstructure,
M5.enrollment, M5.attendance, M5.evaluation, M5.billing, M5.graduation, M5.announcement y
M5.notification.

## Depende de

- [[Fase M4 - APIs públicas por módulo]] mergeada completa (los 7 paquetes).
- **Queda sin resolver al terminar:** nada de la modularización. Al cerrar los 9 paquetes,
  la línea base queda vacía y M6 hace obligatorio `verify()`.

## Archivos propios

- El módulo propio completo.
- Su archivo `modulith-baseline/<módulo>.txt` (solo borrar líneas) y las líneas de
  `cycles.txt` que lo involucran.
- **Excepción autorizada:** archivos **nuevos** en `<módulo superior>/listener/` para
  escuchar un evento que este módulo empieza a publicar, y archivos **nuevos** en
  `<módulo superior>/` que implementen un puerto definido en M4. Nunca editar archivos
  existentes de otro módulo. Si falta un método en la API de un módulo inferior, se agrega
  en un archivo nuevo de su `api` y se avisa en el PR. Si eso no alcanza, se frena y se
  consulta: no se modifica la API existente de otro módulo.

## Qué resuelve (funcional)

Nada visible para el usuario. Al terminar, cada módulo usa a los demás solo a través de su
API, y ninguna dependencia apunta hacia una capa superior. Los flujos de plata e
inscripción siguen siendo síncronos y atómicos.

Criterios de aceptación (por paquete):

- Dado `modulith-baseline/<módulo>.txt`, entonces queda **vacío**.
- Dado `cycles.txt`, entonces no tiene ninguna línea que incluya este módulo como origen
  de la dependencia hacia arriba.
- Dados los tests de M2 y Karate, entonces pasan sin cambios.
- Dado un flujo que cruza módulos, entonces respeta la tabla de mecanismos del plan.
  Ninguno de billing ni enrollment pasa a async.

## Patrón de diseño usado

- **Facade** (consumir la API de M4) para las dependencias hacia abajo.
- **Domain Event síncrono** (Observer, GoF) para invertir dependencias hacia arriba cuando
  el módulo inferior solo avisa que algo pasó: el inferior publica, el superior escucha en
  la **misma transacción**.
- **Dependency Inversion / Port** cuando el inferior necesita una **respuesta** del
  superior: usa la interfaz que definió en M4, y el superior la implementa.

## Cómo elegir el mecanismo

1. ¿El módulo destino es de capa inferior? → usar su API (M4).
2. ¿Es superior y solo hay que avisar? → evento síncrono en `<este módulo>.events`, más
   un listener nuevo en el módulo superior.
3. ¿Es superior y necesito una respuesta? → puerto definido en mi `api`, implementado
   en el superior.
4. ¿Es un efecto externo (email, WhatsApp)? → evento async con registro (M1).

**Cuidado con los eventos síncronos:** el listener corre en la misma transacción. Si
lanza una excepción, aunque alguien la atrape, la transacción queda marcada para rollback
(es lo que causó B2). Los listeners **no lanzan excepciones esperables**: consultan antes
de actuar.

## Trabajo por módulo

### M5.identity
- Lo que quede hacia academicstructure, enrollment o billing después de M3. Por ejemplo, el
  alta de personal que hoy crea el `Instructor` (`InstructorRepository`, 4) pasa a
  publicar `StaffMemberCreatedEvent` síncrono, y academicstructure lo escucha y crea el
  `Instructor`.

### M5.academicstructure
- **→ billing** (`PriceRevisionService` 12, `FeeType` 6): al crear o cambiar el precio
  de un curso o carrera, publicar `CoursePriceChangedEvent`/`ProgramPriceChangedEvent`
  síncrono; billing crea la `PriceRevision`. Revisar si `Course.price` sigue teniendo
  sentido en academicstructure o si el precio vigente es solo de billing (decisión a
  documentar en el PR; no cambiar contrato HTTP).
- **→ evaluation** (`EvaluationScheme` 16, `SectionEvaluationConfigDraftInitializer` 4):
  `SubjectSection` pasa de relación JPA a `evaluationSchemeId` (misma columna, sin
  migración). Al crear una comisión se publica `SectionCreatedEvent` síncrono; evaluation
  crea el borrador.
- **→ identity**: usar `PersonQueries`/`CurrentPersonService` de la API.

### M5.enrollment
Es el más grande: 175 accesos a billing y 318 a academicstructure.
- **→ billing**:
  - `PaymentReceipt` (20): la solicitud de alta guarda `paymentReceiptId`, sin relación
    JPA.
  - `StudentDebtResolutionService` (13), `ScholarshipService` (8),
    `UploadPaymentReceiptUseCase` (8), `InvoiceFactory`, `EnrollmentWithdrawalCreditService`:
    se reemplazan por eventos síncronos (`ProgramEnrollmentCreatedEvent`,
    `EnrollmentWithdrawnEvent`, `EnrollmentApplicationSubmittedEvent`...) que billing
    escucha en la misma transacción, o por puertos cuando enrollment necesita una
    respuesta.
  - Si un endpoint de enrollment orquesta un paso de billing (por ejemplo, subir el
    comprobante al pedir el alta), evaluar si el endpoint se muda a billing con la misma
    ruta.
- `ProgramEnrollment → ProgramYearBillingTemplate`: la asignación de plantilla pasa a
  billing (billing referencia la inscripción, no al revés). Puede requerir migración: si
  la requiere, coordinar el número según las convenciones.
- `canEnrollInSubjects(Invoice)`: decide con su propio `billingStanding`, que billing
  actualiza por la API de enrollment.
- **→ academicstructure**: usar las consultas de M4.

### M5.attendance
- Usar `SectionQueries` (pertenencia de docente) en vez de `AttendanceSectionAccess`
  propio, y las consultas de academicstructure y enrollment.

### M5.evaluation
- **→ graduation** (`GraduationRequestAutoRequester`, 4): publicar `SubjectApprovedEvent`
  síncrono; graduation lo escucha y crea el pedido si corresponde, **consultando antes**
  si ya hay uno activo, sin depender de atrapar `GraduationRequestAlreadyActiveException`.
- **→ attendance**: usar `AttendanceQueries`.
- Pertenencia de docente: usar `SectionQueries`.

### M5.billing
- Implementar los listeners y puertos que pidieron enrollment y academicstructure. Los
  archivos nuevos los crean esos agentes; este agente revisa y completa la lógica interna
  de billing que llaman.
- **→ enrollment** (334 accesos): usar `EnrollmentQueries` y el use case de estado de
  cuenta, en vez de repositorios y entidades internas.
- **→ identity** (323): casi todo son auditorías `Person createdBy`, que quedan como
  `model`. El resto, por `PersonQueries`.

### M5.graduation
- Escuchar `SubjectApprovedEvent`. Usar `DebtQueries` para la verificación de deuda.

### M5.announcement
- Solo consultas de los módulos inferiores (sus 225 accesos: identity, academicstructure,
  enrollment, evaluation, attendance y billing).

### M5.notification
- Escuchar los eventos movidos en M3 desde los `events` de cada módulo. Recargar los
  datos por las consultas públicas.

### Coordinación entre M5.enrollment y M5.billing

Son los dos paquetes con más interacción. Para que no se bloqueen:
1. M5.enrollment publica sus eventos y deja los listeners de billing como archivos nuevos,
   con la lógica que hoy está en la llamada directa (mover, no reescribir).
2. M5.billing no toca esos archivos hasta que M5.enrollment mergea. Mientras tanto
   trabaja sus propias dependencias hacia enrollment e identity.
3. Si aparece una necesidad que no se resuelve sin editar un archivo del otro, frenar y
   avisar en el PR.

## Migración

Por defecto ninguna. Las excepciones posibles están señaladas arriba (plantilla de
facturación por año). El número se asigna al mergear.

## Tests

- Los de M2 y Karate, **sin cambios**: son la prueba principal.
- Por cada evento nuevo, un test con `Scenario` de Spring Modulith: "publicar X provoca Y
  en el módulo Z, en la misma transacción". Para los síncronos, verificar que un fallo del
  listener revierte el cambio del publicador.
- `@ApplicationModuleTest` del propio módulo arrancando en verde.

## Verificación

- [ ] `./mvnw -f backend/pom.xml verify` en verde, con el archivo de línea base del módulo
      vacío.
- [ ] El PR lista cada dependencia cortada y el mecanismo usado.
- [ ] Ningún `@ApplicationModuleListener` nuevo en billing ni en enrollment (la regla de
      M1 lo verifica).
