---
estado: mockup en revisión
fecha: 2026-11-05
artifact: https://claude.ai/artifact/34pPYuHM8Ysg1iemq4rbiM
html: "Plataforma · Módulos v4.html"
---
# Plataforma · Módulos (v4)

Reemplaza a la v3 (rechazada por "fea" y por no escalar). Nunca aprobado. Una sola propuesta (la A de la v3) más vistas Comparar, Auditoría y Director.

## Qué cambió respecto de la v3
- **Doble estilo**: selector "Estilo" en la barra solo mockup (Dirección B plana por defecto / Vidrio Líquido), todo por variables CSS; tokens B de la spec 26-A (con correcciones G0).
- **Acción destructiva** (bajar Facturación con impacto > 0): botón destructive + confirmación tipeando el nombre del instituto; el primario queda solo para activar.
- **Pedido pendiente al Director** (E1): tag "Aprobación pendiente" en la fila de Facturación y banner con el pedido abierto (Ver el pedido / Cancelar pedido).
- **Pantalla del Director**: Hoy/Nuevo/Diferencia + consecuencias + aprobar / rechazar con motivo. Aprobar no activa.
- **Stepper de 3 pasos** hacia Completa (elegir, pedir aprobación, activar), vigencia 48 h visible; 2 pasos para el resto.
- **Conflicto de versión**: vuelve al paso 1 con el valor fresco, diff recalculado y motivo conservado.
- **Estados**: skeleton de catálogo y de tarjetas de impacto, error con reintento, falla 500 con reintento, sin permiso 403.
- **Switches reversibles**: toast con "Deshacer"; auditoría marca "sin motivo (cambio reversible)". Advertencia (no bloqueo) al apagar la pasarela (E3). Precios ocultos en Espejo (E4).
- **Lista**: filtro por estado (Todos / Activos / Apagados / Requiere facturación), "x de y activos" por familia, encabezados colapsables, Facturación fija como "Módulo principal", catálogo por defecto de 30, filas con el patrón del repo (`rounded-2xl px-4 py-3`, `flex flex-col gap-1`, ChevronRight, hover neutral distinto del activo).
- **Diferencia con valor**: "148 cuotas se frenan", "Los precios pasan a visibles".
- **Auditoría**: filtros en el encabezado de cada columna (instituto, módulo, actor, fecha), paginada de a 50. En móvil los filtros se apilan arriba.
- **Accesibilidad**: targets de 44 px, radios nativos (flechas), switches con `role=switch` y motivo en `aria-describedby`, toasts en región viva, flechas arriba/abajo en la lista, foco conservado al re-renderizar, fuentes mínimas de 12 px.
- Contexto de instituto como subtítulo del h1; el modo de facturación aparece solo en el bloque principal. "Primer Director" accesible en móvil desde la barra superior.
- Barra "solo mockup" colapsable (`details`), cerrada por defecto, con las vistas y escenarios.
- Quitada la propuesta B; C pasó a "Comparar" de solo lectura, oculta en pantallas chicas con mensaje.

## Decisiones aplicadas
E1 (segundo aprobador: Director del instituto, aprueba y no activa), E3 (advertencia al apagar el último medio digital), E4 (precios ocultos también en Espejo).

## Pendiente
Revisión de Gabriel. Verificar el estilo Vidrio Líquido contra el catálogo real cuando exista 26.D.
