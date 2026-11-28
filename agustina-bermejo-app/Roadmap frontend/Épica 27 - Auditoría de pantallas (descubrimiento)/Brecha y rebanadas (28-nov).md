---
proyecto: agustina-bermejo-app
tipo: spec
epica: E27
fecha: 2026-11-28
estado: propuesta para aprobar por Gabriel; solo lectura del vault y de GitHub
relacionado: "[[Épica 27 - Auditoría de pantallas (descubrimiento)]], [[Épica 28 - Mejoras de flujos (implementación de hallazgos)]], issue #1603 (diferidos), #1724 (E36)"
---

# Épica 27: brecha y rebanadas (28-nov)

## 1. Resumen

El Tablero dice 7/9 lotes. Contando lotes completos son **5 de 9** (L1, L2, L3, L5, L6) más **dos parciales** (L4: 5 de 8 pantallas; L7: 4 de 7) y **dos diferidos** a propósito con billing (L8 y L9, registrados en #1603 el 26-nov). En equivalentes son unos 6 de 9: **≈ 67 %**.

Lo que falta sin ser billing es poco: tres pantallas del Director (DI-06, DI-07, DI-08). Lo demás es billing, que está apagado y fuera de E36.

**E36 no absorbe nada de E27.** E27 audita funcionalidad (qué backend no usa la pantalla, qué falta de producto); E36-A audita reglas de diseño y movimiento. Son ángulos distintos. Lo que sí hace falta es **cruzar los hallazgos abiertos de E27 y E28 con las familias de E36**, para que cada pantalla se toque una sola vez (regla ya fijada en la Épica 28): ver E27-R3.

## 2. Paquetes (lotes y pantallas)

| Paquete | Estado | Evidencia o qué falta |
|---|---|---|
| L1 Alumno núcleo (AL-01 a AL-05, P-03, P-04, P-06) | HECHO | 16 notas A y B en `Auditorías/`. |
| L2 Docente y seguimiento (DO-01 a DO-05, PR-09, PR-10) | HECHO | 14 notas. |
| L3 Preceptor (PR-01 a PR-08) | HECHO | Marcadas «auditada (L3)» en el inventario; hallazgos en Épica 28 §3.10. |
| L4 Director: DI-01 a DI-05 | HECHO | `Auditoría P-L4-1` a `P-L4-4`. |
| L4 Director: **DI-06 Esquemas de evaluación, DI-07 Gestión académica (revisión), DI-08 Años lectivos** | FALTA | No existe nota de ninguna de las tres (listado de `Auditorías/` sin `DI-*`). Posible cobertura indirecta de DI-06 por E28 N-09: no verificado. |
| L5 Administrativo: gestión académica (AD-04 a AD-09) | HECHO | `Auditoría P-L5-1`, `P-L5-2`, `P-L5-3`. |
| L6 Plataforma y transversales (PL-01, PL-02, P-02, P-05, P-07, AD-03, T-01, T-02) | HECHO | `Auditoría P-L6-1` a `P-L6-7`, más campana (T-02). |
| L7 Facturación staff: AD-10 a AD-13 | HECHO | `Auditoría P4a L7` y `P4b L7`. |
| L7 Facturación staff: **AD-14 Autorizaciones, AD-15 Dashboard financiero, AD-16 Emisión mensual** | FALTA (billing pausado) | El inventario los sigue marcando «pendiente (L7)». |
| L8 Facturación staff 2 (AD-17 a AD-23) | DIFERIDO | #1603, decisión del 26-nov: se retoma cuando vuelva billing. |
| L9 Facturación del alumno (AL-06 a AL-08) | DIFERIDO | #1603. Hay un bug conocido en AL-08 (`useMyOpenInvoices`, spec 27-B P0) que se arregla sin auditar. |
| Consolidación de hallazgos (6-nov) | DESACTUALIZADA | 147 hallazgos al 6-nov: 41 resueltos, 62 abiertos, 9 bloqueados por mockup, 32 de billing pausado, 3 sin verificar. Después se mergearon más fixes (por ejemplo E19 y E28); hace falta recontar. |
| Hallazgos de E27 ya implementados | HECHO | #550, #560, #570, #573, #574, #579, #554, #559. |

## 3. Rebanadas propuestas

Todas son documentos de Obsidian (tipo A, solo lectura del código), salvo que se indique otra cosa.

### E27-R1 · Auditoría de DI-06 Esquemas de evaluación
- **Tipo:** A. **Tamaño:** M. **Dependencias:** ninguna (parte de la decisión N-09 de la Épica 28, sin reabrirla). Conviene antes de que E36-G toque «Esquemas de evaluación».
- **Alcance:** notas `DI-06 Esquemas de evaluación - A backend.md` y `- B producto.md` en `Auditorías/`, con la plantilla de la Épica 27 §2 (ítems con `archivo:línea`, valor, backend listo/falta, esfuerzo, riesgo) y deduplicación contra la Épica 28.
- **Criterios:**
  1. Given la pantalla `DirectorEsquemasEvaluacion.jsx`, When termina el agente, Then existen las dos notas y cada ítem trae `archivo:línea` verificado por lectura.
  2. Given los ítems nuevos, When se deduplican, Then cada uno tiene ID en la Épica 28 o referencia a uno existente.
  3. Given el inventario de la Épica 27, When se actualiza, Then la fila DI-06 pasa a «auditada» con enlace a ambas notas.

### E27-R2 · Auditoría de DI-07 Gestión académica (revisión de materias) y DI-08 Años lectivos
- **Tipo:** A. **Tamaño:** M. **Dependencias:** ninguna. DI-08 toca el módulo de billing por la ruta (`/director/financiero/anios-lectivos`): se audita solo lo académico (año lectivo configurable) y lo financiero queda anotado como diferido.
- **Alcance:** las cuatro notas (A y B de cada una), con el mismo formato.
- **Criterios:**
  1. Given `DirectorSubjectReview.jsx` y `DirectorAniosLectivos.jsx`, When termina el agente, Then existen las cuatro notas con ítems verificados.
  2. Given un ítem de DI-08 que depende de billing, When se lista, Then queda marcado «billing pausado» y no entra al backlog activo.
  3. Given el inventario, When se actualiza, Then DI-07 y DI-08 pasan a «auditada».

### E27-R3 · Cruce de hallazgos abiertos (E27 y E28) con las familias de E36
- **Tipo:** A. **Tamaño:** S a M. **Dependencias:** el inventario de pantallas de E36-A (ya hecho); conviene antes de lanzar E36-F.
- **Alcance:** recontar los hallazgos abiertos y los «bloqueados por mockup» (62 y 9 al 6-nov) y asignar cada uno a una familia de E36 (personas, inscripciones, cursada, egresos y certificados, oferta y gestión académica, auditoría y backups, formularios, roles). Salida: una tabla en la nota de E36 (o en esta carpeta) para que el PR de cada familia incluya los hallazgos que necesitan mockup de todos modos y no toque la pantalla dos veces.
- **Criterios:**
  1. Given los hallazgos abiertos recontados, When se asignan, Then cada uno aparece en exactamente una familia de E36 o marcado «billing, fuera».
  2. Given una familia de E36 con hallazgos que necesitan mockup, When arranca su PR, Then el PR cita la fila de la tabla y decide cuáles entran.
  3. Given un hallazgo resuelto en develop desde el 6-nov, When se recuenta, Then figura como resuelto con el PR que lo cerró.

### E27-R4 · Cierre de E27
- **Tipo:** A (proceso). **Tamaño:** S. **Dependencias:** R1 y R2 mergeadas; palabra de Gabriel.
- **Alcance:** pasar a #1603 las pantallas AD-14, AD-15 y AD-16 junto con L8 y L9 (hoy #1603 solo nombra L8 y L9); ajustar el total de E27 en `.github/epic-board.json` a siete lotes (L1 a L7; L8 y L9 salen del conteo como diferidos) y cerrar la épica con 7/7.
- **Criterios:**
  1. Given #1603, When se lee, Then lista AD-14 a AD-23 y AL-06 a AL-08 con motivo y condición de retomo.
  2. Given el tablero, When se aprueba, Then E27 muestra 7/7 y el próximo paso es «cerrada».

## 4. Preguntas para Gabriel

1. **¿Auditamos DI-06, DI-07 y DI-08 ahora o cerramos E27 con ellas diferidas?** Recomendación: auditarlas ahora (R1 y R2). Son pantallas del Director que no son de billing, E36-G va a tocar «Esquemas de evaluación» y conviene saber qué le falta funcionalmente antes de restilizarla.
2. **¿Registramos AD-14, AD-15 y AD-16 en #1603 junto con L8 y L9?** Recomendación: sí; son billing y hoy no figuran en el registro de diferidos.
3. **¿Cambiamos el total del tablero de 9 a 7 lotes (L8 y L9 diferidos, fuera del conteo)?** Recomendación: sí; así E27 puede cerrarse en 7/7 sin dejar un 78 % eterno por trabajo que depende de encender billing.
4. **¿Hacemos el cruce de hallazgos con las familias de E36 (R3) antes de lanzar E36-F?** Recomendación: sí. Cuesta poco y evita rediseñar una pantalla que después hay que reabrir por un hallazgo de producto.

## 5. No verificado

No se leyó el contenido de las notas L1 a L6 (solo su existencia y estado en el inventario). El conteo de hallazgos es el del 6-nov. No se verificó si E28 cubrió DI-06 a DI-08 de forma indirecta.
