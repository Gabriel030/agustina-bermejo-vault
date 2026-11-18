---
proyecto: agustina-bermejo-app
tipo: spec de fase
estado: diseñada, no implementada
---

# Fase Q — Paquetes de calidad transversal

Parte de [[Plan de implementación - Calidad transversal]]. Cada sección es un paquete de
trabajo **autocontenido**, para un agente. Todo lo verificado acá se leyó en `develop`
`2983ad8`.

---

## Q1 — Puerto para la pasarela de pago

**Depende de:** Fase 3, M5.billing. Si en ese momento ya está mergeado `fix/billing`
(B3), partir de ahí.

**Qué resuelve:** `develop` ya tiene un puerto parcial,
`billing/infrastructure/SdkMercadoPagoPaymentFetcher` (implementa
`MercadoPagoPaymentFetcher`), que usa el webhook. Pero `CreateMpPreferenceService` sigue
usando el SDK de Mercado Pago directo, y la configuración global del SDK se fija en más de
un lugar. El objetivo es que **ningún use case conozca el SDK**: testear los pagos sin
Mercado Pago real, y que agregar otra pasarela sea escribir otro adaptador.

**Patrón:** **Port/Adapter** (hexagonal, solo para lo externo) y **Adapter** (GoF).
`PaymentGatewayClient` en `billing.api`, o interno de billing, con `createCheckout(...)`
y `fetchPayment(...)`. Un adaptador `MercadoPagoGatewayClient` en
`billing/infrastructure/` que configura el SDK una sola vez. Absorbe a
`MercadoPagoPaymentFetcher`.

**Criterios:** ningún import de `com.mercadopago` fuera de `billing/infrastructure/` (regla
de ArchUnit); los tests de pago corren con un fake del puerto; la firma del webhook falla
cerrada si falta el secret, fuera del perfil local.

**Tests:** use cases de pago con el fake; un test de contrato del adaptador con respuestas
grabadas del SDK. **Verificación:** `verify`; pago de prueba en el sandbox de Mercado Pago.

**Ver también:** [[Investigación - Pasarelas de pago por país]] (qué pasarela conviene por país y qué implica para el puerto).

---

## Q2 — Consultas sin N+1

**Depende de:** nada. Coordinar con la ola de la Fase 3 en curso.

**Qué resuelve:**
- `SectionRosterBuilder` (líneas 65-68 y 79-82) hace 3 `count` por alumno, más cargas
  lazy: una comisión de 40 alumnos dispara unas 200 consultas. Lo usan el roster y el
  reporte de ausentismo, que el docente abre todos los días.
- `FindLostPromotionBenefitsService` hace `findAll()` sobre una tabla que crece.

**Patrón:** no aplica un patrón de diseño. Es **consulta agregada** (`GROUP BY` con
proyección) en vez de iterar.

**Cambios:**
- Una consulta por comisión que devuelve, por inscripción, total, presentes y ausencias
  según `AttendanceStatus.countsAsAbsence()`, más `join fetch` de alumno y persona.
- Lo mismo para beneficios perdidos.
- Un helper de test (`QueryCountAssertions`, con las estadísticas de Hibernate) que
  verifica cuántas consultas hace un endpoint.

**Criterios:** el roster de 40 alumnos hace como máximo 3 consultas; los porcentajes son
los mismos que antes (test de caracterización).

**Verificación:** `verify`; `EXPLAIN` de la consulta nueva con el índice de 18.8.

---

## Q3 — Paginación de listados que crecen

**Depende de:** Fase 3, F1 (front por módulo).

**Qué resuelve:** de 80 endpoints GET que devuelven `List`, ninguno pagina (`Pageable`
solo aparece en 4 repositorios internos). Estos crecen sin tope con el uso:
- `MeNotificationController:24` (notificaciones del usuario);
- `StudentController:76` (padrón);
- `AttendanceChangeRequestController:65,72` (pedidos de cambio por estado);
- `GraduationRequestController:69,76`;
- el listado de mesas de examen sin filtro de estado.

**Patrón:** no aplica un patrón de diseño. Contrato paginado estándar.

**Cambios:** `Pageable` en el controller y `Page<T>` o `Slice<T>` en la respuesta, con
`page`, `size` y `sort`. Front: las tablas de esos módulos usan el paginador del servidor
(hoy `Paginador` pagina en el cliente).

**Contrato:** cambia a propósito. Coordinar en el mismo PR con el front del módulo.

**Criterios:** cada listado acepta `page`/`size` con un máximo de 100; el front pide de a
una página.

**Verificación:** `verify`, tests del front, y a mano con el padrón de 41 alumnos del seed
de demo en páginas de 20.

---

## Q4 — Respetar las preferencias de notificación

**Depende de:** se dispara junto con la Épica 5 Fase 2 (WhatsApp), o antes si se agrega
otro canal.

**Qué resuelve:** `NotificationPreference` existe (V56) y el usuario la edita desde su
perfil (`GetNotificationPreferencesService`, `UpdateNotificationPreferencesService` en
identity), pero el `NotificationDispatcher` no la consulta. La pantalla de preferencias
no tiene ningún efecto.

**Patrón:** **Strategy** por canal (ya existe `NotificationChannel`) más un filtro de
preferencias antes de despachar.

**Cambios:** identity expone en su API `NotificationPreferenceQueries`; el dispatcher
consulta por destinatario y por tipo antes de enviar por cada canal. La notificación in-app
sigue siempre activa, salvo que producto diga otra cosa.

**Criterios:** un usuario que apagó un tipo de aviso en un canal no lo recibe por ese
canal.

**Verificación:** `verify`; a mano desde Mi perfil.

---

## Q5 — Tiempo controlable y fixtures de test

**Depende de:** entre olas de la Fase 3, o después, módulo por módulo.

**Qué resuelve:** hay 127 llamadas a `.now()` sin `Clock`, así que testear jobs y
vencimientos (mora, lista de espera, ventanas de inscripción) exige fechas reales. Y
cada test arma sus propios datos: hay unos 215 helpers `persist*`/`create*` privados, con
`persistStudent` copiado 18 veces.

**Patrón:** **dependency injection** de `java.time.Clock` (un bean en config, que respeta
`ApplicationTimeZone`), y **Test Data Builder** para los fixtures.

**Cambios:**
- `Clock` inyectado en use cases, jobs y entidades que reciben la hora por parámetro
  (`approve(Long by, Instant now)`).
- `TestFixtures` por módulo en `src/test/.../<módulo>/fixtures/`, con builders
  encadenables.
- Se puede partir en un paquete por módulo, en paralelo.

**Criterios:** ningún `.now()` sin `Clock` en `src/main` (regla de ArchUnit); los tests de
jobs usan un `Clock` fijo.

**Verificación:** `verify`.

---

## Q6 — Seguridad declarativa y configuración validada

**Depende de:** Fase 3, M4 (`SectionQueries` en academicstructure).

**Qué resuelve:**
- Hay 208 `@PreAuthorize` escritos a mano, y el mismo conjunto de roles aparece escrito
  de formas distintas (`hasAnyRole(...)`, `ADMIN or DIRECTOR`, `DIRECTOR or ADMIN`).
- Las decisiones de acceso que dependen de datos (el docente es de la comisión, el alumno
  es dueño del recurso) están en los use cases o en los controllers, con mecanismos
  distintos.
- Hay 30 `@Value` y ningún `@ConfigurationProperties`, así que una propiedad mal escrita
  no se detecta al arrancar.

**Patrón:** **meta-anotaciones** de Spring Security (`@AdminOrDirector`,
`@TeacherOnly`…); un bean de autorización (`@sectionAccess.isInstructorOf(#sectionId)`)
sobre `SectionQueries`; y `@ConfigurationProperties` con `@Validated` para `jwt`,
`auth`, `mercadopago`, `mail` y `app`.

**Criterios:** ningún `@PreAuthorize` con una lista de roles literal fuera de las
meta-anotaciones (regla de ArchUnit); la app no arranca si falta una propiedad
obligatoria; los tests de 403 existentes siguen pasando.

**Verificación:** `verify`, incluidos los 403 de Karate.

---

## Q7 — Observabilidad por use case

**Depende de:** nada. Se puede hacer ya.

**Qué resuelve:** para vender y operar el sistema hay que poder responder "qué
operaciones fallan y cuánto tardan" sin leer código. Hoy hay métricas HTTP (Épica 17),
pero no por operación de negocio, y solo unas 17 clases tienen logger.

**Patrón:** **Aspect** (AOP) sobre la anotación `@UseCase` que ya existe. Es la
alternativa que se eligió en vez de un `execute()` genérico: se agrega lo transversal a
los 128 use cases sin tocar sus firmas.

**Cambios:**
- `@Around("@within(com.red_escuela.backend.shared.UseCase)")` que registra un timer de
  Micrometer `usecase.duration` con tags `usecase` (nombre de la interfaz) y `outcome`
  (`success` o el `code` de la excepción).
- Log `warn`/`error` con el `requestId` cuando falla.
- Sumar el panel a la spec de dashboards de la Épica 17.

**Criterios:** `/actuator/prometheus` expone `usecase_duration_seconds` por use case; la
cardinalidad se mantiene acotada (un valor por use case, no por parámetro).

**Verificación:** `verify`; el panel en el Grafana local.

---


**Queries PromQL para el panel** (entregadas por Q7, PR #142; van a la spec de dashboards de la Épica 17):
- Promedio por use case: `sum by (usecase, method) (rate(usecase_duration_seconds_sum[5m])) / sum by (usecase, method) (rate(usecase_duration_seconds_count[5m]))`
- Máximo (ventana de 2 min): `max by (usecase, method) (usecase_duration_seconds_max)`
- Tasa de fallos: `sum by (usecase, method, outcome) (rate(usecase_duration_seconds_count{outcome!="success"}[5m]))`
- Top 10 fallos por hora: `topk(10, sum by (usecase, outcome) (increase(usecase_duration_seconds_count{outcome!="success"}[1h])))`
- No hay p95: los histogramas están apagados (`percentiles-histogram.all=false`).

---

## Q8 — Desactivar OSIV

**Depende de:** Q2 y Fase 3 completa.

**Qué resuelve:** `spring.jpa.open-in-view` no está configurado, así que vale `true`. La
conexión a la base queda tomada hasta que termina de escribirse la respuesta, y las cargas
lazy en controllers y DTOs (N+1 escondidos) funcionan sin que nadie lo note.

**Patrón:** no aplica un patrón de diseño. Configuración, más corregir cada carga lazy
fuera de la transacción.

**Cambios:** `spring.jpa.open-in-view=false`, y por cada `LazyInitializationException`
que aparezca en los tests, resolverla en la consulta (`join fetch` o proyección), nunca
volviendo a activar OSIV.

**Criterios:** suite completa en verde con OSIV apagado.

**Verificación:** `verify` y recorrido manual con los usuarios `.demo`.

---

## Q9 — Asistencia mínima configurable (B12)

**Depende de:** [[Fase 18.5 - Precios, asistencia y períodos]] (`Percentage`). Faltan
confirmar los puntos abiertos de abajo.

**Regla decidida por Gabriel (3 de octubre de 2026):**
- La regla se expresa como **asistencia mínima**, no como máximo de faltas: **70%**.
- **Asistencias requeridas = 70% de las clases, redondeado siempre hacia arriba.** Si el
  70% da 15,1 o 15,6, el alumno necesita **16** asistencias.

**Qué resuelve:**
- Hoy el campo es `maxAbsencePercentage` (máximo de faltas), nada permite cargarlo, y el
  seed de demo carga **25** (o sea 75% de asistencia), no 70%.
- Pedir "techo del 70% de las clases" es matemáticamente lo mismo que "faltas ≤ 30% de
  las clases", porque las asistencias son números enteros. Ejemplo: con 22 clases se
  piden 16 asistencias, o sea hasta 6 faltas. El cálculo actual
  (`AttendanceRiskCalculator`: porcentaje de faltas contra el máximo, con `double`) da lo
  mismo si el máximo es 30, salvo errores de redondeo de punto flotante en el borde.
- Lo que sí cambia y hay que hacer:
  - expresar la regla como la dice el instituto (asistencias requeridas);
  - calcular con **cantidades enteras**, no con porcentajes `double`;
  - cargar el **70%**;
  - definir **sobre qué total** se calcula (hoy usa las clases registradas hasta el
    momento).

**Estado en `develop` según la sesión de Roadmap (3 de octubre de 2026), ya mergeado:**
- **#124** arregló la escala: compara porcentaje contra porcentaje, devuelve `null` sin
  clases registradas, bloquea tomar asistencia en feriado e impide pisar una asistencia ya
  cargada.
- **#132** hizo que "libre" no sea definitivo: si justifica y baja del máximo, recupera la
  condición. Funciona con el observer `AttendanceStatusChangedEvent` →
  `CourseworkConditionRecalculator`. **Este paquete tiene que mantener ese comportamiento.**
- La justificada ya no cuenta como falta (ausentes = `ABSENT` + `JUSTIFICATION_PENDING`).

**Lo que falta, todo de este paquete:**
1. **Total = clases dictadas de la comisión** (`ClassSession` en `HELD`), no la cantidad de
   asistencias registradas del alumno (`AttendanceRiskCalculator:37,50`). Hoy coincide
   solo si se tomó lista en todas las clases.
2. **Tasa por carrera y por curso**, con default 70% y endpoint (B12). El seed carga 25.
3. **Motivo de cancelación** y exclusión explícita de las canceladas.
4. **Techo en enteros** en vez del cálculo con `double`.

**Decisiones de Gabriel sobre el detalle (3 de octubre de 2026):**
- **El porcentaje mínimo se define por carrera** y aplica a todas sus materias. Para los
  cursos cortos, que no tienen carrera, se define en el curso.
- **La asistencia justificada no es inasistencia:** cuenta a favor del alumno, como una
  presencia.
- **El total es sobre las clases dictadas hasta el momento** (si tuvo 1 clase y asistió,
  tiene 100%), sin contar las que no se dictaron por un motivo válido (feriado, paro,
  actividad institucional u otro). Corregido el 3 de octubre de 2026: una versión
  anterior decía "planificadas".

**Clases que no se dictaron: se excluyen del cálculo, no se marcan presentes.**
Hay dos formas de tratarlas:
- **Marcar a todos presentes:** infla la asistencia y deja un registro falso ("presente"
  en una clase que no existió). Si después alguien audita o exporta las planillas, no
  coincide con la realidad.
- **Excluirlas del cálculo:** la clase queda registrada como cancelada, con su motivo, y
  no suma al total ni a las asistencias. Es la práctica habitual en sistemas de gestión
  académica.

Se elige **excluirlas**. Con 32 clases dictadas hasta hoy más 2 feriados y 1 paro
(cancelados), el total es 32 y las requeridas son techo(70% × 32) = techo(22,4) = **23**.

**Cambios:**
- `Program.minAttendanceRate` y `Course.minAttendanceRate` (`Percentage`), con 70% como
  valor por defecto al crear. Se elimina `maxAbsencePercentage` de las comisiones.
  Migración: `program`/`course` con `min_attendance_rate numeric(7,6) not null default
  0.7` (en este caso el default sí es explícito: es la regla del instituto). Borrar las
  columnas `max_absence_percentage` de las comisiones. Actualizar el seed de demo.
- `ClassSession` gana un **motivo de cancelación** (`CancellationReason`: `HOLIDAY`,
  `STRIKE`, `INSTITUTIONAL_EVENT`, `OTHER`, más un texto libre opcional). El feriado
  cargado en el calendario (`Holiday`) cancela automáticamente las clases planificadas de
  esa fecha. Hoy `ClassSessionStatus` ya tiene `CANCELED`, sin motivo, y la carga de
  asistencia en feriado ya se rechaza (`ClassOnHolidayException`).
- Un domain service `AttendanceRequirement` que calcula:
  - total = clases de la comisión en estado `HELD` hasta hoy (las canceladas no cuentan);
  - requeridas = techo(tasa × total);
  - logradas = presentes + tarde + justificadas;
  - en riesgo de quedar libre si logradas < requeridas.
  
  Todo en enteros. Reemplaza el cálculo por porcentaje con `double` de
  `AttendanceRiskCalculator`. El total ya es hoy el de clases registradas; lo que cambia
  es el redondeo hacia arriba, la exclusión de las canceladas y la tasa por carrera.
- Front: el porcentaje se configura en el alta y la edición de carrera y de curso. El
  docente puede cancelar una clase indicando el motivo. El alumno ve "Llevás 15 de 20
  clases (75%); el mínimo es 70%".

**Tests:** 15,1 → 16 y 15,6 → 16; 20 clases → 14 exactas; 1 clase con asistencia → 100%; feriados y
paros excluidos del total; justificada cuenta como lograda; borde exacto del 70%.

---

## Q10 — Escalado horizontal

**Depende de:** la decisión de [[Épica 19 - Venta multi-instituto]] o la necesidad de una
segunda instancia.

**Qué resuelve:** dos cosas impiden correr dos instancias del backend detrás de un
balanceador:
- `FileStorageService` guarda en el disco local (`UPLOADS_DIR`), así que cada instancia
  vería archivos distintos;
- `LoginRateLimiter` limita en memoria, por instancia. `fix/backend-hardening` (B20)
  arregla la fuga de memoria y la IP detrás de un proxy, pero no la distribución.

ShedLock ya queda resuelto en 18.8.

**Patrón:** **Port/Adapter** para el almacenamiento (`FileStorage` con adaptador local y
adaptador S3-compatible); Bucket4j con backend en Postgres para el rate limit.

**Criterios:** con dos instancias, un archivo subido en una se descarga en la otra, y el
límite de login se respeta sumando las dos.

## Agregado a Q1 — cobro en USD (decisión de Gabriel, 3 de octubre de 2026)

- Las carreras y los cursos con precio en USD se cobran en USD. La tarjeta del alumno hace la conversión a pesos; el sistema nunca convierte.
- Las carreras y los cursos **online** se pagan **solo por medios digitales**, normalmente con tarjeta de crédito.
- Mercado Pago cobra en pesos, así que hace falta una **segunda pasarela** que cobre en USD. El puerto `PaymentGatewayClient` de Q1 elige la pasarela según la moneda del cargo. Cuál pasarela usar queda por investigar y decidir con Gabriel.
- Esto adelanta Q1: su condición "si se suma una segunda pasarela" ya se cumple.
