---
proyecto: agustina-bermejo-app
tipo: fase
estado: diseñada
---

# Fase 21.6 — Render con marcadores, ajuste de líneas, registro y vista previa

Parte de [[Plan de implementación - Certificados de egreso]] (leer "Sistema de plantillas"). ~90k tokens.

**Valor que entrega:** los certificados emitidos usan la plantilla publicada del instituto: fondo, logo, sellos y firmas estampados, texto con marcadores resueltos y ajustado a su caja, número de registro correlativo si la plantilla lo pide; el director obtiene una vista previa de un borrador con datos de ejemplo.

## 1. Depende de

- [[Fase 21.1 - Dominio, PDF con QR y emisión individual]] (renderer, emisión, snapshot) y [[Fase 21.5 - Plantillas, versionado e imágenes]] (plantillas, assets, resolver). Completa lo dejado abierto por 21.1: `CertificatePdfRenderer` deja de usar solo la integrada. [[Fase 21.3 - Egresados elegibles, vista previa y lote]] (vista previa del staff) y [[Fase 21.4 - Revocación, reemisión, aviso y Mis certificados]] (reemisión) quedan usando la plantilla vigente sin cambio de contrato.
- Depende también de [[Fase 21.7 - Carga horaria en cursos y carreras]] para `{{cargaHoraria}}`.
- Deja sin resolver: la firma digital con validez legal (paquete futuro, sin investigar) y el cambio de plantilla de certificados ya emitidos (siempre por reemisión).

## 2. Flujos (funcional)

- **F1** Al emitir, el sistema resuelve la plantilla publicada (override, tipo o integrada), la guarda por referencia en el snapshot y genera el PDF con los valores del alumno.
- **F2** El director pide la vista previa de un borrador: PDF o PNG con marca de agua "VISTA PREVIA", datos de ejemplo (nombre largo incluido) y QR a `/verificar/EJEMPLO`.
- **F3** Al guardar o publicar un texto con marcadores inválidos, el sistema lo rechaza indicando cuál.
- **F4** Si el texto no entra en su caja, el sistema reduce la fuente hasta el mínimo de la plantilla; si aun así no entra, rechaza guardar el borrador.
- **F5** Si la plantilla numera, el certificado recibe el siguiente número de su contador; reemitir conserva el número; revocar no lo libera.

Criterios de aceptación:

- Dado el texto `Se certifica que {{alumno}}, DNI {{dni}}, completó {{carrera}}`, cuando se emite, entonces el PDF contiene el nombre, el documento completo y el nombre de la carrera en el lugar de los marcadores.
- Dado un texto con `{{foo}}`, cuando se guarda, entonces 400 `CertificatePlaceholderUnknownException` con el nombre del marcador; `{{curso}}` en una plantilla de carrera, o `{{numeroRegistro}}` con `registry_mode = NONE`, también 400.
- Dado un valor del alumno con llaves (`{{codigo}}` como apellido), entonces se imprime literal, sin reinterpretarse.
- Dado un nombre de 80 caracteres, cuando se renderiza, entonces se parte en líneas sin cortar fuera de la caja y sin lanzar excepción; una palabra más larga que el ancho se corta con guion.
- Dado un nombre con caracteres no latinos, entonces se renderiza con la fuente embebida elegida sin `IllegalArgumentException`.
- Dada una plantilla con registro por año, cuando se emiten dos certificados de carrera en 2026, entonces reciben `0000001/2026` y `0000002/2026` (7 dígitos, barra, año); dos emisiones concurrentes nunca repiten número; un certificado de curso usa su propio contador.
- Dado un certificado revocado, entonces su número no se reasigna; dada una reemisión, entonces recibe el número siguiente (el índice único impide repetir el original).
- Dado el marcador `{{cargaHoraria}}` y un curso con `durationHours = 40`, entonces el PDF dice `40`; el nombre sale como `APELLIDO, NOMBRE` y el DNI con puntos.
- Dado un certificado emitido con la versión 1 y publicada luego la versión 2, cuando se borra el PDF del volumen y se descarga, entonces se regenera con la versión 1 y el hash coincide con el guardado en la emisión inicial o se actualiza con `WARN`.
- Dado el borrador, cuando se pide la vista previa, entonces la respuesta es `no-store`, lleva marca de agua y solo la puede pedir el `DIRECTOR`.
- Las firmas aparecen estampadas en el PDF emitido y en la vista previa, y no existe ningún otro camino que las exponga.

## 3. Patrones de diseño usados

- **Template Method / pipeline de capas** en `CertificatePdfRenderer`: orden fijo fondo, imágenes, texto, firmas, QR, código; cada capa es un `CertificateLayer` (Strategy) para probarlas por separado.
- **Interpreter simple** `PlaceholderTemplate` (parseo una sola vez a tokens `Literal | Placeholder`): valida marcadores y los resuelve sin `String.replace` encadenado, de modo que un valor nunca se reinterpreta.
- **Value Object** `TextBlockLayout` (líneas ajustadas y tamaño de fuente final) producido por `TextLineWrapper`, que mide con `PDType0Font.getStringWidth`.
- **Ports & Adapters**: `CertificateRegistryAllocator` (puerto) con adaptador JPA que usa `SELECT ... FOR UPDATE` sobre la fila del contador; aísla la concurrencia.
- **Reutiliza tal cual** el Strategy `GraduationSource` y el `CertificateCode`/`QrMatrixFactory` de 21.1.

## 4. Contrato

- Snapshot: `CertificateSnapshot` gana `templateVersionId` (o `builtin:1`), `registryNumber`, `cargaHoraria` y los valores resueltos de los marcadores.
- `graduation_certificate.registry_number` (nullable).
- `certificate_registry_counter(kind, year NULL, last_value)`, `UNIQUE (kind, year)`; siempre por año. `graduation_certificate` gana un índice único sobre (`kind`, año, `registry_number`): sin duplicados ni saltos.
- `POST /certificate-templates/{id}/versions/{versionId}/preview?format=pdf|png` → `application/pdf` o `image/png` (96 dpi, `PDFRenderer` de PDFBox, sin dependencia nueva); `DIRECTOR`; fila de matriz.
- `POST /certificate-templates/preview` con un cuerpo de borrador sin guardar (para el editor en vivo de 21.F5): mismo formato de salida, límite de 5 pedidos por segundo por usuario.
- Los endpoints de vista previa de 21.3 pasan a renderizar con la plantilla vigente.

## 5. Servicios de dominio

```
render(definition, snapshot, code, url, preview):
  doc = newPage(definition.pageFormat)
  layers.forEach(layer -> layer.draw(doc, definition, snapshot))   // fondo, imágenes, texto, firmas, QR, código
  if preview: drawWatermark(doc)

validateBody(text, kind, registryMode):
  tokens = PlaceholderTemplate.parse(text)        // lanza CertificatePlaceholderUnknownException
  tokens.forEach(requireAllowed(kind, registryMode))

fit(text, box, font, size, minSize, sample): TextBlockLayout   // reduce de a 0,5 pt; sin entrar -> CertificateTextOverflowException
allocateRegistry(kind, mode, year): String                       // dentro de la transacción de emisión
```

Al publicar se hace una pasada de `fit` con el peor caso (nombre de 80 caracteres, título de 120) y se rechaza si desborda.

## 6. Repositorios / excepciones

`CertificateRegistryCounterRepository` (bloqueo pesimista). Excepciones: `CertificatePlaceholderUnknownException`, `CertificatePlaceholderNotAllowedException`, `CertificateTextOverflowException`, `CertificateTemplateAssetMissingException`.

## 7. Migración

Migración a definir al implementar (otros agentes crean migraciones; verificar `origin/develop` y `origin/master`): `graduation_certificate.registry_number`, tabla `certificate_registry_counter`. Recursos `fonts/NotoSerif-Regular.ttf` y `NotoSerif-Bold.ttf` (OFL; confirmado por el default aceptado de la pregunta 15).

## 8. Observabilidad

`INFO` `graduation_certificate_registry_allocated id, kind, year, value`; `WARN` al regenerar con plantilla guardada; `ERROR` si falta un asset de una versión usada (`CertificateTemplateAssetMissingException`, con id de versión y asset). Contador `certificate.render.duration` para detectar renders lentos.

## 9. Tests

Unitarios: `PlaceholderTemplateTest` (`unknownPlaceholderIsRejected`, `courseMarkerInProgramTemplateIsRejected`, `registryMarkerRequiresNumbering`, `valuesContainingBracesAreNotReinterpreted`), `TextLineWrapperTest` (`longNameIsWrappedInsideBox`, `veryLongWordIsHyphenated`, `fontShrinksDownToMinimum`, `overflowBeyondMinimumFails`, `nonLatinTextDoesNotFail`), `CertificatePdfRendererTest` (`backgroundPdfIsImportedAsForm`, `signatureImageIsStamped`, `qrKeepsPositionFromTemplate`, `previewHasWatermarkAndExampleQr`, `landscapeAndPortraitProduceExpectedPageSize`).
Integración: `CertificateTemplateRenderIntegrationTest` (`issuedCertificateUsesPublishedTemplate`, `regenerationUsesStoredTemplateVersion`, `publishingNewVersionDoesNotChangeIssuedCertificate`, `concurrentIssuesNeverRepeatRegistryNumber`, `reissueGetsNextRegistryNumber`, `revokedNumberIsNotReused`, `previewRequiresDirector`, `previewResponseIsNotCached`), filas de matriz.

## 10. Verificación

- [ ] Abrir a mano un PDF emitido con fondo, logo, sello y dos firmas; escanear el QR.
- [ ] Imprimir en A4 y comparar contra el certificado real (calibrar posiciones).
- [ ] CI local completo.
- [x] DoR resuelto el 30-oct (preguntas 13 y 16 del plan). Formato de número `NNNNNNN/AAAA`, sin `fieldsOnly`. Regla: no reproducir la marca de la Cámara Argentina en ningún texto, fondo o sello de ejemplo.
