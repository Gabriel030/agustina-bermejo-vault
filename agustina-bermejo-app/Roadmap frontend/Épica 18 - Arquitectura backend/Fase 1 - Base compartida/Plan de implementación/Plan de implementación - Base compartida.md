---
proyecto: agustina-bermejo-app
tipo: plan de implementación
estado: en curso (Motor de facturación v2)
---

# Plan de implementación — Base compartida (Épica 18 Fase 1)

Índice maestro de [[Épica 18 - Arquitectura backend]] Fase 1. La base compartida (`shared/`, Value Objects, excepciones, billing con `Money`, cuotas, matrícula, reloj) está **mergeada**; lo que queda de la fase es el **Motor de facturación v2**, que reemplazó al blindaje 18.13b/18.14/18.15 y a la simulación 18.12b.

## Vigente — Motor de facturación v2

| Documento | Para qué |
|---|---|
| [[Propuesta - Motor de facturación v2]] | Diseño completo y fases V2-00…V2-17 |
| [[Registro de decisiones de facturación]] | Fuente de verdad de las reglas de negocio (D-001…); ninguna decisión vigente se viola |
| [[Arquitectura y patrones - Motor de facturación v2]] | Obligatorio para toda fase V2 |
| [[Estrategia de pruebas - Motor de facturación v2]] | Obligatorio para toda fase V2 |
| [[Fase V2-00 - Registro de decisiones y validaciones de configuración]] | Primera fase (a: calidad, b: validaciones y mora, c: pipeline de 4 etapas) |
| [[Tablero de ejecución]] y [[Protocolo de agentes]] | Estado en vivo y reglas de orquestación |

Fases V2 (estado, dependencias y tokens en el [[Tablero de ejecución]]; cada fase se escribe como documento propio al llegar a ella):

| Fase | Alcance | Depende de |
|---|---|---|
| V2-00a/b/c | Infraestructura de calidad; validaciones de configuración y mora; pipeline de 4 etapas | 18.13a |
| V2-01 | Factura, líneas, estados y cuenta corriente | V2-00 |
| V2-02 | Emisión sobre el modelo nuevo y renombres | V2-01 |
| V2-03 | Imputación, notas y baja | V2-02 |
| V2-04 | Pagos y puerto de pasarelas | V2-03 |
| V2-05 | [[Fase V2-05 - Pasarela multi-proveedor y pago único de cursos]] (rediseñada 12-oct por D-361…D-364; reemplaza "Adaptador Mercado Pago", pausada por D-226): modalidad del curso y factura única (05a), proveedores habilitados con configuración versionada (05b), cuota mostrada y neto (05c), checkout y webhook genéricos (05d), adaptadores Mercado Pago (05e), tarjeta propia (05f) y MODO (05g), mockups y front (05h0–05h2), neto en el tablero (05i) | V2-04a2; 05d V2-04b1, V2-04c1; 05i V2-19a |
| V2-06 | Configuración versionada (Q13–Q25) y precio versionado (`Price`/`PriceVersion`, D-214): V2-06a configuración, V2-06b precio (paralelo a V2-06a), V2-06c circuito de precios | V2-02 |
| V2-07 | [[Fase V2-07 - Descuentos y promociones]]: catálogo, becas, promociones con cupo, una promoción por renglón sobre el precio final (07a, 07b, 07c1, 07c2) | V2-06b1; 07c2 además V2-03b2 |
| V2-08 | [[Fase V2-08 - Pago anual a demanda]]: elegibilidad y presupuesto, pedido del año con aceptación (D-236), pago iniciado y emisión, vencimiento y plan vigente, aviso 24 h, front (08a…08f) | V2-04, V2-07 |
| V2-09 | [[Fase V2-09 - Mora]]: vencimiento, recargo como nota de débito sin tope, anulación por pago tardío, estado de cobranza, baja por mora y bloqueos (09a…09e) | V2-06a2; 09b V2-06b1; 09c V2-03b, V2-04b; 09e V2-03c |
| V2-10 | Planificador como policies | V2-02 |
| V2-11a / V2-11b | [[Fase V2-11 - Pipeline nocturno y emisión mensual]] (28-oct): pipeline nocturno con registro por paso (11a-1…11a-5, pasos que llegan después 11a-6a/b/c), emisión día 1 con reintentos, modo REVIEW, simulación y emisión manual (11b-1…11b-6) y fronts de Corridas | 11a-1…5: nada pendiente (pasos de mora, snapshot y avisos ya existen); 11a-6: V2-09d, V2-09e, V2-08; 11b: V2-10 ✅, V2-06 ✅, 11a-2 |
| V2-12 | Simulación temporal + jqwik | V2-11b |
| V2-13 | Seed demo v2 | V2-11b |
| V2-14/15/16 | Fronts (mockup y `ux-advisor` antes; V2-14: [[Alumno · Cuenta corriente]], aprobado; V2-15: [[Gestión · Cobranza y corridas]] (bandeja de autorizaciones y reembolsos 04c2: [[Director · Autorizaciones y Reembolsos]] y [[Administrativo · Cancelar cuota y notas de crédito]] (en revisión), en revisión) y V2-16: [[Gestión · Configuración y descuentos]], en revisión) | varias |
| V2-17 | Adaptador dLocal (opcional) | V2-04 |
| V2-18 | [[Fase V2-18 - Avisos de cobranza]] (nueva, 10-oct, cuestionario r3, D-333…D-354): mockups (18a, incluye el tablero de V2-19), política versionada "Avisos de cobranza" (18b), puerto de mail simulado y registro de entregas (18c), planificador antes/al vencer/vencida (18d1), resumen de deuda y contenido (18d2), despacho con cupo y prioridad (18e), suspensión, baja y "Para contactar" (18f), fronts (18g1, 18g2) | 18a, 18b: nada (V2-06a ✅); 18d1: V2-09a ✅; 18d2: V2-09b2, V2-09d; 18f: V2-09d, V2-09e, V2-03c1; 18g1: V2-16; 18g2: V2-15 |
| V2-19 | [[Fase V2-19 - Tablero mensual de facturación]] (nueva, 10-oct, D-355…D-358; absorbe la Épica 8 Fase 4): métricas de flujo y metas (19a), foto diaria y stock (19b), corridas y salud (19c), fundación de gráficos Recharts (19d1), página Financiero (19d2), panel de avisos (19e) | 19a: nada; 19b: V2-09d; 19c: V2-11a, V2-11b; 19d1/19d2: V2-18a; 19e: V2-18e |

## Después de la Fase 1

- [[Plan de implementación - Modularización]] (Fase 3, Spring Modulith): sigue a la Fase 1.
- [[Plan de implementación - Dominio rico]] (Fase 2), [[Plan de implementación - Programa y Curso]] (Fase 4) y [[Plan de implementación - Calidad transversal]] (Fase 5): ver [[Épica 18 - Arquitectura backend]].

## Convenciones compartidas

Aplican a todas las fases y **no se repiten en cada documento**.

- **Rama base**: `origin/develop` recién fetcheado. Las ramas de QA ronda 3 (`fix/billing`
  #129, `fix/teaching-evaluation` #130, `fix/graduation-exceptions` #126,
  `fix/academic-structure` #128 y `fix/backend-hardening` #131) ya están mergeadas
  (confirmado por Roadmap el 3 de octubre de 2026, `develop` en `c57e2f0`). Rama propia por
  fase (`refactor/fase-18.N-<nombre>`), PR contra `develop`.
- **Numeración Flyway**: el último en `develop` es V77 (`master` está en V70). No existen
  V71 a V74. El número se toma al abrir el PR (siguiente libre en `develop`, `master` y PRs
  abiertos) y se revalida antes de mergear.
- **Idioma**: identificadores en inglés sin excepción. Texto visible al usuario, en
  castellano. Cero comentarios y cero javadoc en código nuevo.
- **Estructura**: package-by-feature + Use Case (`docs/context/backend.md`). Lo
  compartido vive en `com.red_escuela.backend.shared` y sus subpaquetes (`shared.domain`,
  `shared.exception`, `shared.persistence`, `shared.mail`, `shared.storage`). `shared` no
  importa nada de ninguna feature.
- **Errores**: desde #123, los 400 y 409 devuelven `{ "code": "..." }`
  (`ErrorCodeResponse`), derivado del nombre de la clase de la excepción. Ninguna fase
  cambia esos códigos. Ojo: `docs/context/backend.md` todavía dice que los handlers no
  devuelven body; corregirlo en la Fase 18.2.
- **Builders en entidades**: `@Builder` + `@NoArgsConstructor` + `@AllArgsConstructor`;
  updates parciales con `Optional.ofNullable(...).ifPresent(...)`.
- **Contrato JSON** (decidido el 3 de octubre de 2026):
  - Un monto viaja como objeto `{ "amount": "48000.00", "currency": "ARS" }`. `amount` es
    **string** con 2 decimales, para que JavaScript no lo convierta a float.
  - Un porcentaje viaja como número en puntos, de 0 a 100, en un campo cuyo nombre
    termina en `Percent` (`attendancePercent: 87.5`).
  - Cada fase que cambia un contrato adapta el front en el mismo PR.
- **Redondeo**: `HALF_UP` a 2 decimales al materializar cada línea o ajuste. Un total es la
  suma de líneas ya redondeadas. Vale para plata y para notas.
- **Plata en pantalla**: siempre con 2 decimales (`$ 48.000,00`).
- **Tests**: integración con Testcontainers según `docs/context/testing.md`. Los Value
  Objects llevan tests unitarios puros (sin Spring), como `MonetaryAdjustmentValueTest`.

## Historia

> [!abstract]- Historia: fases mergeadas y reemplazadas (documentos en `Archivo/`)
>
> Las notas de cada fase están en la subcarpeta `Archivo/` de esta carpeta; el diseño reemplazado y la investigación, en `Fase 1 - Base compartida/Archivo/`. Las reglas de negocio de esas fases están en el [[Registro de decisiones de facturación]].
>
> ### Tabla de fases original
>
> | Fase | Qué construye | Documento |
> |---|---|---|
> | 18.1 | Value Objects en `shared/domain`: `Currency`, `Money`, `Percentage`, `MonetaryAdjustment`, `DateRange`, `EmailAddress`, con su persistencia JPA y su serialización JSON. No toca campos existentes | [[Fase 18.1 - Value Objects compartidos]] |
> | 18.2 | Excepciones base en `shared/` (`NotFound`, `Conflict`, `Forbidden`, `BadRequest`), handler que mapea por base y loguea | [[Fase 18.2 - Jerarquía de excepciones]] |
> | 18.3 | Limpieza de los paquetes raíz: borrar lo que no se usa, mover a su feature lo que usa una sola, `shared/` para lo compartido | [[Fase 18.3 - Limpieza de paquetes raíz]] |
> | 18.4 | billing pasa a `Money`, `MonetaryAdjustment` y `Percentage`. Columnas de moneda. Contrato JSON de montos. Front con un único formateador de plata | [[Fase 18.4 - Billing con Money]] |
> | 18.5 | Precios de carreras y cursos a `Money`; porcentajes de asistencia a `Percentage` con contrato `...Percent` de 0 a 100; `Term` con `DateRange` | [[Fase 18.5 - Precios, asistencia y períodos]] |
> | 18.6 | Notas como `Grade` en evaluation, enrollment y correlativas | [[Fase 18.6 - Notas como Grade]] |
> | 18.7 | `EmailAddress` normalizado en identity | [[Fase 18.7 - Email normalizado]] |
> | 18.8 | Logs en billing, jobs y webhook; ShedLock en los jobs; índices faltantes | [[Fase 18.8 - Operación de jobs, logs e índices]] |
> | 18.10 | Job mensual que emite las cuotas de carrera (y de curso, a confirmar). Hoy nadie las emite en producción | [[Fase 18.10 - Emisión mensual de cuotas]] |
> | 18.11 | Matrícula como requisito de inscripción: configuración por carrera (matrícula anual o por cuatrimestre, con o sin bloqueo), emisión antes de la ventana, bloqueo en `enroll` con `{ code }` y habilitación excepcional por director o administrativo | [[Fase 18.11 - Matrícula como requisito de inscripción]] |
> | 18.12a | Reloj inyectable: `java.time.Clock` por constructor (bean con la zona de `app.timezone`) en billing, enrollment, graduation, mesas de examen y jobs; puente estático solo para entidades JPA; regla ArchUnit contra `now()` suelto. Cero cambio de comportamiento | [[Fase 18.12 - Simulación temporal del motor de cuotas]] |
> | 18.12b | Harness de simulación temporal (Testcontainers, `MutableClock`, jobs disparados por su cron real), 16 invariantes y 43 escenarios de cuotas a 2-3 años; perfil Maven `simulation` y job de CI en paralelo. Deja preguntas abiertas para Gabriel (Q1 a Q15) | [[Fase 18.12 - Simulación temporal del motor de cuotas]] |
> | 18.13a | Blindaje: base de políticas (`Policy`/`PolicySet` en `shared.domain.policy`), `ChargeIssuer` como único punto de emisión, matrícula de ingreso y de admisión por el planificador, UPFRONT de carrera (hoy no se emite), cuotas de curso por `CourseChargePlanner`, ArchUnit de emisión | [[Fase 18.13 - Blindaje estructural del motor de facturación]] |
> | 18.13b | Blindaje: máquina de estados de `Invoice` sin setters con historial, congelamiento y coherencia de la configuración del año lectivo (incluye cambios de fechas del `Term`), validación de la política de mora | [[Fase 18.13 - Blindaje estructural del motor de facturación]] |
> | 18.14a | Configuración de facturación versionada: versiones inmutables con vigencia, flujo proponer (administrativo) / aprobar o rechazar (director) / publicar directo, la factura guarda la versión | [[Fase 18.14 - Configuración de facturación versionada]] |
> | 18.14b | Front de la configuración de facturación: pantalla única, bandeja de aprobaciones, historial con diferencias (mockup y `ux-advisor` antes de programar) | [[Fase 18.14 - Configuración de facturación versionada]] |
> | 18.15 | Planificador y gate de matrícula como conjuntos de políticas (sin copias de reglas), máquina de estados del estado de cobranza con historial, tests de propiedad con jqwik | [[Fase 18.15 - Políticas de cargos y estado de cobranza]] |
> | 18.9 | ArchUnit: prohibir montos, porcentajes y notas como primitivos; `shared` sin dependencias a features; línea base congelada para el resto | [[Fase 18.9 - Reglas de arquitectura]] |
> | V2-00 | Motor de facturación v2, primera fase (reemplaza F8 y F9 de 18.13b). Tres entregas: **a** registro de decisiones en el repo (`docs/billing/decision-registry.md`) + `BillingDecisionCoverageTest` + `@Tag("D-xxx")` + jqwik + `NonNegativeMoney` con `CHECK` (V88) + PIT 90 % + ArchUnit V2 + catálogo vivo + `backend.md` por subdominio; **b** coherencia y congelamiento del año lectivo y de la política de mora con `violations[]`, sin baja directa por mora (V89); **c** pipeline de operación de 4 etapas + Outbox (V90). Cumple [[Arquitectura y patrones - Motor de facturación v2]] y [[Estrategia de pruebas - Motor de facturación v2]], obligatorios para toda fase V2 | [[Fase V2-00 - Registro de decisiones y validaciones de configuración]] |
>
> ### Dependencias
>
> Dependencias:
> - 18.1 → 18.4, 18.5, 18.6, 18.7.
> - 18.2 y 18.3 son independientes entre sí y de 18.1.
> - 18.4 → 18.10 (emisión mensual de cuotas, escribe sobre billing ya migrado).
> - 18.10 → 18.11 (matrícula como requisito de inscripción: reusa la emisión de `ENROLLMENT_FEE` de 18.10 y corrige su bloqueo de una sola factura).
> - 18.10 → 18.12a → 18.12b (la simulación necesita el job mensual y el reloj inyectable). 18.12a no depende de 18.11 y puede ir antes; los escenarios de matrícula de 18.12b se escriben contra lo que quede de 18.11. 18.12a usa el marco de ArchUnit de 18.9 para su regla.
> - 18.4 → 18.5 (18.5 reusa el formateador de plata del front que crea 18.4).
> - 18.11, 18.12a y 18.9 → 18.13a → 18.13b → 18.14a → 18.14b; 18.14a → 18.15. 18.13 no espera a 18.12b
>   (sus tests temporales usan `AbstractChargeSequenceTest` y `MutableClock`); si 18.12b se mergea antes,
>   sus escenarios son regresión de 18.13-18.15. Origen: [[Auditoría - Blindaje del motor de facturación]].
> - 18.9 va al final: necesita 18.4 a 18.7 terminadas para que la regla de primitivos no
>   congele una línea base enorme.
> - 18.8 es independiente: `fix/billing` no agregó ShedLock, así que 18.8 crea la tabla.
> - 18.3 va después de 18.2: las dos tocan las excepciones del paquete raíz `exception/`.
> - **Motor de facturación v2** ([[Propuesta - Motor de facturación v2]] §14): 18.13a → V2-00 (a → b → c). V2-00 reemplaza 18.13b; 18.14 y 18.15 quedan reemplazadas por V2-06 y V2-10. Toda fase V2 cumple los dos documentos transversales: [[Arquitectura y patrones - Motor de facturación v2]] y [[Estrategia de pruebas - Motor de facturación v2]].
>
> ### Modelo cross-fase
>
> ## Modelo cross-fase
>
> ```mermaid
> classDiagram
>     class Currency { <<enum>> ARS }
>     class Money { BigDecimal amount; Currency currency; plus(); minus(); times(Percentage) }
>     class Percentage { BigDecimal fraction; ofFraction(); ofPoints(); ratio(); points() }
>     class MonetaryAdjustment { <<sealed>> applyTo(Money) }
>     class Nominal { Money amount }
>     class Proportional { Percentage rate }
>     class DateRange { LocalDate start; LocalDate end; contains() }
>     class EmailAddress { String value }
>     class Grade { BigDecimal value 1..10; meets(); average() }
>     Money --> Currency
>     Money ..> Percentage
>     MonetaryAdjustment <|-- Nominal
>     MonetaryAdjustment <|-- Proportional
>     Nominal --> Money
>     Proportional --> Percentage
> ```
>
> Dónde se usa cada uno al terminar la Fase 1:
>
> | Value Object | Campos que reemplaza | Fase |
> |---|---|---|
> | `Money` | `Invoice.baseAmount`, `Payment.amount`, `CreditNote.amount`, `PaymentAllocation.amountApplied`, `CreditApplication.amountApplied`, `PriceRevision.monthlyAmount`, `InvoiceAdjustment.resolvedBase` | 18.4 |
> | `Money` | `Course.price`, `Program.price`, `Program.enrollmentFeeAmount` | 18.5 |
> | `MonetaryAdjustment` | `MonetaryAdjustmentValue` en `InvoiceAdjustment`, `PromotionBenefit`, `PaymentPlanOption`, `Scholarship` | 18.4 |
> | `Percentage` | `CollectionsPolicy.surchargePercentage` | 18.4 |
> | `Percentage` | `SubjectSection.maxAbsencePercentage`, `CourseSubjectSection.maxAbsencePercentage` y los porcentajes calculados de asistencia | 18.5 |
> | `DateRange` | `Term` (inicio y fin del período, ventana de inscripción) | 18.5 |
> | `Grade` | `GradeItem.score` (y se elimina `maxScore`), `EvaluationScheme.min*Grade`, `*SectionEnrollment.finalScore`, `*Prerequisite.minGrade` | 18.6 |
> | `EmailAddress` | `Person.email` | 18.7 |
>
> ### Decisiones de la ronda de preguntas (3 de octubre de 2026)
>
> Las tres preguntas que bloqueaban fases quedaron resueltas:
>
> 1. **Escala de notas:** siempre de 1 a 10 con hasta 2 decimales (Gabriel). Se elimina
>    `GradeItem.maxScore`. Detalle en [[Fase 18.6 - Notas como Grade]].
> 2. **Pesos de evaluación:** hoy no se usan desde ninguna pantalla y `finalWeight` no lo
>    lee ningún cálculo. Quedan fuera de esta fase. Cuando haga falta un promedio ponderado,
>    se diseña como feature: porcentaje por tipo de instancia en el esquema, que suma 100.
> 3. **`max_absence_percentage`:** no hay producción (Gabriel). Validado en el código: no
>    hay endpoint que lo cargue; las únicas fuentes son los tests (`25.0`) y el seed de demo
>    (`DemoAcademicOfferSeeder:377` y `:479`, `25.0`), todos en puntos. La migración divide
>    por 100 sin riesgo. Ojo: el seed de demo está **sin commitear** en el worktree
>    `priceless-nash-4d951c`; hay que adaptarlo en 18.5 y conviene que entre a un PR.
> 4. **Plata:** hasta 2 decimales (Gabriel). En pantalla se muestran siempre los 2
>    decimales (`$ 48.000,00`), para que los importes se alineen en tablas y coincidan con
>    lo que se factura.
>
> También apareció **B22**: los esquemas creados desde la UI tienen método de cálculo nulo y
> `GradeItemService` devuelve promedio 0, así que el alumno queda libre al cargar todos los
> parciales. Resuelto en `fix/teaching-evaluation` (QA ronda 3), migración V76.
