---
proyecto: agustina-bermejo-app
tipo: spec por feature
fase: 5.4
estado: diseñado, no implementado
---

# Fase 5.4 — Frontend: hub de comisión y tabla de avisos

## Depende de

[[Fase 5.1 - Núcleo de avisos]] — los endpoints de listado y borrado.
Mockup: [[Docente · Avisos]], pantalla «Docente · Avisos». **Leer su sección "Gotchas de
implementación"**: son seis problemas que no se ven revisando el código y que ya están
resueltos en el HTML del mockup.

**Queda sin resolver al terminar**: no se puede crear ni editar un aviso — el `Dialog` es
[[Fase 5.5 - Frontend, alta y edición]]. Esta fase deja el botón «Nuevo aviso» sin acción.

## Flujos de usuario (spec funcional)

### El Docente entra a los avisos de una comisión

Desde «Mis comisiones» abre una comisión y ahora encuentra **dos pestañas**: Evaluación
(la de siempre, que sigue siendo la que abre por defecto) y Avisos.

### El Docente revisa qué avisos tiene

Ve una tabla: Aviso · Categoría · Audiencia · Estado · Creado · Envío · Vence. Toca una
fila y se despliega el mensaje con las acciones.

### Por qué tabla y no lista de tarjetas

Un aviso tiene siete datos estructurados. En formato de tarjeta con texto corrido, el
cuerpo ocupaba tres renglones por ítem y con quince avisos la pantalla era un muro. El
docente **escribió** esos avisos: no necesita releer el cuerpo para encontrarlos, le
alcanza el título. El cuerpo se despliega bajo demanda.

### Criterios de aceptación

- **Dado** que abro `/docente/mis-comisiones/:sectionId` **sin** query param,
  **entonces** veo la pestaña Evaluación con exactamente el contenido de hoy.
- **Dado** que abro con `?tab=avisos`, **entonces** veo la tabla de avisos.
- **Dado** un **curso suelto** (sin configuración de evaluación), **entonces** **no** se
  renderiza la barra de pestañas y la página muestra directamente los avisos.
- **Dado** una comisión **cerrada**, **entonces** no hay «Nuevo aviso», ni Editar, ni
  Eliminar, y un cartel explica por qué.
- **Dado** que toco una fila, **entonces** se despliega el mensaje; **cuando** toco el
  pill de Audiencia, **entonces** se abre la lista de destinatarios **sin** desplegar.
- **Dado** que la tabla está corrida horizontalmente, **entonces** la columna Aviso sigue
  visible.
- **Dado** un error de red al cargar, **entonces** veo «No pudimos cargar los avisos» con
  Reintentar — **nunca** el estado vacío, que mentiría.
- **Dado** cualquier ancho desde 375px, **entonces** la página **no** scrollea en
  horizontal (la tabla sí, dentro de su contenedor).

## Patrón de diseño usado

**Strategy por rol, ya existente** — la pestaña nueva **no** se agrega tocando el router:
`RUTAS_POR_ROL` en `AppRouter.jsx` mapea rol → `{Layout, paginas}`, y la ruta de detalle
de comisión pasa a renderizar un componente hub. El patrón ya está, se respeta.

**Container / Presentational** — `DocenteComisionDetalle` (hub) resuelve la pestaña activa
y el dato de la comisión; `TablaAvisos` solo recibe props y renderiza. Así la tabla se
puede testear sin React Query.

**Estado de servidor en React Query, uno por recurso** — `useAvisos(sectionId, type)` en
`hooks/`, nunca un fetch dentro de un componente de pantalla. Convención del repo.

**El tab vive en la URL, no en estado local** — patrón ya usado en
`AlumnoMisCarreras.jsx:34` y `Catalogo.jsx:16`: `searchParams.get('tab') ?? 'evaluacion'`.
Con el default implícito, la ruta sin query param sigue comportándose igual que hoy: cero
clicks extra y ningún bookmark roto.

## Componentes a usar

Contra `docs/context/components.md` de `develop`. **Ningún componente nuevo de `ui/`.**

| Bloque | Componente |
|---|---|
| Contenedor de página | `PageContainer` |
| Migas (3 niveles) | `Breadcrumb` + `useBreadcrumb` |
| Pestañas | `Tabs` con `TabsList variant="segmented"` |
| Card de la tabla | `GlassCard` **con base sólida** — ver abajo |
| Tabla | `Table` dentro de la card, en `overflow-x-auto`, `min-w-[880px]` |
| Estado y audiencia | `StatusPill` (`accent`/`success`/`neutral`/`danger`) |
| Acciones | `Button variant="outline" size="sm"` y `variant="destructive" size="sm"` |
| Nota en fila expandida | `nota-fila` (sin relleno, regla lateral) — **no** `banner` |
| Confirmaciones | `Dialog` chico, foco en la salida segura |
| Carga / vacío / error | `Skeleton`, `EmptyState`, card de error con Reintentar |
| Entrada escalonada | `Stagger` |

**Vidrio y columna fija son incompatibles.** La celda `sticky` necesita fondo opaco; si la
card sigue translúcida, la celda se recorta contra ella y se lee como un panel flotante
dentro de la tabla. La card de la tabla va con base sólida compuesta de los mismos tokens
que la celda, para que no haya borde posible entre las dos. Regla registrada en
[[Componentes - Vidrio Líquido]].

## Componentes y hooks nuevos

```
features/avisos/
  pages/DocenteComisionDetalle.jsx     hub con las pestañas
  components/TablaAvisos.jsx           la tabla, presentacional
  components/FilaAviso.jsx             fila + fila de detalle
  components/RosterSegmento.jsx        Dialog con los destinatarios
  hooks/useAvisos.js                   listado por comisión
  hooks/useEliminarAviso.js            mutación + invalidación
```

Carpeta por feature, no por tipo — convención del repo desde la Épica 2.

## Cambios en pantallas existentes

| Archivo | Cambio |
|---|---|
| `routes/AppRouter.jsx:167` | la ruta pasa a renderizar el hub |
| `pages/DocenteConfiguracionEvaluacion.jsx` | pierde su `PageContainer` y su `h1`, que suben al hub: ya eran encabezado **de la comisión**, no de la pestaña |
| `pages/DocenteMisComisiones.jsx` | pasa a `/me/teaching-sections` para incluir cursos sueltos, con chip Carrera/Curso. El subtítulo deja de decir «Configuración de evaluación y mesas», que se vuelve mentiroso |
| `hooks/useDocente.js` | hook nuevo contra `/me/teaching-sections`; el viejo sigue para la pestaña de evaluación |
| `hooks/useBreadcrumb.jsx` | sumar el nivel de pestaña **solo** cuando `tab !== 'evaluacion'` |

⚠️ `DocenteMisComisiones` hoy lista `/me/section-evaluation-configs`, que **solo** trae
materias de carrera. Un docente que dicta únicamente cursos sueltos hoy ve la pantalla
vacía. Ese cambio es parte de esta fase, no un extra.

## Tests

Según `docs/context/testing.md`. `TabsTrigger` renderiza `role="tab"`, no `role="button"`.

- La ruta sin query param muestra la pestaña Evaluación.
- Con `?tab=avisos` muestra la tabla.
- Un curso suelto no renderiza `TabsList`.
- Una comisión cerrada no muestra acciones.
- Click en la fila despliega; click en el pill de audiencia abre el roster y **no**
  despliega.
- Con error de la query se ve el card de error, no el `EmptyState`.
- El `Dialog` de borrado nombra el aviso y enfoca «Volver».

## Alcance explícito

**Entra**: hub con pestañas, tabla con sus siete columnas y su fila de detalle, los cuatro
estados, las tres variantes, borrado, el roster, y los cinco archivos existentes de la
tabla de arriba.

**No entra**: crear ni editar (5.5); Novedades del alumno (5.6); ordenar o filtrar la
tabla por columna; paginado — con ~15 avisos por comisión no hace falta y agregarlo ahora
sería especulativo.

## Verificación

- `npm run lint`, `npm run build` y `npm run test` en verde antes del PR.
- Verificar en el navegador en **claro, oscuro y ~375px**, y confirmar que la página no
  scrollea en horizontal a ningún ancho.
- Comparar contra el Artifact del mockup pantalla por pantalla.
