---
estado: mockup en revisión
version: v6
artifact: https://claude.ai/artifact/34pPYuHM8Ysg1iemq4rbiM
html: Plataforma · Módulos v6.html
reemplaza: v5 (5 críticos de ux-advisor, recomendación A′)
---
# Plataforma · Módulos v6

Un solo camino (se eliminó el asistente B y el selector de caminos): instituto (tarjetas con "N de M módulos activos" + buscador) → configurar → barra de cambios → confirmar.

- Módulos como lista de ajustes: 6 categorías en castellano llano (Cobros y pagos, Estudios y cursadas, Comunicación con alumnos, Reportes y estadísticas, Conexiones y accesos, Certificados y trámites), cada una con ícono, línea de para qué sirve, contador "N de M activos", indicador de cambios sin guardar, colapsable y "Activar/Apagar todos" (nunca en Cobros y pagos, donde vive lo que depende de Facturación). Índice lateral en desktop, chips con scroll en móvil. El buscador muestra la categoría de cada resultado. Filas de ≥56 px con nombre, una línea y Switch; un solo texto de estado por fila.
- Facturación: única tarjeta destacada; 3 opciones (Apagado / Calcula sin cobrar / Completo) + tabla ✓/— (¿cobra? / ¿ve precios? / ¿emite cuotas?). "Cambiar a Completo →" va a la pantalla de consecuencias (E1). Completo bloqueado: motivo visible y aria-disabled focusable.
- Barra fija "Tenés N cambios sin guardar — Descartar | Guardar cambios" (siempre guarda switches). Descartar: confirmación si N≥3, si no toast con Deshacer.
- Resumen al guardar: tabla Módulo | Hoy | Nuevo agrupada en Se activan / Se apagan / Cambia el modo; advertencia E3 arriba (último medio de pago digital: advierte, no bloquea).
- Salir con cambios: siempre diálogo Guardar / Descartar / Seguir editando.
- Accesibilidad: role=switch en el botón, aria-live, barra como región, aria-checked.
- Pendiente de verificar: nombres de categoría contra ModulesController / spec 19 (no leídos por presupuesto).
