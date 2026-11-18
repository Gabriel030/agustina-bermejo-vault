---
proyecto: agustina-bermejo-app
tipo: fase
estado: diseñada (espera mockups M2, M3, M4)
---

# Fase 21.F2 — Front: pantalla de staff "Certificados de egreso"

Parte de [[Plan de implementación - Certificados de egreso]]. ~90k tokens. **No se codifica sin los mockups M2, M3 y M4 aprobados.** Si 21.4 no está mergeada, se entrega sin revocar/reemitir y el diálogo M4 queda para una rebanada posterior (ver 6).

## 1. Depende de

[[Fase 21.3 - Egresados elegibles, vista previa y lote]] (lista, vista previa, lote) y, para revocar/reemitir, [[Fase 21.4 - Revocación, reemisión, aviso y Mis certificados]]. Descarga masiva: fuera de alcance (pregunta 12 resuelta el 29-oct: sin ZIP de PDFs).

**Valor:** staff ve a quién le falta el certificado, lo previsualiza y emite uno o varios sin salir de una pantalla.

## 2. Flujos

1. Menú de staff → "Certificados de egreso" (ADMINISTRATIVO y DIRECTOR).
2. Tabs **Carreras** / **Cursos** (`Tabs` segmentados) y una tercera **Emitidos**. Filtros: carrera o curso, rango de fecha de egreso, estado, búsqueda.
3. Tabla con: alumno, documento, carrera/curso, fecha de egreso, estado (`StatusPill`: Pendiente, Emitido, Revocado, Con deuda), acciones por fila (Vista previa, Emitir, Descargar, y para el director Revocar / Reemitir).
4. Selección múltiple de filas **Pendientes** y botón "Emitir seleccionados (N)"; diálogo de confirmación; al terminar, resumen por ítem (emitidos, ya emitidos, no elegibles con motivo).
5. Vista previa: `Dialog` con el PDF embebido (o nueva pestaña) y botón "Emitir".

Criterios de aceptación:

- Dado un egresado pendiente, cuando staff abre la vista previa, entonces ve el PDF con marca de agua y no se crea nada.
- Dado un lote con un ítem que falla, entonces los demás se emiten y el resumen lista cada resultado en castellano; el error no se muestra como párrafo inline sino con `toast` + resumen.
- Dado un egresado con deuda, la fila está deshabilitada con tooltip "Tiene cuotas impagas".
- Dado `ADMINISTRATIVO`, no ve Revocar ni Reemitir.
- Lista vacía: `EmptyState` "No hay egresados pendientes".
- UI con poco texto: título corto, estados con `StatusPill`, explicaciones en tooltips.
- Tabla con `DataTable` (TanStack v8), filtros tipo Excel; en móvil modo tarjeta.

## 3. Patrón de diseño

Hooks de TanStack Query por recurso (`useEligibleGraduates`, `useIssuedCertificates`) y mutaciones (`useIssueBatch`, `useRevokeCertificate`, `useReissueCertificate`) que invalidan las consultas; estado de selección local en un hook `useRowSelection`. Sin patrón GoF adicional.

## 4. Componentes a usar

| Bloque | Componente |
|---|---|
| Página | `PageContainer` (título + acción principal) |
| Tabs | `Tabs` [ui] (segmentados) |
| Tabla | `DataTable` con `ColumnFilter`, `GlassCard` |
| Estado | `StatusPill` |
| Acciones | `Button`, `DropdownMenu` (acciones por fila), `Checkbox` |
| Confirmaciones | `Dialog`; motivo de revocación/reemisión con `ModalMotivo` (requerido) |
| Vacío / carga / error | `EmptyState`, `Skeleton`, `toast` |
| Filtros de fecha | `MonthPicker` si alcanza; si no, `Input` de fecha |
| Tooltip | `Tooltip` |

Sin componentes nuevos salvo `CertificateBatchResultList` (lista de resultados por ítem), justificado por no existir una lista de resultados de lote reutilizable.

## 5. Tests

`GraduationCertificatesPage.test.jsx`: `listsPendingGraduatesByTab`, `disablesRowWithDebt`, `previewOpensWithoutIssuing`, `batchIssueShowsPerItemResult`, `administrativeDoesNotSeeRevoke`, `directorCanRevokeWithRequiredReason`, `emptyStateWhenNothingPending`.

## 6. Verificación

- [ ] Con datos demo: emitir uno y un lote, descargar, revocar y reemitir como director.
- [ ] Mockups M2-M4 aprobados por `ux-advisor`; `npm run lint`; CI local completo.
- [ ] Rebanadas posibles (valor por PR): (a) lista + emitir individual + vista previa; (b) lote; (c) revocar/reemitir.
