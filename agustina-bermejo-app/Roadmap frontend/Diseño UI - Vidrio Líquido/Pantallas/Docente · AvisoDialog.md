---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Docente · Avisos
rol: Docente
archivo original: Docente · AvisoDialog.html
artifact: https://claude.ai/artifact/MyKA8s5eZdYfJdiXbvaugt
diseño: Vidrio Líquido 2.0
estado: mockup en revisión
---

# Docente · AvisoDialog

Dialog reutilizable para alta y edición de avisos por parte del docente (Fase 5.5 — Épica 5). Se abre desde la `TablaAvisos` y soporta tres modos: `nuevo`, `editar-programado` y `editar-enviado`.

## Componentes a usar

| Bloque | Componente | Estado |
|---|---|---|
| Contenedor | `Dialog` (shadcn/ui) | Existente — requiere override de `bg-popover` → `--dialog-bg` sólido |
| Selector de audiencia | `Select` + `SelectGroup` + `SelectLabel` + `SelectItem` | Existente |
| Chips de instancias | Botones con `aria-pressed` + estilo chip | Reutiliza patrón de `DocenteConfiguracionEvaluacion.jsx:169-183` |
| Chips Ahora/Programar/Urgente | Mismo patrón chip | Reutiliza patrón de instancias |
| Cuantificador | `Select` pequeño inline | Existente |
| Preview de audiencia | Contenedor propio con lista colapsable | Reutiliza markup de `RosterSegmento` |
| Nota sin calificar | `nota-fila` con token `warning` | Existente (clase CSS) |
| Notas 0-destinatarios | `nota-fila` info/warning según modo envío | Existente |
| Campo título | `Input` | Existente |
| Categoría | `Select` | Existente |
| Mensaje | `Textarea` | Existente |
| Fecha programada | `Input type="datetime-local"` con `min` | Existente |
| Caducidad | `Input type="date"` con `min` | Existente |
| Footer sticky | `DialogFooter` con `-mx-4 -mb-4 border-t` | Existente — requiere sticky override |
| CTA | `Button variant="gradient"` | Existente |
| Cancelar | `Button variant="outline"` | Existente |
| Guard de cierre | `AlertDialog` de confirmación | Existente (shadcn/ui) |

**Componente a crear:** ninguno. Todo reutiliza piezas existentes.

## Decisiones de diseño clave

- **`bg-popover` → `--dialog-bg` sólido**: `--surface` tiene 0.7/0.55 de opacidad, lo que causa ilegibilidad en modo oscuro. El Dialog necesita un fondo sólido. Se agrega `--dialog-bg` como nuevo token sólido en `tokens.css`.
- **`max-h-[85dvh] overflow-y-auto` + footer sticky**: el form es alto (puede superar 1.5 pantallas). La skill recomienda página propia si supera eso, pero dado que el Dialog ya existe en Fase 5.4 y se espera que quepa en ~85dvh en resoluciones normales, se mantiene como Dialog con scroll.
- **Un solo `gradient` CTA**: el botón "Nuevo aviso" del encabezado de `DocenteComisionDetalle` se oculta cuando la lista está vacía; `TablaAvisos.EmptyState` es el único CTA en ese estado.
- **Destinatarios primero**: bloque "A quién" antes de "Qué y cuándo" — reduce el error de enviar a audiencia incorrecta.
- **Tres estados de 0 destinatarios**: (i) sin instancias seleccionadas → nota info neutral; (ii) 0 + Ahora → nota warning + CTA deshabilitado; (iii) 0 + Programar → nota info + CTA habilitado.
- **Labels de categoría**: vienen de `CATEGORIA_AVISO_LABEL` en `lib/avisos.js` — única fuente de verdad.
- **Labels de segmentos**: vienen de la API (`AudienceLabels.java`), no hardcodeados en el cliente.
- **Modo `editar-enviado`**: bloque "Cuándo se envía" oculto, se muestra "Enviado el…"; `DialogDescription` con advertencia de re-notificación.

## Revisión ux-advisor

### Hallazgos incorporados
- `max-h-[85dvh] overflow-y-auto` + sticky footer ✅
- Eliminado modo `curso-suelto` (backend devuelve segmentos para todos) ✅
- Regla de un solo `gradient` CTA por vista ✅
- Chips con `aria-pressed` + estilo borde-inactivo/gradiente-activo ✅
- Nombres de instancias: "1° parcial", "TP 1", "1er llamado" ✅
- Cuantificador solo visible con ≥2 instancias ✅
- Warning `hasUngradedInstances` con patrón `nota-fila` ✅
- Preview "N de M alumnos · Ver quiénes ▾" (colapsable) ✅
- Categoría en la misma fila que Título (`grid`) ✅
- Dos bloques con `h-px bg-border` separador ✅
- Tres estados distintos de 0 destinatarios ✅
- Modo `editar-enviado`: oculta "Cuándo se envía", muestra fecha de envío ✅
- `DialogDescription` con advertencia de re-notificación en `editar-enviado` ✅
- Guard de cierre cuando el formulario está sucio ✅
- Contadores solo desde 90% ✅
- `Input type="datetime-local" min={ahora}` y `Input type="date" min={hoy}` ✅
- `SelectGroup` + `SelectLabel` en el select de segmentos ✅
- Nota de privacidad debajo del preview ✅

### Hallazgos descartados / diferidos
- *Skeleton de carga para `audience-segments`*: el mockup muestra el select lleno (estado post-carga). En la implementación sí se agrega `Skeleton` mientras carga.
- *Count por segmento alineado a la derecha en el Select*: el select de HTML nativo no permite layout CSS por `<option>`. Se incluye el count entre paréntesis en el label del option, que es la convención ya usada en el proyecto.

## Código fuente

```html
<!-- ver Docente · AvisoDialog.html -->
```
