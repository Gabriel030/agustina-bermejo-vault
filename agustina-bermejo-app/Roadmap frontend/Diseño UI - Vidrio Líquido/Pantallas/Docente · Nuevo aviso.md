---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Docente
rol: Docente
archivo original: Docente · Nuevo aviso.html
artifact: https://claude.ai/artifact/8Yau8LWhodqNWa7d31mYV6
diseño: Vidrio Líquido 2.0
estado: mockup aprobado
---

# Docente · Nuevo aviso

Alta y edición de un aviso de comisión. Reemplaza la sección «Dialog de alta y edición»
de [[Docente · Avisos]], que describía un modal: el usuario decidió que un flujo largo va
en wizard de página propia, no en modal. Implementado en
[[Fase 5.5 - Frontend, alta y edición]].

El Artifact trae **cuatro pantallas** conmutables desde la barra gris de arriba (que es
andamiaje del mockup, no producto) y un toggle claro/oscuro: paso 1 Destinatarios, paso 2
Mensaje, edición en página plana, y la variante de curso suelto.

## Por qué dos pasos y no tres

«Cuándo se envía» y «hasta cuándo se muestra» se aceptan por default en la enorme mayoría
de los avisos. Un paso propio para ellos le cobra al caso frecuente —«cambio de aula,
toda la comisión, ahora»— el costo del caso raro. Van colapsados en una línea dentro del
paso 2, y el aviso típico queda en abrir → Siguiente → escribir dos campos → Publicar.

## Qué se descartó del diseño original

- **El modal.** Ver el criterio en [[Componentes - Vidrio Líquido]].
- **El paso de resumen.** Repetir el título y el cuerpo recién escritos entrena a
  saltearlo; se reemplazó por una tira con lo que *no* está a la vista (alcance real,
  instancias sin corregir, fecha resuelta, re-notificación).
- **El wizard para editar.** La edición es página plana, como `CursoEditarDatos`.
- **El paso 1 en curso suelto.** Sin esquema de evaluación no hay nada que segmentar.

## Revisión ux-advisor

Nueve hallazgos, todos incorporados salvo dos: mover Categoría después del Mensaje
(menor, y contradecía el orden ya aprobado) y separar el refactor de `RosterSegmento`
como ítem aparte (se hizo dentro de la misma fase). El informe también detectó dos bugs
reales del código ya mergeado: el CTA muerto del `EmptyState` en la Fase 5.4 (corregido
en la 5.5) y el `Stepper` roto de `CursoWizard`, que pasa un índice donde el componente
espera una key (de la Fase 10.5, queda como deuda).

## Código fuente

Vive en [[html/Docente · Nuevo aviso.html]] — no se duplica acá.
