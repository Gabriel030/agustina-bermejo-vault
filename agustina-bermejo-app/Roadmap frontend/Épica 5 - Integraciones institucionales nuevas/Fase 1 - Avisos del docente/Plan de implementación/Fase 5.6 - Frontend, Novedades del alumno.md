---
proyecto: agustina-bermejo-app
tipo: spec por feature
fase: 5.6
estado: diseñado, no implementado
---

# Fase 5.6 — Frontend: Novedades del alumno y campanita

## Depende de

[[Fase 5.1 - Núcleo de avisos]] — `GET /me/announcements` y los `NotificationType` nuevos.
No depende de 5.4 ni 5.5: es la otra punta y se puede hacer en paralelo.

**Queda sin resolver al terminar**: no hay pantalla `/alumno/novedades` dedicada. Con el
volumen esperado no se justifica; si algún día crece, se promueve a ítem del sidebar.

## Flujos de usuario (spec funcional)

### El Alumno ve sus novedades

Entra a Inicio y donde antes había un cartel de «Todavía no hay novedades» ahora ve los
avisos de todas sus comisiones, ordenados por fecha descendente.

### El Alumno abre un aviso desde la campanita

Recibe «Nuevo aviso en Análisis Matemático I». Al tocarla, va al aviso.

### Campanita y Novedades no son lo mismo

- **Campanita** = bandeja de eventos personales. Cosas que te pasaron *a vos*, efímeras,
  se consumen. «Tu solicitud fue aprobada.»
- **Novedades** = tablón del grupo. Contenido dirigido a *un conjunto*, persistente, al
  que volvés a consultar.

Por eso la campanita recibe **un puntero y no una copia**: si el aviso completo apareciera
en los dos lados, la distinción se rompe, hay dos estados de lectura para lo mismo y el
alumno deja de confiar en ambas superficies.

### Criterios de aceptación

- **Dado** un Alumno con avisos, **entonces** los ve ordenados por fecha descendente, con
  materia, categoría y tiempo relativo.
- **Dado** un aviso **urgente**, **entonces** se destaca con su pill pero **no** se
  reordena: la cronología manda.
- **Dado** un aviso **editado**, **entonces** la meta dice «editado hace X» — sin eso, la
  re-notificación es ruido puro: le avisaste dos veces y nunca le dijiste qué cambió.
- **Dado** un cuerpo que entra en menos de 6 líneas, **entonces** **no** aparece «Ver
  más». Un control que a veces no hace nada es peor que no tenerlo.
- **Dado** que expando un aviso, **entonces** los otros **no** se colapsan.
- **Dado** que toco «Ver todos», **entonces** el botón pasa a «Mostrar menos avisos» —
  nunca «Ver menos», que colisionaría con el del cuerpo de cada aviso.
- **Dado** un Alumno sin avisos, **entonces** ve el `EmptyState` **con el copy que ya
  existe hoy**, sin cambiarlo.
- **Dado** que el alumno mira Novedades, **entonces** **nunca** ve el segmento ni el
  conteo de destinatarios.

## Patrón de diseño usado

**Reutiliza el hook por recurso** del repo: `useNovedades()` en `hooks/`, React Query,
nada de fetch en el componente.

**Progressive disclosure** para el cuerpo — clamp a 6 líneas y expansión **independiente
por ítem**, sin acordeón. El acordeón se justifica cuando los paneles son grandes y el
scroll se vuelve inmanejable; acá son tres líneas más, y forzar exclusividad cierra en la
cara un aviso que el alumno estaba leyendo.

**Sin patrón nuevo para la campanita**: `NotificationBell` ya existe y funciona; lo único
que se le agrega es navegación.

## Componentes a usar

| Bloque | Componente |
|---|---|
| Card de Novedades | `GlassCard` — la que ya está en `AlumnoInicio.jsx:92` |
| Materia y categoría | texto plano secundario, **no** `StatusPill`: en esta pantalla el pill significa estado, y la materia es taxonomía |
| Urgente | `StatusPill tone="danger"` |
| Tiempo relativo | `tiempoRelativo()` de `lib/notificaciones.js` — ya existe, no escribir otra |
| Vacío / carga / error | `EmptyState`, `Skeleton`, card de error |
| Entrada escalonada | `Stagger` |

## Cambios en pantallas existentes

| Archivo | Cambio |
|---|---|
| `pages/AlumnoInicio.jsx:93-99` | el `EmptyState` se reemplaza por la lista. **No se toca nada más de la pantalla**: el `BannerCarousel`, la banda de cursos y «De tu interés» quedan como están |
| `components/NotificationBell.jsx:57-59` | hoy el ítem **solo marca leído**; tiene que navegar al destino y cerrar el popover |
| `lib/notificaciones.js` | sumar `ANNOUNCEMENT_PUBLISHED` y `ANNOUNCEMENT_UPDATED` a `TIPO_NOTIFICACION_LABEL` y `TONO_NOTIFICACION`, tono `accent2` |

⚠️ `lib/notificaciones.js` hoy mapea **8 de los 12** `NotificationType` del backend, así
que cuatro tipos ya le muestran al usuario el nombre crudo del enum en inglés. Vale
completarlos en esta fase y agregar un test que falle si el backend suma uno sin mapear.

### Qué hace el click en la notificación

El alumno que ve el popover **ya está** en Inicio la mayoría de las veces, así que «ir a
Novedades» sería ir a donde ya está. El click tiene que: cerrar el popover, expandir la
lista si el aviso no está entre los visibles, hacer scroll hasta él y realzarlo un
momento. Eso requiere que la notificación traiga un destino (`relatedEntityType` +
`relatedEntityId`, que la 5.1 ya guarda) y soportar `?aviso=<id>` en la URL.

El realce temporal es **animación nueva** y las reglas de motion del proyecto dicen que
solo se usan las transiciones ya definidas. Usar `stagger-in`, que ya existe, en vez de
inventar un pulso.

## Tests

- Los avisos se muestran en orden cronológico descendente, con urgentes **sin** reordenar.
- «Ver más» no se renderiza si el cuerpo no desborda.
- Expandir un aviso no colapsa los otros.
- El botón de la lista dice «Mostrar menos avisos» al expandir.
- El alumno **no** ve el segmento ni el conteo en ninguna parte del DOM.
- La campanita navega al aviso y cierra el popover.
- Test de contrato: todo valor de `NotificationType` del backend tiene label y tono.

## Alcance explícito

**Entra**: la lista en Inicio, el clamp y la expansión, la marca de editado, la
navegación de la campanita y el mapeo completo de tipos.

**No entra**: pantalla dedicada de novedades; leído/no leído en Novedades (duplicaría el
estado de la campanita y se van a desincronizar); acuse de lectura; filtro por materia.

## Verificación

- `npm run lint`, `npm run build`, `npm run test` en verde.
- Probar con un alumno `.demo` inscripto en varias comisiones (ver [[Usuarios de prueba]]).
- Confirmar con las herramientas de desarrollo que la respuesta de `/me/announcements`
  **no** trae el segmento ni el conteo: la privacidad no se resuelve ocultando en la UI.
