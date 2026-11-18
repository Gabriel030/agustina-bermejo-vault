---
estado: mockup aprobado (6-nov-2026, Gabriel)
version: v7
artifact: https://claude.ai/artifact/34pPYuHM8Ysg1iemq4rbiM
html: Plataforma · Módulos v7.html
reemplaza: v6 (catálogo inventado; revisión de ux-advisor)
---
# Plataforma · Módulos v7

Rehecho sobre el código real (`FeatureCode`, `PlatformFeatureController`, `BillingModeStateMachine`, spec 19 E19-01/02/08/09/10).

- Catálogo real: 8 códigos (BILLING con modo; FISCAL_INVOICING, 3 medios de pago, BILLING_NOTIFICATIONS, EXTERNAL_BILLING bloqueado, ANALYTICS). Dos grupos planos: Cobros y pagos (6 dependientes de Facturación, "No disponible · Necesita Facturación completa") y Reportes y estadísticas.
- Un solo instituto (infra separada): entra directo a la lista. Sin lote: cada interruptor abre un diálogo con tabla Hoy / Nuevo / Diferencia, Motivo 5–500 con contador y Confirmar (PUT con If-Match). Conflicto 409 STALE_FEATURE_VERSION: "Ver estado actual" conservando el motivo.
- Facturación: Apagada / Calcula sin cobrar / Completa (nombres decididos por el orquestador; la spec se actualiza). "Completa" deshabilitada con "Requiere el proceso de corte" (E19-10). Desde Completa hacia abajo: asistente de 2 pasos (preflight con tarjetas de impacto, token de 15 min, recálculo si vence). Tabla comparativa ✓/—. Medios de pago: dos niveles (dueño habilita, Director prende).
- Historial de cambios paginado con filtros de columna estilo Excel (módulo, actor, cambio).
- Control "solo mockup" Catálogo real (8) / futuro (30, ilustrativo): activa índice, chips, colapsables y buscador.
- Dirección B plana, claro/oscuro, íconos lucide, 1440 y 390.

Pendiente tras revisión ux-advisor: filtro de Fecha en historial; filtros en móvil como único botón "Filtros"; 25 filas por página; countdown vivo del preflight.
