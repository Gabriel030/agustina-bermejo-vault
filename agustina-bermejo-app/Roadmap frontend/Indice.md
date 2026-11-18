---
proyecto: agustina-bermejo-app
tipo: índice de roadmap
estado: en progreso
---

# Roadmap frontend — Estado de implementación

## Estado por fase

| Épica | Fase | Estado |
|---|---|:---:|
| **Épica 1 — Login y autenticación** | Fase 1 · Fundación técnica y login local | ✅ |
| | Fase 2 · Login con Google (OAuth) | ✅ |
| | Fase 3 · Registro independiente (Registrarse) | ✅ |
| | Fase 4 · Recuperar contraseña | ✅ |
| **Épica 2 — Autoservicio del alumno** | Fase 1 · Núcleo académico (Inicio, Mi carrera, Detalle de materia, Mis cursos) | ✅ |
| | Fase 2 · Seguimiento y perfil (Asistencia, Notas, Mesas) | ✅ |
| | Fase 2 · Opciones del alumno (`/alumno/opciones`) | ⏳ Sigue siendo Placeholder en develop (verificado 4-nov-2026 en la auditoría AL-04); estaba marcada implementada por error. Ver Épica 28 |
| | Fase 3 · Backend — Progreso curricular del alumno | 📋 |
| | Fase 4 · Frontend — Mapa curricular y progreso | 📋 |
| **Épica 3 — Paneles operativos de staff** | Fase 1 · Docente — Tomar asistencia | ✅ |
| | Fase 2 · Preceptor — Mesa de examen | ✅ |
| | Fase 3 · Administrativo — Facturación | ✅ |
| | Fase 4 · Director — Aprobaciones | ✅ |
| | Fase 5 · Docente — Configuración de evaluación y mesas | ✅ |
| **Épica 4 — Oferta académica (aulas, horarios y ciclos)** | Fase 1 · Backend — Aula y horario estructurado | ✅ |
| | Fase 2 · Backend — Ciclo académico y aprobación | ✅ |
| | Fase 3 · Frontend — Bandeja y detalle de oferta | ✅ |
| | Fase 4 · Frontend — Wizard de alta y modificación de ciclo | ✅ |
| **Épica 5 — Integraciones institucionales** | Fase 1 · Avisos del docente (sub-fases 5.0 a 5.5 implementadas; falta 5.6 · Novedades del alumno) | 🔸 |
| | Fase 2 · Notificaciones por WhatsApp | ❌ |
| **Épica 6 — Infraestructura, Docker y CI** | Fase 1 · Dockerizar backend y frontend | ✅ |
| | Fase 2 · CI en GitHub Actions | ✅ |
| **Épica 7 — Autoservicio de alta (registro independiente)** | Fase 1 · Backend — Registro y solicitud de alta | ✅ |
| | Fase 2 · Frontend — Registro, Catálogo, Mis solicitudes, Detalle de solicitud | ✅ |
| | Fase 3 · Frontend — Detalle de carrera/curso + Wizard de inscripción con pago | ✅ |
| **Épica 8 — Gestión financiera avanzada** | Fase 1 · Backend — Modelo de precios, mora y becas (+ toda la Fase 6.x) | ✅ |
| | Fase 2 · Backend — Plan de pagos, cohortes y motor de facturación recurrente | ✅ |
| | Fase 3 · Frontend — Autoservicio de pagos del Alumno + revisión de comprobantes | ✅ |
| | Fase 4 · Frontend — Dashboard financiero del Director | ✅ |
| **Épica 9 — Gestión de personas** | Fase 1 · Mi perfil | ✅ |
| | Fase 2 · Padrón de alumnos y legajo | ✅ |
| | Fase 3 · Alta de alumno (wizard) | ✅ |
| | Fase 4 · Acciones en el legajo (baja, reset contraseña) | ✅ |
| | Fase 5 · Gestión de personal (listado, alta, edición, baja, reset) | ✅ |
| **Épica 10 — Gestión académica** | Fase 0 · Frontend — Dashboard de gestión académica (KPIs + eventos) | ❌ |
| | Fase 1 · Backend — Dominio y gaps (campos nuevos en Subject/Program/Course/ProgramSubject) | ✅ |
| | Fase 2 · Frontend — Banco de materias | ✅ |
| | Fase 3 · Frontend — Gestión de carreras | ✅ |
| | Fase 4 · Frontend — Oferta académica (publicación) | ✅ |
| | Fase 5 · Frontend — Gestión de cursos | ✅ |
| | Fase 6 · Frontend — Cohortes de ingreso | ✅ |
| | Fase 7 · Backend+Frontend — Co-requisitos en el plan de estudios | ✅ |
| **Épica 11 — Ausentismo del docente** | Sin spec todavía | 📋 |
| **Épica 12 — Campañas de cobranza** | Sin spec todavía | 📋 |
| **Épica 13 — Segmentación y campañas** | Sin spec todavía | 📋 |
| **Épica 14 — Equivalencias y reconocimiento de créditos** | Fase 1 · Backend — Modelo y workflow | 📋 |
| | Fase 2 · Frontend admin — Gestión de equivalencias | 📋 |
| | Fase 3 · Frontend alumno — Solicitud de reconocimiento | 📋 |
| **Épica 15 — Analytics académico** | Fase 1 · Backend — Endpoints de analytics (retención, cuellos de botella, egreso) | 📋 |
| | Fase 2 · Frontend director — Dashboard analítico | 📋 |
| **Épica 16 — Features avanzadas diferidas** | Versionado del plan, circuito de egreso, micro-credenciales, CBE, workflow curricular | 📋 |
| **Épica 17 — Observabilidad** | Fase 1 · Instrumentación con Micrometer y Actuator | ✅ |
| | Fase 2 · Publicación a Grafana Cloud | ❌ |
| | Fase 3 · Dashboards y alertas | ❌ |
| | Fase 4 · Stack local Prometheus y Grafana | ✅ |
| | Fase 5 · Logs estructurados JSON con MDC | ✅ |
| | Fase 6 · Sentry para errores | ❌ |
| **Épica 18 — Arquitectura backend** | Fase 1 · Base compartida (Value Objects, excepciones, limpieza, jobs, ArchUnit) | ❌ |
| | Fase 2 · Dominio rico (por módulo, después de la Fase 3) | ❌ |
| | Fase 3 · Modularización con Spring Modulith (back + front, olas paralelizables) | ❌ |
| | Fase 4 · Programa y Curso | ❌ |
| | Fase 5 · Calidad transversal (10 paquetes independientes) | ❌ |
| **Épica 19 — Venta multi-instituto** | Decisión de tenancy, Docker, aprovisionamiento, backups, módulos activables | 📋 |
| **Épica 20 — Factura electrónica AFIP** | Plan + 4 fases: modelo fiscal y configuración, puerto AFIP (WSAA/WSFEv1), emisión al cobrar y notas de crédito, front y PDF con CAE y QR | ❌ |
| **Épica 21 — Certificados de egreso** | Plan + 7 fases: certificado PDF con QR para todas las carreras y cursos, página pública de verificación, revocación, "Mis certificados" | ❌ |
| **Épica 22 — Transacciones en especialistas** | Plan + 15 fases: sacar `@Transactional` de 131 casos de uso (R10 de 146 líneas a cero) sin perder atomicidad | ❌ |
| **Épica 23 — Certificado de alumno regular** | Investigación + plan + 7 fases: regla de regularidad, control de deuda según modo de billing (FULL/OFF/MIRROR), excepción por organismo, vigencia, descarga y verificación | ❌ |
| **Épica 24 — Resiliencia, errores y seguridad** | Línea base + plan de 8 fases (24.0 a 24.7): contrato de errores y reintentos, cliente HTTP del front, protección contra sobrecarga, auditoría endpoint por endpoint, pentest | ❌ |
| **Épica 26 — Revisión visual y sistema de diseño** | Reemplazo de Vidrio Líquido 2.0 por un sistema plano (dirección B elegida); fases 26.A a 26.E. Borrador, sin aprobar | ❌ |
| **Épica 27 — Auditoría de pantallas (descubrimiento)** | Plantilla de auditoría (ángulos A backend y B producto), inventario de pantallas por rol y 9 lotes. Solo lectura. Borrador, sin aprobar | ❌ |
| **Épica 28 — Mejoras de flujos (implementación de hallazgos)** | Backlog consolidado de las 10 auditorías del 4-nov (quick wins, inicios por rol, asignaciones, nuevo ciclo, cuenta y accesos, marca y módulos, modalidad) y orden por olas. Borrador, sin aprobar | ❌ |

**Leyenda:** ✅ implementado · 🔸 parcial · ❌ pendiente · 📋 sin spec (a definir)

---

## Próximas fases con spec lista para implementar

En orden de prioridad sugerido:

1. ~~**Épica 8 Fase 3**~~ ✅ — [PR #82](https://github.com/Gabriel030/agustina-bermejo-app/pull/82)
2. ~~**Épica 8 Fase 4**~~ ✅ — [PR #83](https://github.com/Gabriel030/agustina-bermejo-app/pull/83)
3. **Épica 3 Fase 3** — Administrativo, Facturación. Spec reescrita (2026-09-10) contra el modelo billing/ actual. Lista para implementar. Gap identificado: `PaymentReceiptResponse` no incluye datos del alumno — decidir en implementación si enriquecer el DTO o hacer fetch adicional.
4. ~~**Épica 4** (toda)~~ ✅ — [PR #85](https://github.com/Gabriel030/agustina-bermejo-app/pull/85)

---

## Orden de dependencias entre épicas

```
Épica 1 (Login y autenticación) — completa
        │
        ├──► Épica 2 (Autoservicio del alumno) — completa
        │
        ├──► Épica 3 (Paneles operativos de staff) — 4/5 fases listas, falta Fase 3
        │
        └──► Épica 4 (Oferta académica) — completa ([PR #85](https://github.com/Gabriel030/agustina-bermejo-app/pull/85))

Épica 7 (Autoservicio de alta) — completa
        └──► Épica 8 Fase 3 (Alumno, pagos y comprobantes) ──► Épica 8 Fase 4 (Dashboard Director)

Épica 9 (Gestión de personas) — completa
        └──► Épica 10 (Gestión académica) — en curso
                    ├──► Épica 11 (Ausentismo del docente) — sin spec
                    ├──► Épica 14 (Equivalencias) — sin spec
                    └──► Épica 15 (Analytics académico) — sin spec
                                (también depende de Épica 2 Fases 3-4)

Épica 16 (Features avanzadas diferidas) — backlog diferido, sin dependencia activa

Épica 5 (Integraciones) — sin spec activa
Épica 6 (Infraestructura) — completa
Épica 12 (Campañas de cobranza) — sin spec
Épica 13 (Segmentación y campañas) — sin spec
```

---

## Specs por épica

### [[Épica 1 - Login y autenticación]]
1. [[Spec - Fundación técnica y login local]] ✅
2. [[Spec - Login con Google (OAuth)]] ✅
3. Registro (Registrarse.jsx, integrado en Épica 7 Fase 1) ✅
4. [[Spec funcional - Recuperar contraseña]] / [[Spec técnica - Recuperar contraseña]] ✅

### [[Épica 2 - Autoservicio del alumno]]
1. [[Spec - Núcleo académico del alumno]] ✅
2. [[Spec - Seguimiento y perfil del alumno]] ✅

### [[Épica 3 - Paneles operativos de staff]]
1. [[Spec - Docente, tomar asistencia]] ✅
2. [[Spec - Preceptor, mesa de examen]] ✅
3. [[Spec - Administrativo, facturación]] ✅ — ([PR #74](https://github.com/Gabriel030/agustina-bermejo-app/pull/74))
4. [[Spec - Director, aprobaciones]] ✅
5. [[Spec - Docente, configuración de evaluación y mesas]] ✅

### [[Épica 4 - Oferta académica (aulas, horarios y ciclos)]]
1. [[Spec - Backend, aula y horario estructurado]] ✅ — ([PR #85](https://github.com/Gabriel030/agustina-bermejo-app/pull/85))
2. [[Spec - Backend, ciclo académico y aprobación]] ✅ — ([PR #85](https://github.com/Gabriel030/agustina-bermejo-app/pull/85))
3. [[Spec - Frontend, bandeja y detalle de oferta]] ✅ — ([PR #85](https://github.com/Gabriel030/agustina-bermejo-app/pull/85))
4. [[Spec - Frontend, wizard de alta y modificación de ciclo]] ✅ — ([PR #85](https://github.com/Gabriel030/agustina-bermejo-app/pull/85))

### [[Épica 5 - Integraciones institucionales nuevas]]
1. [[Plan de implementación - Avisos del docente]] ❌ — 7 fases. Reemplaza a [[Spec - Avisos del docente]], obsoleta. Mockup: [[Docente · Avisos]]
2. [[Spec - Notificaciones por WhatsApp]] ❌ — bloqueada por decisiones de negocio (proveedor, costo)

### [[Épica 6 - Infraestructura, Docker y CI]]
> ⚠️ **Discrepancia con el código (2026-09-23).** La Fase 1 figura como ✅ pero no existe ningún `Dockerfile` en el working tree ni en `origin/develop` ni en `origin/master`, y `docker-compose.yml` sigue teniendo solo Postgres. La propia spec dice "Solo diseño, todavía no implementado". La Fase 2 (CI) sí está bien: `.github/workflows/ci.yml` existe. Corregir el estado o implementar la fase.
1. [[Spec - Dockerizar backend y frontend]] ✅
2. [[Spec - CI en GitHub Actions]] ✅

### [[Épica 7 - Autoservicio de alta (registro independiente)]]
1. [[Spec técnica - Backend, registro independiente y solicitud de alta]] ✅
2. [[Spec técnica - Frontend, registro y catálogo de autoservicio]] ✅
3. [[Spec técnica - Detalle de carrera-curso e inscripción con pago]] ✅
4. [[Fase 7.4 - Frontend, catálogo mejorado y reuniones informativas]] ❌

### [[Épica 8 - Gestión financiera avanzada (precios, mora y dashboard del Director)]]
> ℹ️ Las Fases 1 y 2 de backend se implementaron como parte de la [[Fase 6 - Facturación y cobranzas]] del roadmap backend.

1. [[Spec funcional - Backend, modelo de precios, mora y becas]] ✅ — ([PR #25](https://github.com/Gabriel030/agustina-bermejo-app/pull/25) + Fases 6.0–6.7)
2. [[Spec funcional - Plan de pagos, cohortes y motor de facturación recurrente]] ✅ — ([PR #27](https://github.com/Gabriel030/agustina-bermejo-app/pull/27))
3. [[Spec funcional - Autoservicio de pagos del Alumno y revisión de comprobantes]] ❌
4. [[Spec funcional - Dashboard financiero del Director]] ❌

### [[Épica 9 - Gestión de personas]]
1. [[Spec - Mi perfil]] ✅ — ([PR #51](https://github.com/Gabriel030/agustina-bermejo-app/pull/51))
2. [[Spec - Padrón de alumnos]] ✅ — ([PR #52](https://github.com/Gabriel030/agustina-bermejo-app/pull/52))
3. [[Spec - Alta de alumno]] ✅ — ([PRs #54](https://github.com/Gabriel030/agustina-bermejo-app/pull/54)–[#56](https://github.com/Gabriel030/agustina-bermejo-app/pull/56))
4. [[Spec - Acciones en el legajo]] ✅ — ([PR #57](https://github.com/Gabriel030/agustina-bermejo-app/pull/57))
5. [[Spec - Gestión de personal]] ✅ — ([PRs #59](https://github.com/Gabriel030/agustina-bermejo-app/pull/59)–[#60](https://github.com/Gabriel030/agustina-bermejo-app/pull/60))

### [[Épica 10 - Gestión académica]]
1. [[Fase 10.1 - Backend, dominio y gaps]] ✅ — ([PR #96](https://github.com/Gabriel030/agustina-bermejo-app/pull/96))
2. [[Fase 10.2 - Frontend, banco de materias]] ✅ — ([PR #97](https://github.com/Gabriel030/agustina-bermejo-app/pull/97))
3. [[Fase 10.3 - Frontend, gestión de carreras]] ✅ — ([PR #98](https://github.com/Gabriel030/agustina-bermejo-app/pull/98))
4. [[Fase 10.4 - Frontend, oferta académica]] ✅ — ([PR #101](https://github.com/Gabriel030/agustina-bermejo-app/pull/101))
5. [[Fase 10.5 - Frontend, gestión de cursos]] ✅ — ([PR #103](https://github.com/Gabriel030/agustina-bermejo-app/pull/103))
6. [[Fase 10.6 - Frontend, cohortes de ingreso]] ✅ — ([PR #104](https://github.com/Gabriel030/agustina-bermejo-app/pull/104))
7. [[Fase 10.7 - Backend+Frontend, co-requisitos]] ❌ — spec lista

### [[Épica 11 - Ausentismo del docente]]
> 📋 A definir — depende de [[Épica 10 - Gestión académica]].

### Épica 12 — Campañas de cobranza
> 📋 A definir — separada de Fase 6.x, flujo propio de gestión de cobranza.

### [[Épica 13 - Segmentación y campañas]]
> 📋 A definir — convertir segmentos de Reportes en campañas de contacto.

### [[Épica 14 - Equivalencias y reconocimiento de créditos]]
> 📋 Equivalencias entre materias: tabla de reglas preconfiguradas + workflow de solicitud/aprobación + autoservicio del alumno. Depende de [[Épica 10 - Gestión académica]].

### [[Épica 15 - Analytics académico]]
> 📋 Dashboard analítico para el Director: tasa de retención por cohorte, cuellos de botella curriculares, proyecciones de egreso. Depende de [[Épica 10 - Gestión académica]] y [[Épica 2 - Autoservicio del alumno]] Fases 3-4.

### [[Épica 16 - Features avanzadas diferidas]]
> 📋 Backlog diferido: versionado del plan de estudios (catalog year), circuito de egreso y titulación, micro-credenciales/badges, educación por competencias (CBE), workflow de cambios curriculares. Sin fecha — se activan cuando haya demanda concreta.

### [[Épica 17 - Observabilidad]]
> Transversal, no bloquea ninguna épica de producto. La Fase 1 ya dejó el registry de Prometheus y `/actuator/prometheus` scrapeable, pero **nadie guarda todavía las métricas**: si la JVM se reinicia, se pierden. Eso lo resuelven las Fases 2 (cloud) y 4 (local), que son destinos alternativos de la misma instrumentación y no excluyentes entre sí.
1. [[Spec - Instrumentación con Micrometer y Actuator]] ✅ — prerrequisito de todas; midió **~3.700 series** extrapoladas a la app entera (193 sin tráfico), contra las ~2.500 estimadas en diseño: la diferencia es `spring_data_repository_invocations`, que aporta el 43 %. Ver [[QA - Fase 1 - Instrumentación con Micrometer y Actuator]]
2. [[Spec - Publicación a Grafana Cloud]] ❌ — free tier: 10k series, 1 DPM/serie (obliga a scrape de 60s), 14 días, 3 usuarios
3. [[Spec - Dashboards y alertas]] ❌ — dashboards de Salud y Tráfico + 5 alertas; usa `BatchExecutionLog` vía `MeterBinder`
4. [[Spec - Stack local Prometheus y Grafana]] ✅ — histórico largo (**~3,9 GB/año** con las 3.700 series medidas, no los ~2,6 GB estimados) que el free tier borra a los 14 días
5. [[Spec - Logs estructurados JSON con MDC]] ✅ — independiente de las anteriores
6. [[Spec - Sentry para errores]] ❌ — free tier: 5k errores/mes, 1 usuario, 30 días

### [[Épica 18 - Arquitectura backend]]
> Transversal, no cambia comportamiento de negocio. Sale de la revisión de arquitectura del 2026-10-03 ([informe](https://claude.ai/artifact/FLDmMLNzkG5LVPPuMxqN4j)). Arranca después de que mergeen los PRs de QA ronda 3.
1. [[Plan de implementación - Base compartida]] ❌ — 9 sub-fases (18.1 a 18.9): Value Objects de dinero, porcentaje, nota, período y email; jerarquía de excepciones; limpieza de paquetes raíz; ShedLock, logs e índices; reglas de ArchUnit. La 18.6 (notas) está bloqueada por preguntas abiertas
2. [[Plan de implementación - Dominio rico]] ❌ — transiciones de estado en las entidades, `GradingPolicy`, invariantes de `Invoice`; 7 agentes en paralelo, uno por módulo
3. [[Plan de implementación - Modularización]] ❌ — monolito modular completo con Spring Modulith, front por módulo, eventos con registro; 6 olas, hasta 10 agentes en paralelo por ola
4. [[Plan de implementación - Programa y Curso]] ❌ — Strategy para los 14 pares de use cases gemelos
5. [[Plan de implementación - Calidad transversal]] ❌ — 10 paquetes independientes, cada uno con su condición de arranque

### [[Épica 19 - Venta multi-instituto]]
> 📋 Sin spec. Decisión pendiente: una instalación por instituto o servicio multi-tenant. Incluye Docker (no hay `Dockerfile` en develop pese a que la Épica 6 Fase 1 figura ✅), aprovisionamiento, backups aprovisionamiento y backups.

### [[Épica 20 - Factura electrónica AFIP]]
> ❌ Spec escrita (2026-10-03), no implementada: [[Plan de implementación - Factura electrónica AFIP]]. 10 preguntas abiertas (USD, notas de crédito de saldos, instituto exento, entre otras). Depende de `Money` (Épica 18 Fase 1), de billing modular (Fase 3) y de la configuración por instituto (Épica 19).

### [[Épica 21 - Certificados de egreso]]
> ❌ Spec escrita (2026-10-28), no implementada: [[Plan de implementación - Certificados de egreso]]. Preguntas abiertas en el plan (revocación, deuda en cursos, firmante y logo, aviso por mail).

---

### [[Épica 22 - Transacciones en especialistas]]
> ❌ Spec escrita (2026-10-30), no implementada: [[Plan de implementación - Transacciones en especialistas]]. 5 preguntas abiertas. Origen: D4 del ADR 0002.

---

### [[Épica 23 - Certificado de alumno regular]]
> ❌ Spec escrita (2026-10-31), no implementada: [[Plan de implementación - Certificado de alumno regular]] y [[Investigación - Definición de alumno regular]]. 14 preguntas abiertas para Gabriel. Reutiliza el motor de la Épica 21 y depende del modo de billing de la Épica 19.

---

### [[Épica 24 - Resiliencia, errores y seguridad]]
> ❌ Línea base y plan escritos (2-nov-2026), no implementada. 8 decisiones abiertas para Gabriel. Origen: bucle de 481 pedidos `GET /me` del front y pedido de revisar Spring Security, inyección y pentest.


---

### [[Épica 26 - Revisión visual y sistema de diseño]]
> ❌ Borrador sin aprobar (4-nov-2026). Dirección visual B elegida. Las auditorías de funcionalidades viven en su carpeta `Auditoría de funcionalidades`.

---

### [[Épica 27 - Auditoría de pantallas (descubrimiento)]]
> ❌ Borrador sin aprobar (4-nov-2026). 5 pantallas ya auditadas, 61 pendientes en 9 lotes. Alimenta a la [[Épica 28 - Mejoras de flujos (implementación de hallazgos)]].

---

### [[Épica 28 - Mejoras de flujos (implementación de hallazgos)]]
> ❌ Borrador sin aprobar (4-nov-2026). Backlog consolidado y 9 olas; las pantallas nuevas esperan a 26.A. Depende de [[Plan de implementación - Modalidad de cursada]] para el bloque de modalidad.
---

## Deuda técnica

**[[Deuda técnica y gaps de QA]]** — inconsistencias encontradas durante backfill de QA (Karate + Bruno). Revisar antes de construir una feature que dependa de ellas.

---

## Specs de implementación (13-nov)

- [[Importación inicial de datos del instituto - funcional]] y [[Importación inicial de datos del instituto - técnica]] — carga masiva de datos históricos del primer instituto; bloqueante para producción; borrador a la espera de respuestas.

## Specs de implementación (14-nov)

### Funciones que no existen

Funcionalidades que un instituto suele esperar y que hoy no existen (verificadas contra `origin/develop`). Cada nota lleva funcional + técnica, esfuerzo y prioridad. Todo diseño pasa por `ux-advisor` y mockup aprobado antes de codificar.

- [[Spec - Inicio del Director y del personal]] — tablero de tareas del día; M, P1.
- [[Spec - Analítico oficial imprimible]] — historial académico con notas, acta y QR verificable; M-L, P1.
- [[Spec - Calendario académico unificado del alumno]] — clases, feriados, mesas y vencimientos; M, P2.
- [[Spec - Analítica académica y de deserción]] — riesgo, aprobación por materia, cohortes y tiempo a egreso; L, P2.
- [[Spec - Doble factor de autenticación (TOTP)]] — TOTP para Director, Administrativo y dueño; M, P2.
- [[Spec - ABM de aulas con pantalla propia]] — editar, reactivar y listar aulas; S, P2.
- [[Spec - Notificaciones push de la PWA]] — qué hace falta para encender push; M, P3.
- [[Spec - Mensajería docente-alumno]] — hilos por comisión con moderación; L, P3 (diferir).
- [[Spec - Selector de idioma e internacionalización]] — evaluación: no hacer por ahora.

### Pantallas que faltan para funcionalidad ya existente en backend
- [[Specs de implementación (14-nov) - Resumen]] — recuperatorios, cambio de comisión del alumno, certificado de egreso, facturación (apagada), turnos, auditoría general, modificación de comisión aprobada y Opciones.

### Comunicación masiva segmentada y base para WhatsApp
- [[Comunicación masiva - spec funcional]] — proveedores con costos y límites (correo, WhatsApp, SMS), marco legal práctico, recomendación y preguntas P1 a P9.
- [[Comunicación masiva - Plan de implementación]] — spec técnica por fases: 1 puerto de canales y consentimiento, 2 segmentos y plantillas, 3 envío por correo, 4 WhatsApp manual por enlaces, 5 WhatsApp por API (futuro). Primera entrega sin costo = fases 1 a 4.

### Lista de espera de vacantes y asistencia por QR

- [[Gestión de lista de espera de vacantes - funcional]] y [[Gestión de lista de espera de vacantes - técnica]] — pantalla del personal para ver y gestionar la cola de espera (comisiones de materia, módulos y cursos), promoción al ampliar cupo, aviso al alumno promovido, prioridad manual auditada; borrador a la espera de respuestas, no implementar todavía.
- [[Asistencia por token o QR - funcional]] y [[Asistencia por token o QR - técnica]] — el docente proyecta un QR/código rotativo y los alumnos registran su presencia desde el celular; antifraude por capas, offline, privacidad; borrador a la espera de respuestas y de mockup aprobado, no implementar todavía.

## Épica 29 (13-nov)
- [[Épica 29 - Salida a producción y operación real]] — despliegue, backups, legales, importación inicial, huecos de los primeros días, rendimiento, seguridad, PWA y cobros reales.

## Épica 30 (14-nov)
- [[Épica 30 - CSP estricta de estilos]] — sacar `unsafe-inline` de `style-src` con nonce por respuesta; riesgo residual aceptado para el primer despliegue.

## Épicas 31 a 33 — segunda revisión de rendimiento (14-nov, para después del MVP)
- [[Épica 31 - Segunda revisión de llamadas HTTP y tiempos por pantalla]] — peticiones por pantalla, tiempo de cada pantalla, botón y acción, y qué proceso demora.
- [[Épica 32 - Complejidad algorítmica por pantalla (Big O)]] — complejidad por pantalla y caso de uso para detectar algoritmos y búsquedas mal planteados.
- [[Épica 33 - Base de datos: índices, consultas y paralelización]] — índices, menos consultas y consultas paralelas.

