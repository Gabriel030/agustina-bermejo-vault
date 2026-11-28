---
proyecto: tribu
tipo: revisión ux-advisor
estado: aprobada para aplicar completa (P-177, 27-nov-2026)
---

# Revisión UX de los componentes nuevos del DS (27-nov)

Fuente: `Sistema de diseño y biblioteca de componentes.md` (líneas aprox. 175-942 al 27-nov). Gabriel aprobó aplicar todo (P-177).

## Hallazgos

| Componente | Problema | Sev. | Cambio |
|---|---|---|---|
| `JoinCodeDisplay` `panel` | La tarjeta entera es botón "Copiar link" y lleva × y QR adentro: interactivos anidados (contradice la regla de `ThemeCard`) | alta | Tarjeta no interactiva; "Copiar link" y × como hermanos, con lugar propio en el orden de foco |
| `ScaleChart`, `ResponseStatusCard` | Proyección sin regla de legibilidad (12 px, hasta 10 filas en `size="stage"`); usan breakpoints CSS (600/800) mientras `ResponseFocusView` usa coordenadas de diseño | alta | Todo lo de escenario en coordenadas de diseño; mínimo legible ≈2,5 % del alto (24 px @1080); tope 6 filas con paginación |
| `UndoRedoButtons` / `UndoToast` | Sin control visible de deshacer a ≥960 px; `UndoToast` único recovery en biblioteca | alta | Botones visibles en los tres layouts (P-176); acciones masivas: `UndoToast` 15 s o confirmación con conteo |
| `ActionSheet` | "Cerrar" solo visible con foco | alta | "Cerrar" siempre visible, 44 px, en el encabezado |
| Regla de reduced motion (vs DS-08) | Solo reemplaza tokens >150 ms; sobreviven transforms `fast` (Checkbox bounce, Slider ×1,1, press 0,96/0,98) | alta | Regla por propiedad: sin transform/scale/spring a cualquier duración; solo opacity ≤150 ms. Declararla en las ~12 fichas con transform |
| `UpgradeModal`, `HelpCenterModal` | Sufijo "Modal" conviviendo con `Dialog`; `HelpCenterModal` es composición de pantalla | alta | `UpgradeDialog`; `HelpCenterDialog` fuera de `packages/ui` (a composiciones de pantalla) |
| `NumberInput` vs `QuantityStepper` | Duplicados (cuenta regresiva de Fase 3, P-114) | media | Un `NumberInput` con prop `steppers`; borrar `QuantityStepper` |
| `ColorPicker` | "Seleccionada" idéntico al anillo de foco | media | ✓ o borde interior en la muestra elegida |
| `ResizableSheet` | `aria-valuemin` fijo 40 aunque en <480 px de alto solo hay 60/90; nombre poco distintivo | media | aria derivados de `snapPoints`; renombrar a `PersistentSheet` |
| `Banner`/`BannerSlot` | Aviso de entorno (staging/sombra) tapado por `ConnectionBanner` | media | Slot propio siempre visible para entorno |
| `WordCloud` vs `TieredWordList` | Misma data, dos modelos mentales | media | `WordResults` con `view="cloud" \| "tiered"` y el mismo "Ver como tabla" |
| `ActionSheet` `grid` | 10 ítems de 72 px truncados | media | `grid` hasta 8 ítems; más, `list` con secciones |
| `SidebarNav` | Sin regla de overflow ni máximo | media | Scroll propio con grupos fijos y tope documentado |
| `BlankScreen` | Proyecta "Presiona B para volver" al público | media | Texto solo en vista del presentador (o al mover el mouse) |
| `HelpMenu` | "?" fijo abajo a la derecha choca con toasts y barra inferior; 40 px en táctil | baja | Mover a la barra superior o reservar zona; 44 px con `pointer: coarse` |
| Naming | Prefijos inconsistentes | baja | `RankedWordChip`→`TieredWordChip`, `ResultsLockBanner`→`ResultsLockNotice`, `ResultsModeSelector`→`ResultsModePicker`, `revealOnRowHover`→`revealOnHover` |
| `TieredWordList` | Elipsis sin ver la respuesta completa | baja | Tooltip o expandir en el chip |

## Fusiones

1. `NumberInput` ← `QuantityStepper` (prop `steppers`).
2. `UpsellPanel` + `UpgradeModal` → `UpsellContent` (badge+título+beneficios+"Ver planes"; `requiredPlan` nulable) montado en `page`/`inline`/`Dialog`.
3. `WordCloud` + `TieredWordList` → `WordResults`.
4. Primitiva nueva `OptionGroup` (roving tabindex, flechas 1D/2D, render de "elegido") que usan `AvatarPicker`, `LayoutPicker`, `ColorPicker`, `ThemeCard`, `ResultsModePicker`, `StarRating` y `Chip.Group`.
5. `FileDropzone` queda como primitiva; la imagen por opción es siempre `ImagePicker` (`target="option"`), sin `FileDropzone compact` para eso.
6. `HelpCenterDialog` pasa a composiciones de pantalla.

## Estados faltantes transversales

- **Error/sin conexión**: `ScaleChart`, `ResponseStatusCard`, `DevicePreview`, `ThemeCard`, `AvatarPicker` (catálogo), `FolderTree` (hijos), `ImageCropper` (imagen que no carga).
- **Vacío**: `FolderTree`, `ActionSheet`, `SidebarNav`, `Carousel`.
- **loading ≠ disabled**: `JoinCodeInput` debe quedar enfocable con `aria-busy` mientras valida; `NumberInput steppers` debe dar feedback mientras recotiza.
- **`UpsellContent`** necesita sección Estados.
- **Seleccionado/actual**: `Carousel` debe marcar la tarjeta actual además de "3 de 8".
