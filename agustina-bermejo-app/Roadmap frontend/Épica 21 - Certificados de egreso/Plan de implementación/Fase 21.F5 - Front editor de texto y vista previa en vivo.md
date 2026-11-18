---
proyecto: agustina-bermejo-app
tipo: fase
estado: diseñada (espera mockup M9; preguntas 13 y 15 respondidas el 30-oct)
---

# Fase 21.F5 — Front: editor del texto con marcadores y vista previa en vivo

Parte de [[Plan de implementación - Certificados de egreso]]. ~85k tokens. **No se codifica sin el mockup M9 aprobado.**

**Valor que entrega:** el director edita el texto del certificado insertando marcadores, coloca logo, sellos, firmas, QR y código sobre la hoja y ve el resultado en vivo antes de publicar.

## 1. Depende de

[[Fase 21.F4 - Front plantillas, imágenes y firmantes]] (ficha de versión) y [[Fase 21.6 - Render con marcadores y vista previa]] (endpoint de vista previa PNG/PDF y validación de marcadores). Sin resolver: edición con arrastre fino de elementos (se entrega con campos numéricos en milímetros más arrastre simple).

## 2. Flujos

1. Dentro de la ficha de una versión borrador, pestaña "Diseño": panel izquierdo con el editor de texto y la lista de marcadores disponibles según el tipo (botón por marcador que lo inserta en el cursor); panel derecho con la hoja.
2. Cada cambio (texto, posición, tamaño) dispara, con debounce de 600 ms, una vista previa PNG con datos de ejemplo; mientras carga se mantiene la imagen anterior con indicador.
3. Los elementos (logo, sellos, firmas, QR, código) se pueden arrastrar sobre la hoja y ajustar con campos X, Y, ancho y alto en milímetros.
4. Errores del servidor (marcador desconocido, texto que no entra) se muestran junto al campo y en la hoja.
5. "Descargar vista previa en PDF" y "Publicar".

Criterios de aceptación:

- Dado el texto con un marcador válido, cuando se edita, entonces la vista previa se actualiza sin recargar la página en menos de 2 s con el servidor local.
- Dado un marcador inexistente, entonces se ve el error con el nombre del marcador y no se actualiza la vista previa.
- Dado un texto que desborda, entonces se informa "El texto no entra en el cuadro" y se sugiere reducir el texto o agrandar el cuadro.
- Dadas varias ediciones rápidas, entonces solo se envía la última (cancelación de pedidos anteriores).
- Dado el botón de un marcador, entonces lo inserta en la posición del cursor, no al final.
- Dado un móvil, el panel de la hoja se apila debajo del editor y se puede ampliar.

## 3. Patrón de diseño

Hook `useLivePreview` (debounce + `AbortController` + `useQuery` con `placeholderData` para mantener la imagen previa). Reutiliza tal cual el cliente OpenAPI y el patrón de formulario de F4. El editor es un `textarea` controlado con inserción en `selectionStart`, no un editor de texto enriquecido (sin dependencia nueva).

## 4. Componentes a usar

| Bloque | Componente |
|---|---|
| Layout | `GlassCard`, `Tabs` segmentados |
| Editor | `Textarea`, `Button` por marcador, `Badge` para errores |
| Campos de posición | `Input` numérico |
| Hoja | componente nuevo `CertificateCanvas` (arrastre de elementos sobre la imagen de la vista previa), justificado: no existe equivalente |
| Estados | `Skeleton`, `Alert` |

## 5. Tests (Vitest + Testing Library)

`PlaceholderToolbar`: `insertsMarkerAtCursorPosition`, `onlyShowsMarkersAllowedForKind`. `useLivePreview`: `debouncesRapidEdits`, `abortsPreviousRequest`, `keepsPreviousImageWhileLoading`. `DesignTab`: `showsUnknownPlaceholderError`, `showsOverflowError`, `positionFieldsUpdateCanvas`, `publishIsDisabledWhileErrorsExist`. `CertificateCanvas`: `dragUpdatesMillimeterValues`.

## 6. Verificación

- [ ] Mockup M9 aprobado por `ux-advisor`; `npm run lint`; CI local completo.
- [ ] Probar con un nombre de 80 caracteres y con caracteres no latinos.
- [x] DoR resuelto el 30-oct (preguntas 13 y 15 del plan). Marcadores nuevos: `{{numeroRegistro}}` y `{{cargaHoraria}}`; no hay `{{libro}}` ni `{{folio}}`.
