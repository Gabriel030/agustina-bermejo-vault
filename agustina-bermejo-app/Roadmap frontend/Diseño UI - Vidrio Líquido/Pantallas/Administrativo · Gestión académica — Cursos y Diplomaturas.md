---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Administrativo · Gestión académica
rol: Administrativo
archivo original: Administrativo · Gestión académica — Cursos.html
diseño: Vidrio Líquido 2.0
estado: mockup en revisión
---

# Administrativo · Gestión académica — Cursos y Diplomaturas

Listado de todos los ítems de extensión y formación continua: cursos, talleres, seminarios, certificaciones y diplomaturas. Sección hermana de [[Administrativo · Gestión académica — Carreras]] dentro del mismo módulo.

## Preview

<iframe src="file:///Users/gabriel/Documentos%20No%20SYNC/Obsidian-vault/agustina-bermejo-app/Roadmap%20frontend/Diseño%20UI%20-%20Vidrio%20Líquido/Pantallas/html/Administrativo%20·%20Gestión%20académica%20—%20Cursos.html" style="width:720px; height:490px; border:1px solid #ccc; border-radius:12px;"></iframe>

## Diferencia con Carreras

| | Carreras | Cursos y Diplomaturas |
|---|---|---|
| Regulación | CONEAU/SPU | Institucional (sin regulación externa) |
| Duración | 2–6 años | Horas a meses |
| Título | Título oficial (Licenciado, Técnico…) | Certificado o Diploma de la institución |
| Cohortes | C1/C2 por año | Ediciones con fechas propias |
| Inscripción múltiple | Una carrera activa por vez | Se puede repetir un curso; no dos simultáneos |

## Categorías del ítem

| Categoría | Badge | Características típicas |
|---|---|---|
| Curso | Azul (accent) | Unitario, 8–60 hs, una temática |
| Taller | Azul (accent) | Práctico, corto, 4–24 hs |
| Seminario | Azul (accent) | Teórico, puede ser on-demand |
| Certificación | Púrpura (accent-2) | Evaluación final, certificado formal |
| **Diplomatura** | **Ámbar** | Programa extendido (4–12 meses, 80–200 hs), no regulado, diploma institucional |

La Diplomatura se distingue visualmente por el badge ámbar y por su duración (siempre en horas, sustancialmente mayor que un curso).

## Elementos clave

- **Módulo nav** — "Cursos y Diplomaturas" activo
- **Subtítulo** describe el total de ítems y cuántos tienen ediciones abiertas
- **Columna Categoría** filtrable — permite filtrar solo Diplomaturas, solo Cursos, etc.
- **Columna Ediciones activas** — muestra el estado de la edición más reciente:
  - `Abierta · N cupos` → verde (acepta inscripciones)
  - `En curso · Sep–Oct` → acento (ya empezó, no acepta más)
  - `Sin edición activa` → neutral (entre ediciones)
  - `Cupo lleno · N en espera` → warning (lista de espera activa)
  - `Siempre abierto` → verde (on-demand, sin fecha de cierre)
  - `Borrador` → neutral (edición creada pero no publicada)
  - `Inactivo` → fila con opacity 0.55
- **Un ítem puede tener múltiples ediciones abiertas simultáneas** (ej. Excel Avanzado mañana y tarde)
- **Precio**: monto base; las ediciones pueden tener precio propio

## Reglas de inscripción

- Un alumno **puede** inscribirse al mismo curso varias veces (si lo completó y quiere repetirlo).
- Un alumno **no puede** tener dos inscripciones activas al mismo ítem simultáneamente.
- Contraste con Carreras: un alumno solo puede tener una carrera activa a la vez.

## Flujo de navegación

- Desde sidebar → Gestión académica → tab "Cursos y Diplomaturas"
- Click en cualquier fila → Detalle del curso/diplomatura (pantalla aún no mockeada)

## Código fuente (.html)

Ver archivo `html/Administrativo · Gestión académica — Cursos.html` en la misma carpeta.
