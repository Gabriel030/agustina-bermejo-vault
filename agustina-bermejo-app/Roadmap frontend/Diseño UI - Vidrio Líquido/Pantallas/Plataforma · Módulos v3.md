---
estado: mockup en revisión
fecha: 2026-11-05
artifact: https://claude.ai/artifact/34pPYuHM8Ysg1iemq4rbiM
html: "Plataforma · Módulos v3.html"
---
# Plataforma · Módulos (v3, tres propuestas)

Reemplaza las dos versiones rechazadas (tarjeta única de Facturación con radios + lista "Depende de"). Nunca aprobado.

- **A · Lista densa + panel de detalle** (recomendada por ux-advisor): selector de instituto + banner de contexto siempre visible; lista agrupada con búsqueda y familia para 30+; detalle con modos Apagada/Espejo/Completa, "Qué se apaga con esto", historial.
- **B · Por instituto**: tarjetas de institutos, carril de modos de Facturación, resto de módulos en acordeones por familia con switches.
- **C · Matriz módulos × institutos**: comparar; editar abre panel lateral. En móvil degrada a lista.
- Confirmación compartida: Hoy/Nuevo/Diferencia, consecuencias (impacto, dependientes), segundo aprobador (Director: pendiente/aprobada/vencida), motivo 5-500, conflicto de versión (quién/cuándo), vista previa vencida.
- Barra "solo mockup": catálogo 5/30, escenario al aplicar, estado de aprobación, tema.
- Fricción proporcional: reversibles se aplican directo; solo cambios de Facturación pasan por la pantalla de confirmación; Espejo→Completa exige aprobación de la Dirección (E1). Advertencia (no bloqueo) al apagar la pasarela (E3). Precios ocultos en Espejo (E4).

Investigación: LaunchDarkly (aprobaciones por entorno, change history), Unleash (change requests, cuatro ojos: crear/aprobar/aplicar), Stripe (modo test/live separados), Odoo (advertencia de dependientes al desinstalar), Atlassian/Shopify (confirmación al desinstalar, retención), Salesforce (add-ons como licencias).
