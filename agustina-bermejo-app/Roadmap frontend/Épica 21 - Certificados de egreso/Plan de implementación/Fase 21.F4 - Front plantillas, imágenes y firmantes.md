---
proyecto: agustina-bermejo-app
tipo: fase
estado: diseñada (espera mockup M8; preguntas 14 y 15 respondidas el 30-oct)
---

# Fase 21.F4 — Front: plantillas, imágenes y firmantes

Parte de [[Plan de implementación - Certificados de egreso]]. ~85k tokens. **No se codifica sin el mockup M8 aprobado** (`vidrio-liquido-mockup` + `ux-advisor`); leer `docs/context/frontend.md` y `components.md`. Textos en castellano, identificadores en inglés, sin comentarios.

**Valor que entrega:** el director ve sus plantillas, crea overrides, sube fondo, logo, sellos y firmas, carga firmantes y elige el formato, y publica.

## 1. Depende de

[[Fase 21.5 - Plantillas, versionado e imágenes]]. Para ver la vista previa se apoya en [[Fase 21.6 - Render con marcadores y vista previa]]; sin 21.6 se entrega sin el botón de vista previa. Sin resolver: edición del texto y posicionamiento fino (21.F5).

## 2. Flujos

1. Ruta `/certificados/plantillas` (solo `DIRECTOR`, ítem en el menú de Certificados): lista de plantillas (Carreras, Cursos, Overrides) con estado de la última versión (Borrador, Publicada, Archivada).
2. "Nueva plantilla" o "Crear override": elegir tipo y, si es override, la carrera o el curso.
3. Ficha de versión: formato (A4 vertical u horizontal), fondo, logo, sellos, los dos firmantes (nombre, cargo y firma escaneada) y modo de registro (ninguno o por año, pregunta 13).
4. Subida con arrastrar y soltar o selector; errores de formato (tipo, tamaño, aspecto del fondo, PDF de varias páginas) con el mensaje de la API.
5. Las firmas muestran "Firma cargada" y un botón de reemplazar o quitar; **nunca se muestran como imagen suelta** (no hay endpoint de lectura); se ven en la vista previa.
6. "Publicar" con diálogo de confirmación que explica que queda inmutable; "Crear nueva versión" desde una publicada; "Archivar".

Criterios de aceptación:

- Dado un `DIRECTOR`, cuando entra a Plantillas, entonces ve las listas; un `ADMINISTRATIVO` no ve el ítem de menú ni accede por URL.
- Dado un archivo inválido, cuando lo suelta, entonces ve el error de la API en castellano y el campo no cambia.
- Dada una versión publicada, entonces todos los campos están deshabilitados y solo se ofrece "Crear nueva versión".
- Dado un borrador con cero firmantes, cuando pulsa Publicar, entonces ve el error y no se publica.
- Dada una firma cargada, entonces no existe ningún `<img>` ni enlace que apunte a su contenido.
- Dado un móvil de 375 px, la lista y la ficha se usan sin scroll horizontal.

## 3. Patrón de diseño

Feature con hooks TanStack Query por recurso (`useCertificateTemplates`, `useTemplateVersion`, `useUploadCertificateAsset`), mismo patrón que la pantalla de staff F2; formulario con estado local del borrador y guardado explícito (botón y aviso de cambios sin guardar). Reutiliza tal cual el cliente generado desde OpenAPI y el patrón de diálogo de confirmación de F2.

## 4. Componentes a usar (contra `docs/context/components.md`)

| Bloque | Componente |
|---|---|
| Contenedor y tarjetas | `PageContainer`, `GlassCard` |
| Lista | tabla TanStack v8 existente, `StatusBadge` |
| Subida | componente nuevo `FileDropzone` (justificado: no existe en el catálogo); si `components.md` ya lista uno, se usa ese |
| Formulario | `Input`, `Select`, `Tabs` segmentados |
| Confirmaciones | `ConfirmDialog` |
| Feedback | `toast` |

## 5. Tests (Vitest + Testing Library)

`TemplateListPage`: `directorSeesTemplateLists`, `administrativeUserIsRedirected`. `TemplateVersionForm`: `publishedVersionIsReadOnly`, `invalidFileShowsApiErrorAndKeepsPreviousValue`, `publishWithoutSignatoriesShowsError`, `signatureIsNeverRenderedAsImage`, `unsavedChangesWarnBeforeLeaving`, `signatoryCountIsLimitedToThree`. `FileDropzone`: `rejectsFilesOverMaxSizeBeforeUpload`.

## 6. Verificación

- [ ] Mockup M8 aprobado por `ux-advisor`; `npm run lint`; CI local completo.
- [ ] Probar a mano con fondo PDF real del instituto, un logo PNG y una firma escaneada.
- [x] DoR resuelto el 30-oct (preguntas 14 y 15 del plan: dos firmantes; fondo PDF vectorial con Noto Sans y Noto Serif).
