# Auditoría P4a (L7): AD-10 Facturación y AD-11 Cargar comprobante

Fecha: 2026-11-05. Fuente: `origin/develop` tras `git fetch` (no se corrió la UI, vitest ni Maven). Facturación está pausada (fuera del MVP): se audita para tener el backlog listo al reactivarla. Ruta: `features/billing/routes.jsx:38-39` (roles administrativo y director). Antes de empezar se verificó que no existía nota de P4a ni IDs `FS-` en la Épica 28; los IDs `FS-xx` son propuestos y el volcado a Épica 28 queda pendiente.

Archivos: `frontend/src/pages/AdministrativoFacturacion.jsx` (703 líneas, 3 pestañas: Estado de cuenta, Comprobantes, Para contactar), `AdministrativoCargarComprobante.jsx` (360 líneas, wizard de 2 pasos + resultado). Hooks: `hooks/useBilling.js:96-151`. Tests: `AdministrativoFacturacion.test.jsx` (cobro en efectivo muy cubierto), `AdministrativoCargarComprobante.test.jsx` (12 casos).

## Lo que está bien (no tocar)
Textos de usuario en castellano; sin edición inline; estados cargando/vacío para estado de cuenta; error de deuda con `role="alert"` y Reintentar (`AdministrativoFacturacion.jsx:418-425`); `aria-expanded`/`aria-controls` en filas; idempotencia y "no pudimos confirmar" en AD-11; tab y alumno en la URL; botón de carga deshabilitado con tooltip (`:248-268`); `ContactListTab` ya usa filtros Excel y `Paginador` (`ContactListTab.jsx:57-97,222`).

## Hallazgos

| ID | Sev. | Evidencia | Hallazgo y cambio propuesto | Mockup |
|---|---|---|---|---|
| FS-P4a-01 | Alta | `AdministrativoFacturacion.jsx:543-564` | La bandeja de Comprobantes no maneja error: si `GET /bank-transfer-receipts` falla, `comprobantes` es undefined y se muestra "Sin comprobantes pendientes" (falso vacío; el staff creería que no hay nada que revisar). Cambio: leer `isError` y mostrar estado de error con Reintentar (patrón `:418-425`). | No |
| FS-P4a-02 | Alta | `:603-624`, `:572-591` | "Aprobar" acredita el pago con un solo click, sin confirmación ni resumen. La tarjeta no muestra monto, nº de operación, fecha de transferencia ni cuotas cubiertas (solo tipo y período). Cambio: diálogo de confirmación con monto, operación, cuota(s) y archivo, y mostrar esos datos en la tarjeta. Depende de qué campos trae `BankTransferReceiptResponse` (no verificado). Abrir decisión: si quien cargó puede aprobar su propio comprobante (hoy solo hay una nota informativa, `:580-584`). | Sí |
| FS-P4a-03 | Alta | `AdministrativoCargarComprobante.jsx:231-232,290-291` | Si `useLegajoAlumno` falla (alumno inexistente o sin permiso) `student` queda undefined y `isLoading \|\| !student` mantiene el Skeleton para siempre; el `isError` de la línea 292 solo cubre el overview y nunca se alcanza. AD-10 sí lo maneja (`:283,378`). Cambio: tratar el error del legajo con mensaje y enlace de vuelta a Facturación. | No |
| FS-P4a-04 | Media | `:542-643`, `useBilling.js:126-131`, `BankTransferReceiptController.java:55-59` | La cola de comprobantes es una lista de tarjetas sin paginación, búsqueda, orden ni filtros (front y back devuelven todo). Con volumen real no escala y no cumple `components.md` (`DataTable` con filtro Excel + `Paginador`). Cambio: back paginado con orden "más antiguos primero"; front con `DataTable` (alumno, programa, origen, fecha) o lista paginada; cruza con MS-09 y con I-02/I-09 (alertas de comprobantes) de la Épica 28. | Sí |
| FS-P4a-05 | Media | `:476-533` | Modal de rechazo: `<label>` sin `htmlFor`/`id` (`:509-519`), error sin `aria-describedby`, mensaje crudo `e?.message` (`:490`), `onClose(true)` sin toast de éxito. Ya existe `ModalMotivo` (`components.md:85`). Cambio: reutilizar `ModalMotivo` o asociar label/error, toast "Comprobante rechazado" y traducir códigos de error. | No |
| FS-P4a-06 | Media | `:384-390,286,393-414` | Buscador de alumno: input sin label ni `aria-label`, sin combobox (`Command`+`Popover` del catálogo), sin error de `useAlumnos` (solo cargando/sin resultados), sin pista de "mínimo 2 caracteres" (`:298`), lista sin tope. Cambio: combobox accesible con navegación por flechas, hint, estado de error. | No |
| FS-P4a-07 | Media | `:98-182,184-228` | Cuotas con `Table` armada a mano: sin orden ni filtro por estado/vencimiento (un alumno con carrera tiene muchas cuotas y varias inscripciones). Cambio: `DataTable` con `meta.filterable` en Estado y filas expandibles (`renderExpanded` ya existe en el componente). | No |
| FS-P4a-08 | Media | `AdministrativoCargarComprobante.jsx:174-187,323` | Accesibilidad del wizard: al cambiar de paso o terminar no se mueve el foco ni se anuncia (la tarjeta de éxito no tiene `role="status"`); `onStepClick` vuelve siempre a "datos" aunque se clickee el paso activo. Cambio: foco al encabezado del paso y `role="status"` en el resultado. | No |
| FS-P4a-09 | Baja | `AdministrativoFacturacion.jsx:240-246,351` | Si las cuotas pendientes mezclan monedas, `outstandingDebtOf` devuelve null y el bloque "Deuda" desaparece sin explicación; tampoco hay indicador de "sin deuda". Cambio: mostrar "Sin deuda" o la deuda por moneda. | No |
| FS-P4a-10 | Baja | `:656` | `useContactList({ size: 1 })` se dispara en cada carga de la página solo para el contador de la pestaña (y `ContactListTab` repite la consulta con otros parámetros). Cambio: consulta de conteo liviana o diferir hasta abrir la pestaña. | No |
| FS-P4a-11 | Baja | `AdministrativoCargarComprobante.jsx:170-171,184` | La hora de "Cargado por X el ..." se calcula con `new Date()` del navegador en cada render y se combina con `draft.transferDate`; no es la hora registrada por el servidor. Cambio: usar `createdAt` de la respuesta. | No |
| FS-P4a-12 | Baja | `:568-636` | La tarjeta del comprobante no enlaza al estado de cuenta del alumno para revisar la cuota antes de aprobar (hay que buscar al alumno a mano). Cambio: enlace `?alumno=<id>` (requiere confirmar que la respuesta trae `studentId`, no verificado). | No |

## Tests faltantes (sin ID propio, entran al paquete de implementación)
- AD-10 (verificado con grep en el test): no hay casos para rechazar un comprobante (motivo vacío, éxito, error), aprobación exitosa, error de la lista de comprobantes (FS-P4a-01), buscador (mínimo 2 caracteres, "Sin resultados", error), "Sin inscripciones", cancelación pedida por `location.state.cancelInvoiceId` (`:304-311`) ni la pestaña "Para contactar" dentro de la página.
- AD-11: no hay caso de legajo fallido (FS-P4a-03) ni de base `/director` (`:226`).

## Cruce con Épica 28
Sin duplicados: no hay ítems de AD-10/AD-11 (Facturación staff). Solapan parcialmente I-02/I-09 (alertas y cola de comprobantes en inicios) y MS-09 (orden y antigüedad de colas): FS-P4a-04 debe coordinarse con ellos. FA-xx es facturación del alumno y no aplica.

## Dependencias y cola
Todo depende de reactivar facturación (Q5 de la spec). Con prioridad si se activa: FS-P4a-01, 02 y 03 (corrección y seguridad operativa). Los que piden mockup (02 y 04) esperan diseño con `ux-advisor`.

## No verificado
Contenido de `BankTransferReceiptResponse` (campos monto, operación, `studentId`), comportamiento visual real, y `InvoiceDetail`/`CashPaymentDialog`/`StudentPaymentsCard`/`CancelInvoiceDialog` (componentes compartidos, fuera del alcance de P4a salvo uso).
