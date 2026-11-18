---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Director
rol: Director
archivo original: Director · Dashboard financiero.html
diseño: Vidrio Líquido (Dirección A)
estado: mockup en revisión
epica: Épica 8 Fase 4
ultima_revision: 2026-09-17
---

# Director · Dashboard financiero

**Merge Fase 6.11 + Épica 8 Fase 4** — mockup completo del dashboard financiero del Director, combinando el diseño de Fase 6.11 (ya aprobado) con las adiciones de Épica 8 Fase 4: selector de scope, 2 KPIs adicionales, lista de morosos con selección múltiple y flujo de creación de campaña.

Resuelve [[Spec funcional - Dashboard financiero del Director]] (Épica 8, Fase 4). Depende de [[Spec funcional - Backend, modelo de precios, mora y becas]] (Fase 1, backend listo) y [[Spec funcional - Autoservicio de pagos del Alumno y revisión de comprobantes]] (Fase 3, backend listo). El bloqueante de "requiere mockup" queda resuelto con esta pantalla.

Sidebar: mismo nav del rol Director que [[Director · Aprobaciones]] — ítems Inicio / Aprobaciones / **Dashboard financiero** (activo) / Legajos / Personal / Cerrar sesión.

---

## Estructura de la pantalla (de arriba a abajo)

### 1. Header + acciones globales
- Título + subtítulo de fecha.
- Botón "Descuento individual" (ghost) → navega al legajo del alumno buscado.
- Campanita con badge de 4 notificaciones pendientes.

### 2. Scope Selector *(NUEVO — ScopeSelector.jsx)*
- Barra horizontal: label "Alcance" + pills tabs (Institución / Carreras / Cursos) + input de búsqueda de carrera/curso específico + indicador de scope activo ("Institución completa · 127 alumnos activos").
- El scope activo es el **eje central**: todos los KPIs, la lista de morosos y las acciones operan sobre él.
- El scope cambia KPIs + lista sin recargar la página.

### 3. 6 KPIs *(grid 1.25fr 1fr 1fr 1fr 1fr 1fr)*
- **Proyectado este mes** — acento, primario, destacado.
- **Cobrado** — success.
- **Deuda del mes** — warning.
- **Deuda total acumulada** — danger.
- **Al día** *(NUEVO)* — cantidad de alumnos del scope al día, success.
- **En mora** *(NUEVO)* — cantidad de alumnos del scope en mora, danger, clickeable → scrollea a la lista.
- Todos llevan shimmer-card hover y widget-hint "Ver detalle" (o "Ver lista").

### 4. Flujo de caja + Aging + Acercándose a la baja
- Flujo de caja SVG: 12 meses, barras cobrado (success) + proyectado (dashed accent) + fallido (danger). Tooltip hover en Marzo como ejemplo.
- Aging de deuda: 4 buckets con barras semánticas (gracia/warning/danger/danger).
- Acercándose a la baja: 3 alumnos con badge de días restantes.

### 5. Lista de morosos *(NUEVO — MorosoRow + CampaignBanner)*
- Header: título + count + chips de filtro (Estado, Antigüedad) + buscador.
- **CampaignBanner** (contextual): aparece cuando hay ≥1 filas seleccionadas. Muestra count + deuda total de seleccionados. Botones: "Deseleccionar todo" + **"Crear campaña"** → navega a `DirectorCrearCampaña` (pantalla propia).
- Tabla: checkbox / alumno (nombre + DNI + carrera) / adeudado / antigüedad / estado / acciones (Historial, Beca).
- Estados representados: Suspendida (danger) / En mora danger / En mora warning.
- 5 filas de ejemplo (3 seleccionadas, 2 sin seleccionar) + "Ver los 4 restantes".

### 6. Becas y promociones (sin cambios)
### 7. Constructor de reportes (sin cambios)
### 8. Análisis exploratorio (sin cambios, borde punteado)

---

## Componentes

### Reutilizar (ya existen en `src/components/`)
| Componente | Equivalente en mockup |
|---|---|
| `GlassCard` | `.card` (blur 22px, saturate 160%) |
| `StatCard` | `.widget` extendido con shimmer |
| `StatusPill` | `<span>` con bg/color semántico |
| `Button variant="gradient"` | `.btn` con background gradiente |
| `Button variant="ghost"` | `.btn` con border |
| `EmptyState` | (para scope sin morosos — no mostrado en el mockup) |
| `Skeleton` | `.skeleton` mejorado a sweep (ver CSS del mockup) |

### Crear nuevos (CSS-first, sin shadcn CLI)

> **Referencia**: todos los patrones CSS de abajo están definidos en el artifact de refactor **Vidrio Líquido 2.0** (ver link en Obsidian). Las clases `.seg`, `.seg-thumb`, `.btn-primary`, `.btn-outline`, `.skeleton` shimmer, `.vnav` y `.tbl-next` se sacan de ahí, no se reinventan.

| Componente | Patrón CSS de referencia | Descripción |
|---|---|---|
| `ScopeSelector` | `.seg` + `.seg-thumb` (deslizante) | Pills de scope con thumb que se mueve al cambiar de Institución/Carreras/Cursos. Search individual como input con icono. Mobile: `<select>` dropdown. |
| `FinancialKPI` | `.shimmer-card` + `.shimmer-sweep` | StatCard extendida: label uppercase + cifra semántica + sub + shimmer hover + widget-hint "Ver detalle/lista". |
| `AgingBar` | — | Label + monto + barra de progreso con color semántico. |
| `MorosoRow` | `.tbl-next` rows | Desktop: grid con checkbox / alumno / monto / antigüedad / estado / acciones. Mobile: card independiente por alumno con checkbox prominente (tap target ≥44px). |
| `CampaignBanner` | `.btn-primary` + `.btn-outline` | Aparece encima de la tabla cuando hay selección. Count + deuda total + "Deseleccionar todo" (outline) + "Crear campaña" (primary con glow). Mobile: sticky bottom. |
| `FilterChip` | — | Chip de filtro activo con ✕, reutilizable en otras pantallas. |
| `BarChart` (SVG) | — | Encapsular el flujo de caja como componente React — no inline. |
| `Pantalla: DirectorCrearCampaña` | `Stepper` unificado | Formulario 5 campos: nombre, objetivo (ENUM Contacto/Retención/Crossselling/Marketing), administrativos asignados, plazo, nota. **No modal** — pantalla propia. Al confirmar crea la campaña con los alumnoIds seleccionados como targets. |

---

## CSS-first shimmer y motion (Vidrio Líquido 2.0)

**Token nuevo**: `--shimmer-hi` = luz del sweep, adaptable a dark mode.

```css
/* Hover sweep en card clickeable (clase: shimmer-card) */
@keyframes shimmer-sweep { 0% { transform: translateX(-100%) skewX(-12deg); } 100% { transform: translateX(300%) skewX(-12deg); } }
.shimmer-card { position: relative; overflow: hidden; }
.shimmer-card::after { content:''; position:absolute; inset:0; transform: translateX(-100%) skewX(-12deg); background: linear-gradient(90deg, transparent, var(--shimmer-hi) 50%, transparent); pointer-events:none; }
.shimmer-card:hover::after { animation: shimmer-sweep 0.55s cubic-bezier(0.22,1,0.36,1) forwards; }

/* Skeleton: sweep continuo vía shimmer-loop */
@keyframes shimmer-loop { 100% { transform: translateX(100%); } }
.skeleton { position:relative; overflow:hidden; background:var(--neutral-bg); border-radius:8px; }
.skeleton::after { content:''; position:absolute; inset:0; transform:translateX(-100%); background:linear-gradient(90deg, transparent, var(--shimmer-hi), transparent); animation: shimmer-loop 1.6s ease-in-out infinite; }
```

**Button gradient** (`.btn-primary`) agrega shadow de color `color-mix(in oklch, var(--accent) 60%, transparent)` + shine overlay en `::before` que aparece en hover — más presencia visual que el gradiente flat anterior.

**ScopeSelector** usa `.seg` con `.seg-thumb` (mismo patrón que `TabsList variant="segmented"`): el thumb desliza por debajo del botón activo con spring, en vez de cambiar el bg del botón en seco.

---

## Responsive

| Elemento | sm (<768px) | md (768-1023px) | lg (≥1024px) |
|---|---|---|---|
| Sidebar | Oculto → drawer desde hamburguesa | Visible 200px | Visible 232px |
| ScopeSelector tabs | `<select>` dropdown | Chips scrollable | Pills horizontal |
| KPI grid | 2 columnas (3 filas de 2) | 3 columnas (2 filas de 3) | 6 columnas (1 fila) |
| Flujo de caja SVG | `overflow-x: auto`, min-width 560px | igual | full width |
| Lista morosos | `MorosoCard` (stack vertical, sin tabla) | Tabla con columnas principales | Tabla completa |
| CampaignBanner | `sticky bottom`, z-index alto | normal | normal |
| ScopeSelector search | Colapsado bajo ícono lupa | normal | normal |
| Becas chart | `overflow-x: auto` | normal | normal |

---

## Pruebas responsive (a verificar en implementación)

1. En 390px: sidebar oculto por default, drawer abre y cierra desde hamburguesa.
2. En 390px: KPIs 2-col sin overflow ni texto cortado.
3. En 390px: flujo de caja scrollea horizontal sin romper el layout padre.
4. En 390px: lista morosos muestra `MorosoCard`, no tabla; checkbox visible y con tap target ≥44px.
5. En 390px: `CampaignBanner` aparece sticky bottom con count correcto al seleccionar.
6. En 390px: "Crear campaña" navega a `DirectorCrearCampaña` (no abre modal).
7. En 390px: ScopeSelector muestra `<select>` dropdown, no pills que se corten.
8. En 768px: sidebar visible, tabla con columnas principales, KPIs en 3+3.
9. En cualquier ancho: sin scroll horizontal en `body` (todo contenido dentro del viewport).
10. En cualquier ancho: scope input no hace zoom al foco (font-size ≥16px en el campo).

---

## Reglas de negocio que el mockup expresa

- **Antigüedad de mora = factura vencida MÁS ANTIGUA sin pagar** (no promedio, no última).
- **La campaña es una fotografía**: los alumnos seleccionados se "congelan" en el momento de crearla. Si uno paga después, sigue en la campaña como caso resuelto (Épica 12, no esta pantalla).
- **Becas y promociones SIEMPRE separadas** — nunca sumadas en un solo número.
- **"Crear campaña" → pantalla propia** (5 campos = flujo completo, no cabe en modal según las reglas de diseño del sistema).
- **Director solo crea campañas; Administración las ejecuta** — no hay acciones de pago ni emisión de facturas en esta pantalla.

---

## Preview

<iframe src="file:///Users/gabriel/Documentos%20No%20SYNC/Obsidian-vault/agustina-bermejo-app/Roadmap%20frontend/Dise%C3%B1o%20UI%20-%20Vidrio%20L%C3%ADquido/Pantallas/html/Director%20%C2%B7%20Dashboard%20financiero.html" style="width:720px; height:640px; border:1px solid #ccc; border-radius:12px;"></iframe>

> **Nota**: el iframe puede no cargar en Obsidian si "Files & Links → Allow iframes" está desactivado. Abrir directamente el `.html` en el navegador para verlo.
