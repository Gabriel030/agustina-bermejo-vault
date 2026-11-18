---
proyecto: agustina-bermejo-app
tipo: comparación de opciones
estado: a decidir por Gabriel
fecha: 2026-10-31
relacionado: "[[Propuesta de organización de la documentación (31-oct)]]"
---

# Documentación: qué cambia entre las tres opciones

Las tres comparten una base (ola D1: README al día, índice de `docs/` con test, correcciones de lo viejo, ADR faltantes). Esa base ya se está haciendo porque sirve a cualquiera de las tres. La decisión es cuánto sumar encima.

## Qué incluye cada una

| | Liviana | Media | Pesada |
|---|---|---|---|
| **Base D1** (README, índice con test, ADR, correcciones) | sí | sí | sí |
| **Anexos técnicos generados** (matriz de roles, eventos y notificaciones, jobs, migraciones) con test que falla si quedan viejos | sí | sí | sí |
| **Manual de usuario** | solo los 8 recorridos entre roles + puesta en marcha del instituto | todas las pantallas de cada rol, tarea por tarea | igual que la media |
| **Capturas de pantalla señaladas** | solo las de esos recorridos | todas las pantallas | todas, con versiones por instituto |
| **DER (modelo de datos) legible y generado** | no (queda el viejo marcado como obsoleto) | sí, generado de las migraciones | sí |
| **Formato de salida** | archivos markdown en el repo, más HTML/PDF por rol | igual | **sitio web publicado** con búsqueda, navegación y versiones |
| **Versión del manual por instituto** (con o sin facturación) | etiquetas en el texto | etiquetas y armado con o sin módulos | un sitio distinto por instituto, generado automáticamente |
| **Guía de despliegue y operación** | corta | completa con runbooks | completa y publicada |

## Costo y tiempo (estimado en tokens de plataforma)

| | Liviana | Media | Pesada |
|---|---:|---:|---:|
| Costo | ~600k | ~1M | ~1,3M |
| Paquetes aproximados | 15 | 25 | 30+ |
| Cuándo empieza | técnico: ya; manual: tras la cobertura | igual | igual, y el sitio cuando haya pantallas estables |

Son estimaciones con un margen de ±30 %. Lo que más mueve el costo del manual es la cantidad de pantallas y que cada captura se regenere sola.

## Cómo se mantiene cada una

- **Liviana:** lo generado se verifica en CI. Lo escrito a mano lleva fecha de última verificación. Cuando cambia una pantalla de un recorrido, hay que regenerar solo esas capturas.
- **Media:** igual, pero con muchas más capturas. Cada cambio de pantalla puede dejar capturas desactualizadas en varios capítulos, por eso hace falta un comando que las regenere todas y un test que avise cuando una captura ya no coincide.
- **Pesada:** además hay que mantener el sitio publicado (hosting, build, versiones). Tiene sentido recién cuando hay más de un instituto con configuraciones distintas.

## Qué obtenés y qué te perdés

- **Liviana:** cubre lo que pediste (documentación técnica viva con índice y un manual con pasos y capturas señaladas). Lo que no cubre: un manual de cada pantalla suelta. Si alguien busca "cómo cargo una nota", lo encuentra solo si está dentro de un recorrido.
- **Media:** el manual responde "cómo hago X" para cualquier cosa que la app permita. Es lo que necesita un instituto que usa la app sin ayuda tuya. Cuesta unas dos terceras partes más y se desactualiza más rápido mientras las pantallas sigan cambiando.
- **Pesada:** experiencia de producto terminada: buscador, versiones y un sitio para compartir con los institutos. Es prematuro con un solo instituto y pantallas todavía en cambio.

## Riesgos

- **Liviana:** que se pida más después. Se resuelve creciendo a la media sin rehacer nada, porque comparte estructura y generadores.
- **Media:** escribir el manual de pantallas que luego cambian (hay varias `Placeholder` y funciones sin pantalla: certificados, pago anual, cambio de comisión, inscripción del alumno a mesa de examen). Mitigación: documentar solo pantallas estables.
- **Pesada:** gastar en publicar antes de tener qué publicar.

## Recomendación

Liviana ahora, con el diseño pensado para crecer a media. Pasar a media cuando las pantallas educativas estén estables y haya al menos un instituto usándola. Pesada recién con más de un instituto.

## Ejemplo concreto de la diferencia

Tarea: "El docente carga la asistencia de una clase".
- Liviana: aparece dentro del recorrido "Asistencia: docente carga, alumno justifica, preceptor aprueba", con las capturas de esos pasos.
- Media: además existe una página "Cargar asistencia" con todos sus casos (clase cancelada, comisión con varios días, corrección posterior) y una captura por cada estado de pantalla.
- Pesada: lo mismo que la media, publicado en un sitio con buscador, donde el instituto sin facturación ve una versión sin los capítulos de cobranza.
