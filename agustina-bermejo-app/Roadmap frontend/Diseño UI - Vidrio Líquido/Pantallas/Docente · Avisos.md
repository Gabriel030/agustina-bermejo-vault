---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Docente
rol: Docente
archivo original: Docente · Avisos.html
artifact: https://claude.ai/artifact/V4LwTvqrxWECrENQtRUA7x
diseño: Vidrio Líquido 2.0
estado: mockup en revisión
---

# Docente · Avisos

Pestaña **Avisos** del detalle de comisión (`/docente/mis-comisiones/:sectionId?tab=avisos`).
El Docente publica avisos dirigidos a un subconjunto de los alumnos de una comisión suya;
el Alumno los ve en el feed **Novedades** de su Inicio. Cubre la [[Spec - Avisos del docente]]
(Épica 5 Fase 1), con un alcance bastante mayor que el de la spec original.

El Artifact trae **cinco pantallas** conmutables desde la barra gris de arriba (que es
andamiaje del mockup, no producto) y un switcher de estados: Con datos / Vacío / Cargando / Error.

## Alcance que se agregó sobre la spec original

La spec de Obsidian describía un aviso por comisión, a todos, sin caducidad definida.
Lo que quedó diseñado es bastante más:

1. **Segmentación de destinatarios** por desempeño, con parámetros por instancia.
2. **Envío programado**, con el grupo resuelto en el momento del envío.
3. **Categoría** del aviso + marca de **urgente** (separadas a propósito: una es tema, la otra prioridad).
4. **Caducidad opcional** ("¿hasta cuándo se muestra?").
5. Cobertura de los **dos tipos de comisión** (materia de carrera y curso suelto).

## Decisiones de producto tomadas con el usuario

| # | Decisión | Estado |
|---|---|---|
| 1 | Arquitectura híbrida: `Announcement` propia **y** evento al dispatcher de `notification/` | cerrada |
| 2 | Un aviso pertenece a **una comisión** puntual | cerrada |
| 3 | Fecha de caducidad **opcional** (vacío = no caduca) | cerrada |
| 4 | Cubre los **dos** tipos de comisión, vía `/me/teaching-sections` | cerrada |
| 5 | La campanita recibe un **puntero**, no una copia del aviso | cerrada |
| 6 | Editar un aviso **ya enviado** siempre re-notifica | cerrada |
| 7 | El segmento se **congela en el momento del envío** | cerrada |
| 8 | Editar un aviso **programado** NO re-notifica y permite cambiar destinatarios | cerrada |
| 9 | **Urgente va separado de la categoría** — una es tema, la otra prioridad. Permite «recordatorio urgente» | cerrada |
| 10 | **Urgente solo destaca, no reordena.** Novedades mantiene el orden cronológico | cerrada |
| 11 | **Envío programado**, con job de grano fino. Editar un programado no re-notifica | cerrada |
| 12 | **Categorías**: Evaluación · Recordatorio · Material de estudio · Organización de la cursada · Administrativo | cerrada |

## Destinatarios — segmentos disponibles

Los segmentos salen de datos que **ya existen** en el backend (verificado contra `origin/develop`).

| Grupo | Segmento | Se calcula con |
|---|---|---|
| — | Toda la comisión | enrollments activos |
| Estado de cursada | Tienen que rendir el final | `EnrollmentStatus.REGULAR` |
| | Promocionaron | `APPROVED` + `FinalGradeType.PROMOTION` |
| | Ya aprobaron la materia | `APPROVED` |
| | Desaprobaron la cursada | `FAILED` |
| Parciales | Desaprobaron / Aprobaron / Sin nota en… | `GradeItem type=EXAM` + `sequenceNumber` vs `minApprovalGrade` |
| Trabajos prácticos | Desaprobaron / No entregaron / Aprobaron… | `GradeItem type=TP` (score `null` = no entregado) |
| El final | Aprobaron / Desaprobaron el final… | `GradeItem type=FINAL` + `sequenceNumber` (llamado) |
| Asistencia | Con N o más inasistencias… | `Attendance` + `ClassSession` |

**`Tienen que rendir el final` es `status = REGULAR` y nada más.** Verificado:
`GradeItemService.java:263` devuelve `APPROVED + FINAL_EXAM` para quien **ya rindió y aprobó**,
y `ExamBoardRegistrationService.java:58` exige `status == REGULAR` para anotarse a una mesa.
Incluir a los `APPROVED/FINAL_EXAM` sería mandarle "acordate de rendir" a gente que ya aprobó.

### Combinaciones, sin lógica booleana
Las combinaciones que pidió el usuario ("el primero **y** el segundo", "el primero **o** el
segundo") no son AND entre condiciones distintas: son **un predicado con multi-select y un
cuantificador**. Por eso la UI es `[verbo] [alguno|todos] de: (chips de instancias)` y no hay
nada que anidar. Los chips salen del `EvaluationScheme` **de esa comisión**, así que una
comisión con 10 parciales muestra 10 chips.

**Límite de v1: un solo predicado por aviso.** No se puede cruzar "desaprobó el 1° parcial
Y tiene más de 5 inasistencias".

## Componentes a usar

Contra [docs/context/components.md](../../../../proyectos/agustina-bermejo-app/docs/context/components.md) de `develop`. **Ningún componente nuevo.**

| Bloque | Componente |
|---|---|
| Superficie de cada bloque | `GlassCard` |
| Pestañas Evaluación / Avisos | `Tabs` con `TabsList variant="segmented"` |
| Tabla de avisos | `Table` dentro de `GlassCard`, envuelta en `overflow-x-auto` con `min-w-[720px]` |
| Estado y audiencia en la tabla | `StatusPill` (`accent` / `success` / `neutral` / `danger` para urgente) |
| Alta y edición | `Dialog` `max-w-lg` con `DialogFooter` — patrón de `AltaPersonalModal` |
| Selector de segmento y cuantificador | `Select` con `<optgroup>` |
| Chips de instancias y de caducidad | `Button` con `variant={activo ? 'gradient' : 'outline'}` — patrón de `DocenteTomarAsistencia.jsx:790` |
| Investigar destinatarios | `Dialog` con `Table` del padrón |
| Acciones de fila | `Button variant="outline" size="sm"` (Editar) y `variant="destructive" size="sm"` (Eliminar) |
| Nota dentro de una fila expandida | `nota-fila` (sin relleno, regla lateral) — **no** `banner`, que apila fondos. Ver la regla de capas en [[Componentes - Vidrio Líquido]] |
| Marca de urgente | `StatusPill tone="danger"`, **dentro** del flujo del título |
| Momento de envío | chips `Ahora` / `Programar…` + `Input type="date"` + `Input type="time"` |
| Confirmaciones | `Dialog` chico, foco en la salida segura |
| Feedback | `toast` de sonner |
| Carga / vacío | `Skeleton`, `EmptyState` |
| Entrada escalonada | `Stagger` |
| Migas | `Breadcrumb` (3 niveles: Mis comisiones › Comisión › Avisos) |

## Revisión ux-advisor

Tres pasadas. Lo incorporado:

- **Ítem compacto**: el docente escribió los avisos, no necesita releer el cuerpo en la lista.
  Derivó primero en fila de una línea y después, a pedido del usuario, en tabla por columnas.
- **Vocabulario unificado** en un solo verbo ("se muestra"), en lugar de ocho formas distintas.
- **Formato por distancia, no color**, para la caducidad: `hasta hoy` / `hasta mañana` /
  `hasta el viernes`. Nada de `tone="warning"` para el comportamiento correcto del sistema.
- **La campanita recibe un puntero**, no una copia: campanita = bandeja de eventos personales,
  Novedades = tablón del grupo.
- **El hint de privacidad** bajo el mensaje cuando hay subconjunto: el docente va a escribir
  "Chicos que no entregaron los TPs:" por hábito de la herramienta vieja, y eso daña.
- **El toast dice la exclusión** ("lo ven 5 de los 23"), porque el docente se olvida de quiénes
  NO lo recibieron y después dice en clase "como avisé por el sistema".
- **Investigar el segmento muestra los datos, no solo los nombres**: si hay parciales sin
  corregir, el filtro excluye gente en silencio y solo la tabla lo revela.
- Foco del diálogo destructivo en "Volver", `aria-expanded`/`aria-controls`, X en el drawer.

Descartado a propósito:

- **Su recomendación de form inline en vez de `Dialog`**: la fundó en que "la convención del
  repo dice que un alta no va en Dialog", y eso es falso — `AltaPersonalModal` es un Dialog con
  10 campos. Gana el repo.
- **Su objeción a los chips con gradiente**: el repo ya usa ese patrón para la opción
  seleccionada de un grupo.
- **Su validación de `TabsList variant="line"`**: salió de leer una copia desactualizada de
  `frontend.md`. La vigente dice `segmented`.
- **Acuse de lectura**: fuera de v1. Propuesto para v2 solo en forma agregada
  ("12 de 23 lo abrieron"), nunca identificable.

## Deuda técnica detectada (no se resuelve en esta fase)

1. **Sin zona horaria en el backend.** 137 archivos usan `LocalDateTime`, cero usan
   `ZoneId`/`OffsetDateTime`, y no hay `spring.jackson.time-zone`. Hoy funciona en UTC-3 por
   accidente, porque la JVM de desarrollo está en Argentina. En un container (Épica 6) el
   default es UTC y todos los timestamps se corren 3 horas. **Con envío programado esto deja
   de ser cosmético: define a qué hora sale el aviso.**
2. **Los jobs `@Scheduled` existentes son diarios** (`0 0 8 * * *`, `0 0 3 * * *`). El envío
   programado necesita grano fino (cada 5 minutos).
3. **`SectionEvaluationConfig` tiene columnas fijas**: `exam1Date`…`exam4Date`,
   `tp1DueDate`…`tp3DueDate`, `finalCall1Date`/`finalCall2Date`. Techo real de 4 parciales,
   3 TPs y 2 llamados, mientras `EvaluationScheme.examCountExpected` es un entero libre.
4. **`lib/notificaciones.js` mapea 8 de los 12 `NotificationType`**, así que cuatro tipos
   le muestran al usuario el enum crudo en inglés.
5. **`--warning` sobre `--warning-bg` da ~2.2:1** en modo claro, por debajo de WCAG AA.
   Afecta a `StatusPill tone="warning"` y al bloque "Saldo pendiente" de Inicio.
6. **Texto blanco sobre el gradiente del CTA en modo oscuro da ~2:1**: en dark los tokens de
   acento suben a `oklch(74%)` y `text-white` queda hardcodeado.
7. **El `Dialog` es demasiado translúcido en toda la app** (`bg-popover` sobre un overlay
   `bg-black/10`): en modo oscuro cuesta leer el formulario con el fondo atravesándolo.
   Arreglo y detalle en [[Componentes - Vidrio Líquido]].
8. **Dos fuentes para el legajo**: `perfil.legajo` (`MiPerfil.jsx`) y `standing.studentId`
   (`AlumnoInicio.jsx:65`). `Student` no tiene columna de matrícula. Para persistir
   destinatarios hay que usar el id interno, no el legajo.

## Gotchas de implementación — encontrados renderizando, no leyendo

Seis cosas que no se ven revisando el código y que el front se va a encontrar igual.
Están todas resueltas en el HTML del mockup; conviene copiarlas de ahí.

1. **La columna Aviso tiene que ser `sticky left: 0`.** Con siete columnas siempre hay
   scroll horizontal, y sin esto se lee «Evaluación · Vigente · 23/09» sin saber de qué
   aviso es.
2. **Una celda `sticky` necesita fondo opaco, y el shorthand `background` lo destruye.**
   Las reglas de hover y de fila abierta tienen que excluirla (`> td:not(.col-aviso)`),
   o el contenido de las columnas de atrás se transparenta por debajo del título. El
   fondo opaco se compone con tokens: `background-color: var(--bg1)` +
   `background-image: linear-gradient(var(--surface), var(--surface))`, y el tinte de
   estado se apila como una capa más vía una custom property.
3. **Un elemento `sticky` que ocupa todo el ancho de su contenedor no se mueve.** El
   bloque de detalle vive en un `td` con `colspan` de 880px: hay que fijarle el ancho
   del área visible del scroller (`ResizeObserver`) para que el `sticky` tenga margen.
4. **Las acciones del detalle no van con `margin-left: auto`**: quedan en el extremo
   derecho de la tabla, fuera del viewport, y obligan a scrollear para llegar a Eliminar.
5. **El pill de Urgente va dentro del flujo del título, no como hermano del botón.** Si
   el título envuelve a dos líneas, el botón ocupa todo el ancho y el pill queda colgado
   contra el borde derecho de la columna.
6. **Jerarquía tipográfica**: el título del aviso es 14.5px `font-heading` en `--ink`; el
   resto de las celdas baja a 12.5px en `--ink-soft` y las fechas a 12px en `--ink-faint`.
   Si las celdas heredan los 14px del body, la categoría se ve **más grande** que el
   título del aviso.

## Distribución de la pantalla

```
RoleShell (DocenteLayout)
└─ TopHeader                       ← ya existe, no se toca
└─ PageContainer
   ├─ Breadcrumb                   Mis comisiones › Análisis Matemático I · C1 › Avisos
   ├─ header de página             flex justify-between, wrap
   │   ├─ h1 + StatusPill de estado de la comisión
   │   └─ Button variant="gradient"  «Nuevo aviso»      ← único CTA de la vista
   ├─ instructores                 fila de StatusPill tone="accent"
   ├─ TabsList variant="segmented" Evaluación | Avisos
   └─ TabsContent "avisos"
       └─ GlassCard
           ├─ nota «Todos los horarios en UTC−3»   text-[11px] text-ink-faint, px-4 pt-3
           └─ div.overflow-x-auto
               └─ Table  min-w-[720px]
                   ├─ TableHeader   7 columnas
                   └─ TableBody     2 filas por aviso (datos + detalle oculto)
```

El CTA vive en el header y **no** dentro del panel de datos: así está presente en los cuatro
estados y no hay salto de layout cuando termina de cargar.

### Fila de detalle (la que se despliega)

```
MENSAJE
<cuerpo completo del aviso>

Investigar quiénes son los 8 destinatarios      ← solo si la audiencia NO es toda la comisión
Editado el 26/09/2026 11:04                      ← solo si fue editado
                                 [ Editar ]  [ Eliminar ]
```

Si el aviso está **programado**, arriba del mensaje va un banner neutral:
*"Todavía no se envió. El grupo de destinatarios se calcula en el momento del envío,
así que puede no coincidir con el de hoy."*

### Alta y edición — wizard en página (ya NO es un Dialog)

> **Cambió el formato.** Esta sección describía un `Dialog max-w-lg` con los seis bloques
> apilados. Al implementar la [[Fase 5.5 - Frontend, alta y edición]] el usuario decidió
> que un flujo largo no va en modal: *«si es para confirmación, modal; para flujos largos
> quiero el wizard»*. Coincide con el Documento maestro, que reserva el `Dialog` para
> confirmaciones sí/no. Mockup del formato nuevo:
> https://claude.ai/artifact/8Yau8LWhodqNWa7d31mYV6

**Alta** — `/docente/mis-comisiones/:sectionId/avisos/nuevo`, wizard de **dos** pasos:

```
Paso 1 · Destinatarios   Select con grupos + parámetros + conteo en vivo + «Ver quiénes son»
Paso 2 · Mensaje         línea «Para: <grupo> · N alumnos · Ver quiénes son · Cambiar grupo»
                         Categoría + «Marcar como urgente»
                         Título (0/100) · Mensaje (0/1000) · hint de privacidad
                         «Se envía ahora · Se muestra siempre — Cambiar fechas»  ← colapsado
                         tira de consecuencias
                                              [ Atrás ] [ Cancelar ] [ Publicar aviso ]
```

Tres pasos eran uno de más: «cuándo se envía» y «hasta cuándo se muestra» se aceptan por
default en la enorme mayoría de los avisos, así que un paso propio para ellos le cobra al
caso frecuente el costo del caso raro. Colapsados, el aviso típico queda en **abrir →
Siguiente → escribir dos campos → Publicar**.

La línea **«Para:»** del paso 2 no es decorativa: es lo único que mantiene en pie el
motivo de poner Destinatarios primero, porque en un wizard la elección del paso 1 ya no
está en pantalla.

**No hay paso de resumen.** Repetir el título y el cuerpo que el docente acaba de escribir
entrena a saltearlo. En su lugar va una tira con lo único que **no** está a la vista: a
cuántos de cuántos les llega, si hay instancias sin corregir, la fecha resuelta en
palabras, y —en edición de un enviado— que vuelve a notificar.

**Edición** — `.../avisos/:avisoId/editar`, **página plana sin `Stepper`**: el que edita
llega con un objetivo puntual («corregir una palabra», «mover la fecha»), no con una
decisión por tomar. Mismo patrón que `CursoEditarDatos` frente a `CursoWizard`. Las
secciones son los mismos componentes que usa el wizard, apilados.

**Curso suelto** — **sin paso 1**: sin esquema de evaluación no hay notas sobre las que
segmentar, y un paso con un campo de solo lectura es el mismo ruido que una barra de
pestañas de una sola opción. La audiencia va como línea de contexto.

**Reglas que sobreviven del diseño original:**
- `Publicar` deshabilitado sin título, sin mensaje, o con 0 destinatarios.
- Si la mutación falla, la pantalla conserva el texto y no navega; sale un `toast.error`.
- Contador de caracteres en `--warning` desde el 90% del límite.
- En **edición de un aviso enviado**: Destinatarios es `Input readOnly` y el botón dice
  «Guardar y volver a notificar»; el selector de cuándo enviar no se muestra, porque el
  backend responde 409 si se intenta reprogramar algo ya enviado.
- En **edición de un aviso programado**: Destinatarios es editable, el botón dice
  «Guardar cambios», no hay re-notificación.

**Reglas nuevas que trajo el cambio a página:**
- Salir con texto escrito abre un `Dialog` de confirmación — en página propia no existe
  el «Esc cancela» que daba el modal.
- La vuelta es explícita a `?tab=avisos`, no `navigate(-1)`: con history el docente que
  entró por deep link cae en la pestaña Evaluación, que no es de donde venía.
- El hint de privacidad **cambia de redacción** si el envío es programado: no se puede
  afirmar «solo lo ven los 8» cuando el grupo se resuelve recién al enviarse.

## Variantes de la pantalla

| Variante | Qué cambia |
|---|---|
| Materia de carrera | Dos pestañas. La ruta sin `?tab=` abre Evaluación, igual que hoy. |
| **Curso suelto** | **No se renderiza `TabsList`** (un control de una sola opción es ruido); en su lugar un `h2` «Avisos». Destinatarios es una línea `Input readOnly` — sin `EvaluationScheme` no hay notas sobre las que segmentar. |
| **Comisión cerrada** | Solo lectura: sin «Nuevo aviso», sin Editar, sin Eliminar. Banner neutral explicando por qué. El pill de audiencia **se mantiene**: tres meses después «¿a quién le mandé esto?» es la pregunta que importa. |

## Estados obligatorios

| Estado | Tratamiento |
|---|---|
| Cargando | `Skeleton` con la **silueta de la tabla** (header + 3 filas), no barras genéricas |
| Vacío | `EmptyState` con `action` — «Todavía no publicaste avisos en esta comisión» + CTA |
| Error | Card in-place: «No pudimos cargar los avisos» + `Button variant="outline"` Reintentar. **Nunca caer al estado vacío**, que mentiría |
| Con datos | La tabla |

## Pantalla del Alumno — Novedades

Reemplaza el `EmptyState` de `AlumnoInicio.jsx:93-99`, **sin tocar** el resto de la pantalla
(BannerCarousel, banda de cursos y «De tu interés» quedan como están).

```
Novedades                                   4 novedades
──────────────────────────────────────────────────────
Análisis Matemático I · Organización de la cursada · [Urgente]      hace 2 h
Cambio de aula del jueves
<cuerpo, line-clamp-6, «Ver más» solo si realmente desborda>
──────────────────────────────────────────────────────
...
[ Ver todos (4) ]   ↔   [ Mostrar menos avisos ]
```

- Clamp a **6 líneas**, no 3: con 3 escondía una sola línea detrás de un click.
- `Ver más` se renderiza **solo si `scrollHeight > clientHeight`**.
- Expansión independiente por ítem, sin acordeón.
- `editado hace 10 min` en la meta cuando corresponde: si editar re-notifica, el alumno
  tiene que poder saber que lo que llegó es una corrección.
- **El alumno nunca ve el segmento ni el conteo de destinatarios.**
- El botón de la lista dice `Mostrar menos avisos`, nunca `Ver menos`, para no colisionar
  con el `Ver menos` del cuerpo de cada aviso.

## Rutas, hooks y endpoints

```
/docente/mis-comisiones/:sectionId              → tab Evaluación (default, igual que hoy)
/docente/mis-comisiones/:sectionId?tab=avisos   → tab Avisos
```

Patrón de tab por query param ya usado en `AlumnoMisCarreras.jsx:34` y `Catalogo.jsx:16`:
`const tab = searchParams.get('tab') ?? 'evaluacion'`.

Cambios en pantallas existentes:
- `AppRouter.jsx:167` — la ruta pasa a renderizar un hub; `DocenteConfiguracionEvaluacion`
  pierde su `PageContainer` y su `h1`, que suben al hub (ya son encabezado de la comisión).
- `DocenteMisComisiones.jsx` — pasa a alimentarse de `/me/teaching-sections` para incluir
  cursos sueltos, con chip Carrera/Curso. El subtítulo deja de decir «Configuración de
  evaluación y mesas».
- `useBreadcrumb.jsx` — sumar el nivel de tab solo cuando `tab !== 'evaluacion'`.
- `NotificationBell.jsx:57-59` — hoy el ítem solo marca leído; necesita navegar al aviso.
- `lib/notificaciones.js` — sumar los tipos nuevos a `TIPO_NOTIFICACION_LABEL` y
  `TONO_NOTIFICACION`, con tono `accent2`.

Endpoints nuevos (backend):

```
GET  /sections/{id}/audience-segments   → [{ key, label, count }]   un request, todos los conteos
POST /sections/{id}/audience-preview    → { count, students:[{id,name,datos}] }  debounce 300ms
GET  /sections/{id}/announcements
POST /sections/{id}/announcements       guarda spec + label denormalizado + lista resuelta
PUT  /announcements/{id}
DELETE /announcements/{id}
GET  /me/announcements                  feed del alumno
```

Al publicar se persiste **la lista de destinatarios resuelta**, la spec del segmento y el
label denormalizado — para que «Desaprobaron 1° y 2° parcial» siga leyéndose bien el año que
viene aunque el `EvaluationScheme` de esa comisión haya cambiado.

## Verificación

Renderizado y revisado en navegador (no solo leído): modo claro y oscuro, ancho de ~434px
y de ~980px. Sin scroll horizontal de página. **No verificado**: ancho de teléfono real
(375px) — el emulador del panel escaló a 980px.

## Código fuente

Vive en [[html/Docente · Avisos.html]] (más de 1200 líneas, no se duplica acá — regla de
contexto: lo que lleva mucho contenido va en archivo dedicado y se referencia desde el índice).
