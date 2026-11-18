---
proyecto: agustina-bermejo-app
tipo: índice de roadmap
estado: implementado
---

# Roadmap backend

Roadmap de implementación del backend, organizado en las 4 fases del [plan de
fases de la spec funcional](https://docs.google.com/document/d/10PnhREbZvgq3ptXgaq5H1uyh6W19qp51v1Odrl8_hPY/edit?tab=t.0#heading=h.tx07vf15xg64)
(sección 8). **Las 4 fases están implementadas** — a diferencia del
`Indice.md` de `Roadmap frontend` (que es diseño, nada implementado
todavía), este roadmap documenta trabajo ya hecho: sirve como referencia de
qué existe y por qué se diseñó así, no como lista de tareas pendientes.

Para el estado de cobertura de QA (Karate/Bruno) de cada fase — que sí puede
estar parcial aunque el backend esté implementado — ver la sección "Estado
de QA (backfill)" al principio de cada spec, y
[[Deuda técnica y gaps de QA]] (vive en `Roadmap frontend/`, es transversal
a los dos roadmaps) para las inconsistencias/limitaciones reales
encontradas durante ese backfill.

## Fases

### Fase 1 — Identidad, autenticación y roles
**Implementada** (rama `refactor/domain-model-decisions`).
1. [[Spec - JWT y login]] — JWT, roles reales (`Role`, many-to-many con
   `Person`), `@PreAuthorize` por rol, refresh/logout, reset de password.

### [[Fase 2 - Núcleo académico y gestión de personas]]
**Implementada.** Partida en 3 specs por tamaño, en orden de dependencia:
1. [[Spec - Gestión de personas]] — alta/baja de alumno, alta de personal,
   edición de datos propios. [PR #4](https://github.com/Gabriel030/agustina-bermejo-app/pull/4).
2. [[Spec - Estructura académica]] — carreras, cursos, materias,
   correlatividades, créditos, grupos electivos, comisiones. [PR #5](https://github.com/Gabriel030/agustina-bermejo-app/pull/5).
3. [[Spec - Inscripciones académicas]] — matriculación, inscripción a
   comisión con cupo/ventana/lista de espera, progreso/egreso. [PR #7](https://github.com/Gabriel030/agustina-bermejo-app/pull/7).

### [[Fase 3 - Evaluación y asistencia]]
**Implementada.** Única fase con spec funcional y técnica separadas:
1. [[Spec funcional - Evaluación y asistencia]]
2. [[Spec técnica - Evaluación y asistencia]] — `Attendance`,
   `ExamBoard`/`ExamBoardRegistration`, recálculo automático de
   status/finalScore, `EvaluationScheme`.

### [[Fase 4 - Procesos administrativos y financieros]]
**Implementada.**
1. [[Spec - Procesos administrativos y financieros]] — constancias en PDF,
   egreso con aprobación del Director, excepciones del Director. **La
   porción de facturación de esta spec (`Invoice`/`Payment`/`PaymentStanding`)
   fue reemplazada por completo por la Fase 6** — no usar `Invoice`/`Payment`
   como referencia, están eliminados.

### [[Fase 6 - Facturación y cobranzas]]
**Para implementar.** Reemplaza por completo la facturación de la Fase 4
(confirmado con el dueño del producto: lo viejo no se usaba y no estaba bien
diseñado para lo que hace falta) **y también la Fase 1 de [[Épica 8 -
Gestión financiera avanzada (precios, mora y dashboard del Director)]]**
(roadmap frontend), ya mergeada sobre ese mismo `Invoice` viejo — confirmado
obsoleta el 2026-09-03, ver esa épica y [[Fase 6.0 - Baja del sistema
viejo]] para el detalle de la reconciliación.

**Empezar por [[Plan de implementación - Facturación y cobranzas]]** —
índice de las 12 fases ejecutables (`Fase 6.0` a `Fase 6.11`), cada una
autocontenida. [[Spec funcional - Facturación y cobranzas]] y [[Spec técnica
- Facturación y cobranzas]] siguen siendo la referencia de diseño/porqué,
pero un agente que va a implementar una fase puntual debe leer solo su
documento de fase, no las specs completas (`Installment` fue renombrado a
`Invoice` durante el diseño — ver spec técnica, decisión 65).

### Fase 5 — Hardening y despliegue
**Parcialmente implementada** — la porción de hardening de auth/permisos ya
está resuelta; la porción de despliegue (Docker del backend, CI) es
independiente y se trackea aparte en `Roadmap frontend` → [[Épica 6 -
Infraestructura, Docker y CI]].
1. **Hardening de auth y permisos** — implementado, [PR #10](https://github.com/Gabriel030/agustina-bermejo-app/pull/10).
   Política mínima de contraseña (RF-AUTH-05, `AuthService.validarPoliticaDePassword`,
   configurable por `auth.password.*`), CORS configurable (`app.cors.allowed-origins`),
   rate limiting en memoria con Bucket4j sobre `/auth/login` y
   `/auth/forgot-password` (`LoginRateLimiter`), headers de seguridad (HSTS
   explícito; `nosniff`/`X-Frame-Options` ya son default de Spring Security 6),
   logging centralizado (`logback-spring.xml`, perfil `test` silenciado), y fix
   de la matriz de permisos: RF-DI-04 (el Director ahora da de alta
   `ADMINISTRATIVO`, reparto exacto con RF-AD-05 vía `StaffService.
   ROLES_QUE_PUEDE_CREAR`) y acceso de lectura del Director a legajos de
   alumno (`StudentController.listar`/`verLegajo`).
2. **Despliegue** — no implementado acá, ver [[Épica 6 - Infraestructura,
   Docker y CI]] en `Roadmap frontend`.

## Qué sigue después de este roadmap

El trabajo de producto que sigue a este backend ya implementado vive en el
`Indice.md` de `Roadmap frontend` (las 8 Épicas de pantallas) y, para la
deuda encontrada en el backfill de QA de este roadmap backend, en
[[Deuda técnica y gaps de QA]].
