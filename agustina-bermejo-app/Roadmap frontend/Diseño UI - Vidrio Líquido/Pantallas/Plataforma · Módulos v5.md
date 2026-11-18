---
estado: mockup en revisión
version: v5
artifact: https://claude.ai/artifact/34pPYuHM8Ysg1iemq4rbiM
html: Plataforma · Módulos v5.html
reemplaza: v4 (rechazada: demasiadas cosas, sin guardar/confirmar, no intuitiva)
---
# Plataforma · Módulos v5

Rehecho desde cero con el principio "una cosa por pantalla, obvio dónde hacer clic". Lo que se quitó de la pantalla principal: filtros, familias plegables, detalle lateral, auditoría y comparar (queda un enlace secundario "Historial de cambios").

## Camino A: tarjetas con barra de cambios
1. Elegir instituto: tarjetas grandes con buscador (un paso previo, no un filtro).
2. Facturación como tarjeta destacada con 3 opciones en castellano llano (Apagado / Modo prueba / Completo), cards radio. Debajo, grilla de tarjetas de módulos con buscador chico. Elegí buscador + grilla (y no pestañas) porque escala a 30 módulos sin agregar un nivel de navegación.
3. Tocar un interruptor no guarda: aparece la barra fija "Tenés N cambios sin guardar — Descartar | Guardar cambios". Al guardar, diálogo con el resumen en lenguaje común y "Confirmar y guardar".
4. Completo no usa la barra: lleva a una pantalla aparte con consecuencias y "Pedir aprobación al Director" (decisión E1: el Director aprueba, no activa; luego el dueño activa dentro de 48 h).

## Camino B: asistente
Instituto, Módulos, Revisar y guardar. Mismo contenido, un botón principal por paso (Siguiente / Guardar cambios).

## Decisiones aplicadas
- E1 aprobación del Director para Completo. E3 advertencia (no bloqueo) al apagar el último medio de pago digital. E4 precios ocultos en Modo prueba (se dice en la tarjeta).
- Dirección B plana (borde, sin blur ni degradé); Vidrio Líquido solo en el selector "solo mockup".
- Estados: cargando, error con reintento, sin permiso. Claro y oscuro; 1440 y 390 px.

## Fuentes de patrones
- Barra de cambios sin guardar con Guardar/Descartar: Shopify Polaris, Contextual Save Bar (polaris-react.shopify.com/components/deprecated/contextual-save-bar) y App Bridge Save Bar API (shopify.dev/docs/api/app-bridge-library/apis/save-bar).
- Mensajes de guardado y no deshabilitar el botón de guardar: GitHub Primer, patrón Saving (primer.style/product/ui-patterns/saving).
- Probar antes de cobrar de verdad (modo prueba vs. activo, con requisitos de activación): documentación de Stripe, "Set up your account" (docs.stripe.com/get-started/account/set-up).
No se pudieron verificar Vercel, Slack ni Notion (la búsqueda no devolvió resultados).
