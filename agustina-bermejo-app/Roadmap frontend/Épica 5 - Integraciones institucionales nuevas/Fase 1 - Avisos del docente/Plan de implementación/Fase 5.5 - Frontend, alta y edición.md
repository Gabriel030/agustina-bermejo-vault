---
proyecto: agustina-bermejo-app
tipo: spec por feature
fase: 5.5
estado: implementado — el formato cambió de Dialog a wizard en página
---

# Fase 5.5 — Frontend: alta y edición de un aviso

## Depende de

[[Fase 5.4 - Frontend, hub y tabla]] — el botón «Nuevo aviso» y las acciones ya existen
sin comportamiento.
[[Fase 5.2 - Segmentación de destinatarios]] y [[Fase 5.3 - Envío programado]] del lado
del backend: sin sus endpoints, el formulario no tiene qué mostrar.

**Queda sin resolver al terminar**: nada de esta pantalla. Es la última del lado del
Docente.

## Flujos de usuario (spec funcional)

### El Docente escribe un aviso

Abre el wizard y completa, **en dos pasos**: paso 1 Destinatarios; paso 2 Categoría →
Título → Mensaje, con «cuándo se envía» y «hasta cuándo se muestra» colapsados en una
línea («Se envía ahora · Se muestra siempre — Cambiar fechas»), porque se aceptan por
default en la enorme mayoría de los avisos.

### Por qué Destinatarios va primero

**A quién le escribís cambia cómo escribís.** Es el modelo del correo (Para → Asunto →
Cuerpo), que todo docente ya tiene instalado. Y es la única forma de mostrar el aviso de
privacidad mientras redacta: si eligiera la audiencia al final, el texto ya estaría
escrito.

### El aviso de privacidad, que es el microcopy más importante de la feature

Cuando hay un subconjunto seleccionado, debajo del Mensaje aparece:

> Solo lo ven los 5 alumnos que elegiste. No hace falta aclarar a quién le hablás —
> escribile directo.

El motivo: el docente viene de una herramienta donde **solo podía emitir a todos**, así
que el vocativo («Chicos que no entregaron los TPs:») era la única manera de dirigirse a
un subgrupo. Ahora el direccionamiento es estructural, y ese vocativo no solo sobra:
**daña**. El alumno lee una frase que suena a escarmiento público sin saber que solo la
vieron él y cuatro más.

### Criterios de aceptación

- **Dado** que abro el wizard, **entonces** el paso 1 está en «Toda la comisión» con su
  conteo, de modo que el aviso simple se despacha con un «Siguiente» sin leer nada.
- **Dado** que elijo un segmento con parámetros, **entonces** aparecen los chips de
  instancias y el selector `alguno`/`todos`, y debajo la frase armada en castellano.
- **Dado** que cambio cualquier parámetro, **entonces** el conteo se actualiza; mientras
  recalcula muestra el número anterior atenuado, **nunca** un spinner.
- **Dado** un segmento que no alcanza a nadie, **entonces** Publicar queda deshabilitado
  y el mensaje explica que ningún alumno cumple.
- **Dado** un segmento de 1 alumno, **entonces** se lo nombra y se sugiere hablarlo
  directo, pero **se puede** publicar igual.
- **Dado** que elijo «Programar…», **entonces** el botón pasa a decir «Programar envío» y
  el hint dice la fecha resuelta en palabras con la zona.
- **Dado** que edito un aviso **ya enviado**, **entonces** Destinatarios es de solo
  lectura y el botón dice «Guardar y volver a notificar».
- **Dado** que edito un aviso **programado**, **entonces** Destinatarios es editable y el
  botón dice «Guardar cambios».
- **Dado** que la publicación falla, **entonces** la página **queda con el texto intacto**
  y sale un toast de error.
- **Dado** que salgo con texto escrito, **entonces** un diálogo de confirmación lo avisa
  — en página propia no existe el «Esc cancela» que daba el modal.
- **Dado** un curso suelto, **entonces** Destinatarios es una línea de solo lectura, no
  un selector.

## Patrón de diseño usado

**Wizard en página con `Stepper`, no `Dialog`** — patrón de `NuevoAlumno.jsx` y
`CursoWizard.jsx`. El Documento maestro reserva el modal para confirmaciones sí/no, y a
375px con el teclado virtual abierto un formulario largo en modal es el peor contenedor
posible. El `Dialog` queda sólo para el borrado y para la consulta de destinatarios, que
son de un paso.

**Secciones compartidas, dos composiciones.** `SeccionDestinatarios` y `SeccionMensaje`
son los mismos componentes en las dos pantallas: el alta los muestra de a uno (wizard) y
la edición los apila (página plana). Un solo set de campos, cero riesgo de que se
desincronicen — es el patrón que el repo ya tiene en `CursoWizard` frente a
`CursoEditarDatos`.

**Strategy para los parámetros del segmento** — instancias (chips), umbral numérico, o
ninguno. El componente de parámetros elige por el tipo declarado en el segmento, sin
conocer los catorce casos.

**React Hook Form + Zod**, ya instalado y en uso desde la Épica 4. El schema de Zod
replica las reglas del DTO del backend: título 1-100, mensaje 1-1000, fecha de envío no
en el pasado.

## Componentes a usar

| Bloque | Componente |
|---|---|
| Contenedor | `PageContainer` + `Stepper` (alta) / `PageContainer` a secas (edición) |
| Selector de segmento y cuantificador | `Select` con `<optgroup>` por dimensión |
| Chips de instancias y de caducidad | `Button` con `variant={activo ? 'gradient' : 'outline'}` — precedente en `DocenteTomarAsistencia.jsx:790` |
| Umbral de inasistencias | `Input type="number"` embebido en una frase |
| Título / Mensaje | `Input` y `Textarea` con contador, en `--warning` desde el 90% |
| Destinatarios en solo lectura | `Input readOnly className="cursor-default"` |
| Botón de envío | `Button variant="gradient"` con `loading` |
| Resultado | `toast` de sonner |

**El alta va en página, no en `Dialog`.** La primera versión de esta spec decía lo
contrario, apoyada en que `AltaPersonalModal` mete diez campos en un modal — pero eso es
un precedente, no un principio, y el Documento maestro dice que el modal es sólo para
confirmaciones sí/no. Decisión del usuario, tomada al revisar esta fase: «si es para
confirmación, modal; para flujos largos quiero el wizard».

⚠️ La opacidad del `Dialog` **dejó de ser parte de esta fase** al pasar el formulario a
página propia: ya no hay formulario largo en modal. Sigue siendo deuda para los diálogos
que quedan (borrado, roster, confirmación de salida), con el arreglo escrito en
[[Componentes - Vidrio Líquido]].

## Hooks nuevos

```
features/avisos/hooks/
  useSegmentosDeAudiencia.js   GET .../audience-segments — conteos de todos, un request
  usePreviewDeAudiencia.js     POST .../audience-preview — debounce 300ms
  useCrearAviso.js             mutación + invalidación del listado
  useEditarAviso.js
```

El preview va con debounce de 300 ms: el docente toca chips en ráfaga y no tiene sentido
pegarle al backend en cada uno.

## Tests

- El orden de los campos es el especificado (Destinatarios primero).
- Publicar está deshabilitado sin título, sin mensaje, o con cero destinatarios.
- Elegir un segmento con parámetros renderiza los chips y el cuantificador.
- El hint de privacidad aparece **solo** con subconjunto.
- En modo edición de enviado, Destinatarios está `readOnly` y el botón dice «Guardar y
  volver a notificar».
- En modo edición de programado, Destinatarios es editable.
- Si la mutación falla, la página conserva el texto y no navega.
- Salir con texto escrito pide confirmación.
- Un curso suelto no renderiza el selector.

## Alcance explícito

**Entra**: el wizard de dos pasos, la página plana de edición, los catorce segmentos con
sus parámetros, el conteo en vivo con nombres, la investigación de destinatarios, el
envío programado, las categorías, la marca de urgente y la caducidad.

**No entra**: guardar borradores; plantillas de aviso; adjuntar archivos; segmentos
guardados y reutilizables.

## Verificación

- `npm run lint`, `npm run build`, `npm run test` en verde.
- Probar cada uno de los catorce segmentos contra una comisión real con notas cargadas y
  confirmar que el conteo del preview coincide con quienes después reciben el aviso.
- Probar con notas **sin cargar** y confirmar que la advertencia aparece.
- Verificar en claro, oscuro y ~375px, con el teclado virtual abierto.
