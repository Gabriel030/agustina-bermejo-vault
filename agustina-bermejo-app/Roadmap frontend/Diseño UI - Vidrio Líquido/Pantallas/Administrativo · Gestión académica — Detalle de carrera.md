---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Administrativo · Gestión académica
rol: Administrativo
archivo original: Administrativo · Gestión académica — Detalle de carrera.dc.html
diseño: Vidrio Líquido (Dirección A)
estado: mockup en revisión
---

# Administrativo · Gestión académica — Detalle de carrera

Pantalla central de la Épica 10 — muestra el plan de estudios completo de una carrera con la navegación por anclas (pills + indicador lateral) definida en [[Fase 10.3 - Frontend, gestión de carreras]].

## Patrones UI nuevos en esta pantalla

### Anchor nav horizontal (pills)
Fila de pills scrolleables en la parte superior del plan de estudios, sticky bajo los tabs:
- Active: fondo `--accent`, texto blanco
- Inactiva: fondo translúcido + borde `--border`, texto `--ink-soft`
- Separador visual entre años y grupos especiales (adicionales, optativos)

### Indicador lateral izquierdo (~156px)
GlassCard vertical sticky a la izquierda del contenido del plan:
- Sección activa: borde izquierdo `3px solid --accent` + fondo `--accent-soft` degradado
- Secciones inactivas: borde izquierdo transparente
- Cada ítem muestra nombre de la sección + cantidad de materias o regla ("mín. 2 / 6 opts")

### Tabla del plan de estudios
Grid con 6 columnas: Código | Materia | Hs/sem | Créd. | Correlativas | Acciones
- Correlativas como badges inline (warning: "cursar X", neutral: "aprobar X")
- Acciones: dos botones icon-only (32px) para "correlativas" y "eliminar"
- Las secciones están separadas por sub-encabezado (1er cuatrimestre / 2do cuatrimestre)
- Sin acordeón: todo el plan visible a la vez, navegable por scroll + anclas

## Preview

<iframe src="file:///Users/gabriel/Documentos%20No%20SYNC/Obsidian-vault/agustina-bermejo-app/Roadmap%20frontend/Dise%C3%B1o%20UI%20-%20Vidrio%20L%C3%ADquido/Pantallas/html/Administrativo%20%C2%B7%20Gesti%C3%B3n%20acad%C3%A9mica%20%E2%80%94%20Detalle%20de%20carrera.html" style="width:720px; height:490px; border:1px solid #ccc; border-radius:12px;"></iframe>

## Código fuente (.dc.html)

Ver `html/Administrativo · Gestión académica — Detalle de carrera.html`
