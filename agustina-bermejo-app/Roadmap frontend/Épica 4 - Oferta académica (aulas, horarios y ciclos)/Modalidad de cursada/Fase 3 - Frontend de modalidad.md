---
proyecto: agustina-bermejo-app
tipo: fase
estado: spec escrita, mockups pendientes
plan: "[[Plan de implementación - Modalidad de cursada]]"
---

# Fase 3 — Frontend de modalidad

## 1. Depende de
[[Fase 1 - Modelo de datos, migración y modalidad obligatoria]] y [[Fase 2 - Reglas de validación en servicio]] (2a para todo; 2b para el pedido de cambio en cursos). **Regla del repo: primero mockups**, aprobados por Gabriel con `ux-advisor` antes de codificar (`docs/context/frontend.md`, skill `vidrio-liquido-mockup`, siempre como Artifact). Los mockups pueden empezar ya, en paralelo a Fase 1-2.

## 2. Mockups necesarios (y sus notas en `Diseño UI - Vidrio Líquido/Pantallas/`)
M1. **Carrera/Curso · selector de modalidad obligatorio** (wizard y "Editar datos"), con aviso "el cambio solo afecta ciclos nuevos".
M2. **Alta de ciclo · Paso 3 — Aula y horario**, nueva versión por modalidad: Presencial (aula + horario por franja), Online (sin aula; campo de enlace opcional), Híbrida (cada franja con selector Presencial/Online; aula solo en presenciales; validación visible "al menos una presencial"). Reemplaza/extiende la nota `Alta de ciclo · Paso 3 — Aula y horario.md`.
M3. **Preceptor · Editar comisión** (ya aprobado parcialmente, nota `Preceptor · Editar comisión.md`): agregar enlace de clase, editor de franjas con tipo, cupo vs aula, y vista de pedido de cambio también para cursos. Decisiones ya tomadas que se respetan: botón Editar oculto para DIRECTOR, chequeo de cupo vs aula en el PUT, `modification-request` para cursos.
M4. **Bandeja/Detalle de ciclo y carrera/curso**: chip de modalidad y estado "incompleta" (Q2); mensaje de error de `CYCLE_HAS_INCOMPLETE_SECTIONS` listando comisiones.
Estados a mockear en cada uno: cargando, error, vacío, validación inline, 390 px y 1440 px, claro/oscuro.

## 3. Flujos y criterios (frontend)
- Al elegir modalidad Online en el paso 3: el campo Aula desaparece; no se muestra advertencia de cupo; "Enlace de clase" opcional con texto de ayuda en `InfoTip`.
- Híbrida: no se puede avanzar con cero franjas presenciales (mensaje del backend `HYBRID_REQUIRES_IN_PERSON_SLOT` mapeado a castellano); cambiar una franja a Online limpia su aula.
- Presencial: cupo > capacidad del aula bloquea en cliente (ya existe en `PreceptorNuevoCiclo.jsx:317-319`) **solo para franjas presenciales**.
- Carrera/curso sin modalidad: no se puede guardar; lista de selección con etiquetas `TEACHING_MODE_LABEL` ya existentes en `lib/catalog.js`.
- Editar comisión: DIRECTOR no ve "Editar"; cursos tienen "Proponer cambio de aula u horario".
- Todo texto visible en castellano; códigos nuevos agregados a los mapas de errores (el de `PreceptorNuevoCiclo.jsx:60` es la referencia).
- Aceptación visual: usa los componentes listados abajo; sin comentarios en el código; tests Vitest por pantalla.

## 4. Patrón de diseño
- **Composición con render condicional por modalidad**: un componente `SlotEditor` recibe `mode` y delega a `InPersonSlotRow` / `OnlineSlotRow` / (híbrida elige por franja); evita ifs de modalidad regados por tres pantallas. Es el equivalente en front del Strategy de la Fase 2.
- Hook `useTeachingModeRules(mode)` que devuelve `{ requiresClassroom(slot), allowsMeetingUrl, requiresInPersonSlot }` — única fuente de verdad en el cliente, espejo de la política del backend (el servidor sigue siendo la autoridad).

## 5. Componentes a usar (contra `docs/context/components.md`)
`PageContainer`, `GlassCard`, `Select`/`RadioGroup` (modalidad), `Input` (enlace), `StatusPill` (chip de modalidad y "incompleta"), `Dialog`, `InfoTip`, `Stepper`, `Skeleton`, `EmptyState`, `toast`, `AmountDiffTable` generalizada (confirmación Hoy/Nuevo/Diferencia, regla "pantallas de cambio"). Componente nuevo: `SlotEditor` (día + horas + tipo + aula condicional); justificación: ninguno cubre franja con tipo condicional.

## 6. Archivos a tocar (verificados con grep)
`features/academic-structure/pages/`: `CarreraWizard.jsx`, `CursoWizard.jsx`, `CarreraEditarDatos.jsx`, `CursoEditarDatos.jsx`, `CarreraDetalle.jsx`, `CursoDetalle.jsx`, `PreceptorNuevoCiclo.jsx` (paso 3, slots en `:326`), `PreceptorDetalleCarrera.jsx`, `PreceptorDetalleCurso.jsx`, pantalla de edición de comisión (nueva, por mockup M3); `features/workspace/pages/StaffSectionRoster.jsx` (muestra aula); tests `.test.jsx` correspondientes; `lib/catalog.js` (etiquetas de franja).

## 7. Tests
Vitest (workers=2): `PreceptorNuevoCiclo` — por modalidad, qué campos se renderizan y el payload exacto enviado (online no manda `classroomId`; híbrida manda `delivery` por franja); mapeo de cada código de error a su mensaje; DIRECTOR sin botón Editar; formularios de carrera/curso con modalidad obligatoria. Playwright e2e: solo local (un flujo: crear ciclo online y aprobarlo).

## 8. Verificación
`npm run lint`, `npm run build`, Vitest focalizado; revisión visual en 390 y 1440 px, ambos temas.

## 9. Corte de PRs
3a formularios carrera/curso (+M1, ~40k); 3b paso 3 del wizard (+M2, ~70k); 3c editar comisión y bandeja (+M3/M4, ~90k, partible por vista).

Preguntas abiertas: Q1 (copy cuando falta enlace), Q2 (estado "incompleta"), Q7.
