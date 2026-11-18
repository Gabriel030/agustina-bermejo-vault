---
proyecto: agustina-bermejo-app
tipo: spec técnica + UI
épica: 10
fase: 10.2
estado: listo para implementar
mockup: https://claude.ai/artifact/DMy1EAUvbU4WpztWXobVeS
---

# Fase 10.2 — Frontend: Banco de materias

## Depende de

[[Fase 10.1 - Backend, dominio y gaps]] — necesita los endpoints de subjects con el
contrato completo (ver sección "API esperada" abajo). Los campos que Fase 10.1 aún
no tenga deben agregarse antes de implementar esta fase.

Al terminar esta fase: la asignación de materias a carreras y cursos vive en las
Fases 10.3 y 10.5.

---

## Nuevos componentes globales (crear antes de implementar las pantallas)

Crear en `frontend/src/components/`:

| Archivo | Qué es |
|---|---|
| `RadioChips.jsx` | Selector de opción única con chips. Props: `options[]{value,label}`, `value`, `onChange`, `className?` |
| `CheckboxChips.jsx` | Selector múltiple con chips. Props: `options[]{value,label}`, `value: string[]`, `onChange`, `className?` |

Instalar shadcn: `npx shadcn add switch` (para el toggle de promoción directa).

Ver [[Componentes - Vidrio Líquido]] §"Componentes de formulario nuevos" para el
estilo visual exacto de ambos componentes.

---

## Componentes de feature (crear en `features/gestion-academica/components/`)

| Archivo | Qué hace |
|---|---|
| `HorasSemanalesInput.jsx` | Grid 4 columnas: Teóricas / Prácticas / Taller-Lab / Total calculado. Props: `prefix` (para React Hook Form), `control` |
| `HorasTotalesRow.jsx` | Fila "Duración N semanas → Total X hs" con cálculo en tiempo real |
| `UnidadEditor.jsx` | Editor drag & drop de unidades temáticas, cada una con temas propios arrastrables |
| `BiblioEditor.jsx` | Editor de filas de bibliografía (tipo / autores / título / año / editorial) |
| `RecuperatoriosConfig.jsx` | Configurador de política de recuperatorios para parciales y TPs |
| `RegimenEvaluacion.jsx` | Sección completa de régimen: notas, asistencia, TPs, modalidad final, promoción directa |

---

## Pantalla 1: Banco de materias (listado)

**Ruta:** `/admin/gestion-academica` → tab activo "Banco de materias"
**Componente:** `features/gestion-academica/pages/AdministrativoGestionAcademica.jsx`

### Layout

```
PageContainer
  Breadcrumb: Inicio › Gestión académica
  h1: "Gestión académica"

  Tabs variant="segmented"
    Banco de materias (esta fase)  |  Carreras (10.3)  |  Cursos (10.5)  |  Oferta académica (10.4)

  [tab activo: Banco de materias]
    GlassCard
      [barra de acciones — flex, gap-3, flex-wrap]
        Buscador (search input)
          placeholder: "Buscar por nombre o código..."
          estado en URL: ?search=
        Select (estado)
          opciones: "Activos" (default) | "Inactivos" | "Todos"
        Button variant="gradient"
          + Nueva materia → navega a /admin/gestion-academica/materias/nueva

      div.overflow-x-auto
        Table min-w-[640px]
          TableHeader (sticky, uppercase, 10.5px)
            # | Código | Nombre | Hs/sem. | Intentos | Estado | Acciones
          TableBody
            [por cada materia filtrada]
              TableRow clickeable → navega a /admin/gestion-academica/materias/:id
                td — nro de fila (tabular-nums, text-ink-faint)
                td — código (font-heading, text-sm, font-semibold, text-ink-soft, tracking-wide)
                td — nombre (font-medium)
                td — horas semanales (text-right, tabular-nums, text-ink-soft)
                td — límite de intentos (text-right, tabular-nums; "—" text-ink-faint si null)
                td — StatusPill (tone: active→success, inactive→neutral)
                td — acciones (onclick stopPropagation)
                       Button variant="ghost" size="icon-sm" aria-label="Editar"
                         → navega a /admin/gestion-academica/materias/:id
                       Button variant="ghost" size="icon-sm" aria-label="Dar de baja"
                         (solo si ACTIVE) → abre Dialog de confirmación inline
                       Button variant="ghost" size="icon-sm" aria-label="Reactivar"
                         (solo si INACTIVE) → mutación directa sin confirmación

      [si la lista filtrada está vacía — sin resultados de búsqueda]
        EmptyState
          icono: Search
          título: "No encontramos materias"
          descripción: "Probá con otro nombre o código, o cambiá el filtro de estado."

      [si no hay ninguna materia creada]
        EmptyState
          icono: BookOpen
          título: "Todavía no hay materias en el banco."
          Button variant="gradient" "Agregar la primera materia"
            → navega a /admin/gestion-academica/materias/nueva

      TableFooter (texto pequeño)
        izquierda: "N materia(s)"
        derecha: "Hacé clic en una fila para editar"

  [tabs 2-4: placeholder "disponible en Fase 10.X"]
```

### Datos — `useSubjects.js`

```js
// hook de listado
useSubjects({ status: 'ACTIVE'|'INACTIVE'|'ALL', search: string })
  → { data: Subject[], isLoading, isError }

// mutaciones inline de la tabla
useDeactivateSubject()   → mutation, invalida ['subjects']
useReactivateSubject()   → mutation, invalida ['subjects']
```

---

## Pantalla 2: Formulario de materia (alta y edición)

**Ruta alta:** `/admin/gestion-academica/materias/nueva`
**Ruta edición:** `/admin/gestion-academica/materias/:id`
**Componente:** `features/gestion-academica/pages/MateriaForm.jsx`

Usa React Hook Form + Zod para todo el formulario.
En edición, carga con `useSubject(id)` → muestra `Skeleton` mientras carga.

### Layout general

```
PageContainer
  Breadcrumb: ← Banco de materias
  h1: "Nueva materia" (alta) / "Editar: {nombre}" (edición)

  GlassCard (patrón FormSectionCard — divide-y divide-border p-0)
    [Sección 1: Identificación]
    [Sección 2: Programa de la materia]
    [Sección 3: Dictado y evaluación]
    [Footer de acciones]

  [solo en edición — fuera de la GlassCard]
    Sección "Acciones"
      Button variant="destructive" "Dar de baja" → Dialog de confirmación
      (si ya está inactiva) Button variant="outline" "Reactivar" → mutación directa
```

---

### Sección 1: Identificación

```
h3: "Identificación"
p: "Datos básicos para identificar la materia en el sistema."

grid 2 cols (1 col en mobile)
  Input "Código *"
    type=text, maxLength=4, autoUppercase (onChange → toUpperCase)
    placeholder: "CALC"
    EN EDICIÓN: readOnly, className="cursor-default", helper "El código no puede modificarse."
    error 409: "El código ya existe"
    error required: "Requerido. Máximo 4 caracteres."

  Input "Nombre *"
    type=text
    placeholder: "Ej: Cálculo I"
    error 409: "El nombre ya existe"
    error required: "Requerido"

RadioChips "Sistema de calificación"
  opciones: [{ value:'NUMERIC', label:'Numérica (1–10)' }, { value:'PASS_FAIL', label:'Aprobado / Desaprobado' }]
  default: NUMERIC
  onChange → actualiza flag `isNumeric` en el estado del form
    → cuando isNumeric=false, todos los campos de nota numérica del Régimen de
      evaluación (marcados con [NUMERIC_ONLY]) se ocultan con display:none

Textarea "Descripción" (opcional, 3 líneas)
  placeholder: "Descripción breve de la materia..."

HorasSemanalesInput
  — grid de 3 inputs número (Teóricas / Prácticas / Taller-Lab) + badge "Total semanal" calculado
  — Total semanal = teóricas + prácticas + laboratorio, recalcula en tiempo real (watch del form)
  — los 3 inputs son opcionales pero la suma debe ser > 0 (validación de Zod)

HorasTotalesRow
  — Input número "Duración de la cursada" (min=1, max=52) + texto "semanas"
  — texto "Total de horas de la materia: {total semanal × semanas} hs"
  — recalcula en tiempo real (watch del form)

grid 2 cols
  Input "Límite de intentos de final" (opcional)
    type=number, min=1, max=20
    placeholder: "Sin límite si se deja vacío"

  Input "Capacidad predeterminada de comisiones" (opcional)
    type=number, min=1
    placeholder: "Sin límite"
    helper: "Se usa como default al crear una comisión."
```

---

### Sección 2: Programa de la materia

```
h3: "Programa de la materia"
p: "Fundamentación, contenidos por unidades y bibliografía."

Textarea "Fundamentación y objetivos" (opcional, 5 líneas)
  placeholder: "Por qué es importante esta materia y qué aprenderá el alumno..."

label "Contenidos"
  UnidadEditor (ver detalle abajo)

label "Bibliografía"
  BiblioEditor (ver detalle abajo)
```

#### `UnidadEditor` — detalle de comportamiento

Lista de unidades draggables. Cada unidad tiene:
- Handle de drag (grip icon, cursor grab)
- Badge "Unidad N" (se renumera automáticamente al reordenar/agregar/eliminar)
- Input nombre de la unidad
- Botón × para eliminar la unidad (con todos sus temas)
- Lista de temas draggables (dentro de la unidad, drag solo entre temas de la misma unidad)
  - Cada tema tiene:
    - Handle de drag (grip icon)
    - Badge "Tema N" (renumerado por unidad)
    - Input nombre del tema
    - Textarea detalle del tema (opcional)
    - Botón × para eliminar el tema
- Botón "+ Agregar tema" al final de la lista de temas de esa unidad
- Botón "+ Agregar unidad" al final de toda la lista de unidades

**Librería DnD:** usar `@dnd-kit/core` + `@dnd-kit/sortable` (no `react-beautiful-dnd` — incompatible con React 19 strict mode). Instalar si no está.

Estado como array de objetos en React Hook Form:
```js
// en el schema Zod
syllabusUnits: z.array(z.object({
  id: z.string(),  // uuid local para dnd-kit
  name: z.string().min(1),
  topics: z.array(z.object({
    id: z.string(),
    name: z.string().min(1),
    detail: z.string().optional(),
  }))
}))
```

El array se serializa en el JSON del body del request — ver "API esperada".

#### `BiblioEditor` — detalle de comportamiento

Lista de filas de bibliografía. Cada fila tiene:
- Select tipo: `Obligatoria` / `Complementaria` (estilo chip: seleccionado = borde accent)
- Input autores
- Input título
- Input año (4 caracteres)
- Input editorial
- Botón × eliminar

Botón "+ Agregar referencia" al final de la lista.

No hay drag & drop en bibliografía — el orden no importa semánticamente.

---

### Sección 3: Dictado y evaluación

```
h3: "Dictado y evaluación"

CheckboxChips "Modalidad de cursada"
  opciones: Teóricas / Prácticas / Laboratorio / Taller / Virtual
  valores internos: THEORY / PRACTICAL / LAB / WORKSHOP / VIRTUAL
  default: [THEORY, PRACTICAL] seleccionados

RecuperatoriosConfig (ver detalle abajo)

label "Régimen de evaluación"
  RegimenEvaluacion (ver detalle abajo)
```

#### `RecuperatoriosConfig` — detalle de comportamiento

Dos bloques uno debajo del otro: **Parciales** y **Trabajos prácticos**.

Cada bloque contiene:
- Título del bloque (en mayúsculas pequeñas, ink-faint)
- `RadioChips` con las políticas:
  - `PER_INSTANCE` → "1 por parcial" / "1 por TP"
  - `GLOBAL` → "1 global para todos los parciales" / "1 global para todos los TPs"
  - `NONE` → "Sin recuperatorio"
- Input número "Recuperatorios" (hidden si policy=NONE):
  - Si policy=PER_INSTANCE: label "Recuperatorios por parcial" / "por TP"
  - Si policy=GLOBAL: label "Recuperatorios globales de parciales" / "de TPs"
  - min=1, max=5

Props:
```js
// en el schema Zod
partialesRecoveryPolicy: z.enum(['PER_INSTANCE','GLOBAL','NONE']).default('PER_INSTANCE')
partialesRecoveryCount: z.number().int().min(1).optional()
tpRecoveryPolicy: z.enum(['PER_INSTANCE','GLOBAL','NONE']).default('GLOBAL')
tpRecoveryCount: z.number().int().min(1).optional()
```

#### `RegimenEvaluacion` — detalle de comportamiento

Sección con borde propio (border border-border rounded-xl) que contiene filas de campos:

```
[NUMERIC_ONLY] Input número "Nota mínima para aprobar parciales"
  min=1, max=10, default=4, helper "(sobre 10)"
  oculto con display:none cuando gradeSystem=PASS_FAIL

[NUMERIC_ONLY] Input número "Nota mínima del examen final"
  min=1, max=10, default=4
  oculto con display:none cuando gradeSystem=PASS_FAIL

Input número "Asistencia mínima para regularizar"
  min=0, max=100, default=75, suffix="%"

RadioChips "Trabajos prácticos"
  opciones: [{ value:'ALL_MANDATORY', label:'Todos obligatorios' }, { value:'NONE', label:'No aplica' }]
  default: ALL_MANDATORY

RadioChips "Modalidad del examen final"
  opciones:
    { value:'ORAL', label:'Oral' }
    { value:'WRITTEN', label:'Escrito' }
    { value:'ORAL_OR_WRITTEN', label:'Oral o escrito' }
    { value:'NONE', label:'Sin examen final' }
  default: WRITTEN

[ToggleWithBlock] "Habilitar promoción directa"
  helper: "El alumno puede promocionar sin rendir final si cumple los requisitos."
  Cuando activo, revela:
    [NUMERIC_ONLY] Input número "Promedio mínimo de parciales para promocionar"
      min=1, max=10, default=7
      oculto cuando gradeSystem=PASS_FAIL
    Input número "Asistencia mínima para promocionar"
      min=0, max=100, default=80, suffix="%"
```

---

### Footer de acciones

```
div.flex.justify-end.gap-2.px-6.py-4
  Button variant="ghost" "Cancelar" → history.back() o navega al listado
  Button variant="gradient" loading={isPending}
    "Guardar materia" (alta) / "Guardar cambios" (edición)
```

---

### Dialog de confirmación — dar de baja

Abre al hacer clic en "Dar de baja" (ya sea desde la tabla o desde el formulario de edición):

```
Dialog
  DialogTitle: ¿Dar de baja "{nombre}"?
  DialogBody: La materia deja de poder asignarse a comisiones nuevas. Los alumnos
              que ya la tienen en su historial no se ven afectados. Podés
              reactivarla en cualquier momento.
  DialogFooter:
    Button variant="ghost" "Cancelar"
    Button variant="destructive" loading={isPending} "Dar de baja"
```

---

## API esperada del backend

Todos los campos listados como nuevos (marcados con `†`) deben estar en Fase 10.1 o
ser agregados en un gap de backend antes de esta fase.

### `GET /subjects`

Query params: `status=ACTIVE|INACTIVE|ALL` (default=ACTIVE), `search=string`

Response `Subject[]`:
```json
{
  "id": 1,
  "code": "CALC",
  "name": "Cálculo I",
  "weeklyHours": 5,
  "examAttemptLimit": 3,
  "status": "ACTIVE"
}
```

### `GET /subjects/:id`

Response `SubjectDetail` (todo lo anterior más):
```json
{
  "description": "...",
  "gradeSystem": "NUMERIC",
  "weeklyHoursTheory": 3,
  "weeklyHoursPractical": 2,
  "weeklyHoursLab": 0,
  "courseDurationWeeks": 16,
  "defaultSectionCapacity": 30,
  "fundamentals": "...",
  "syllabusUnits": [
    {
      "id": 1,
      "name": "Unidad 1",
      "order": 1,
      "topics": [
        { "id": 1, "name": "Tema 1", "detail": "...", "order": 1 }
      ]
    }
  ],
  "bibliography": [
    { "id": 1, "type": "MANDATORY", "authors": "Mankiw, N. G.", "title": "...", "year": "2020", "publisher": "Cengage" }
  ],
  "teachingModalities": ["THEORY", "PRACTICAL"],
  "partialesRecoveryPolicy": "PER_INSTANCE",
  "partialesRecoveryCount": 1,
  "tpRecoveryPolicy": "GLOBAL",
  "tpRecoveryCount": 1,
  "minGradePartiales": 4,
  "minGradeFinal": 4,
  "minAttendanceRegular": 75,
  "tpRequirement": "ALL_MANDATORY",
  "finalExamModality": "WRITTEN",
  "directPromotionEnabled": false,
  "minGradeDirectPromotion": null,
  "minAttendanceDirectPromotion": null
}
```

Todos los campos con `†` son nuevos respecto del modelo básico de Fase 10.1.

### `POST /subjects` y `PUT /subjects/:id`

Body: mismo shape que la respuesta de `GET /subjects/:id`, sin `id`/`status`.

### `PATCH /subjects/:id/deactivate` y `PATCH /subjects/:id/reactivate`

Sin body. Responde 200 con el subject actualizado.

---

## Archivos a crear / modificar

```
frontend/src/
  components/
    RadioChips.jsx            (nuevo — componente global VL)
    CheckboxChips.jsx         (nuevo — componente global VL)

  features/gestion-academica/
    hooks/
      useSubjects.js          (nuevo)
    pages/
      AdministrativoGestionAcademica.jsx   (nuevo — página principal con tabs)
      MateriaForm.jsx          (nuevo — formulario alta/edición)
    components/
      HorasSemanalesInput.jsx  (nuevo)
      HorasTotalesRow.jsx      (nuevo)
      UnidadEditor.jsx         (nuevo — DnD con @dnd-kit)
      BiblioEditor.jsx         (nuevo)
      RecuperatoriosConfig.jsx (nuevo)
      RegimenEvaluacion.jsx    (nuevo)
```

Modificar:
- `AppRouter.jsx` — agregar las 3 rutas
- Layout de rol ADMINISTRATIVO y DIRECTOR — agregar ítem "Gestión académica" al sidebar

Instalar:
- `npx shadcn add switch` (para ToggleWithBlock en RegimenEvaluacion)
- `npm install @dnd-kit/core @dnd-kit/sortable @dnd-kit/utilities` (para UnidadEditor)

---

## Criterios de aceptación

- Crear materia "CALC / Cálculo I / NUMERIC / 3hs teóricas + 2hs prácticas / 16 semanas" → aparece en tabla con estado Activo y "5 hs/sem".
- Intentar crear otra con código "CALC" → campo Código en rojo, mensaje "El código ya existe".
- En edición, el campo Código aparece como `Input readOnly`, no editable.
- Buscar "calc" → solo aparecen materias que contengan "calc" (case-insensitive) en nombre o código.
- Filtrar por "Inactivos" → tabla vacía (o solo las dadas de baja).
- Dar de baja → Dialog de confirmación → pill cambia a "Inactivo".
- Reactivar → pill cambia a "Activo". Sin confirmación.
- Cambiar sistema de calificación a "Aprobado / Desaprobado" → campos de nota mínima desaparecen del régimen y del bloque de promoción directa.
- Cambiar política de parciales a "Sin recuperatorio" → desaparece el input de cantidad de recuperatorios.
- Activar "Promoción directa" → aparece el bloque con sus condiciones.
- Agregar unidad con 2 temas → reordenar temas por drag → numeración se actualiza al soltar.
- Agregar referencia bibliográfica → guardar → al recargar la edición, aparece.

---

## Verificación

1. `/admin/gestion-academica` → tab "Banco de materias" activo, tabla con listado o EmptyState.
2. Clic "+ Nueva materia" → `MateriaForm` en modo alta, campos vacíos.
3. Completar sección 1: código "TEST", nombre "Materia de prueba", NUMERIC, 2 hs teóricas + 1 práctica, 12 semanas. Verificar que total semanal muestre "3 hs/sem" y total "36 hs".
4. En sección 2: agregar unidad "Unidad 1" con un tema. Guardar.
5. El nuevo ítem aparece en la tabla con 3 hs/sem y estado Activo.
6. Clic en la fila → `MateriaForm` en modo edición, código en readOnly.
7. Cambiar sistema a "Aprobado / Desaprobado" → comprobar que "Nota mínima parciales" y "Nota mínima final" desaparecen.
8. Volver a NUMERIC → vuelven a aparecer.
9. Dar de baja → Dialog → confirmar → desaparece del filtro "Activos". Cambiar filtro a "Inactivos" → aparece.
10. Reactivar → sin Dialog, vuelve a Activos.
