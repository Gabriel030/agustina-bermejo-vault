---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Administrativo · Gestión académica
rol: Administrativo
archivo original: Administrativo · Gestión académica — Dashboard.html
diseño: Vidrio Líquido 2.0
estado: mockup en revisión
---

# Administrativo · Gestión académica — Dashboard

Pantalla de entrada al módulo de gestión académica. Muestra un resumen ejecutivo del estado del sistema educativo: carreras activas, cohortes abiertas, materias en banco y próximos eventos del calendario académico.

## Preview

<iframe src="file:///Users/gabriel/Documentos%20No%20SYNC/Obsidian-vault/agustina-bermejo-app/Roadmap%20frontend/Diseño%20UI%20-%20Vidrio%20Líquido/Pantallas/html/Administrativo%20·%20Gestión%20académica%20—%20Dashboard.html" style="width:720px; height:490px; border:1px solid #ccc; border-radius:12px;"></iframe>

## Elementos clave

- **4 StatCards** con stagger animation (rise .5s): Carreras activas, Cursos activos, Materias en banco, Cohortes abiertas
- **Alert banner** si hay carreras publicadas sin cohorte activa (estilo warning)
- **Próximos eventos** — lista cronológica con bloque de fecha + evento + carrera + badge "Faltan N días"
- **Acciones frecuentes** — grid 2×2 con acciones rápidas del módulo
- **Carreras · últimas modificadas** — filas clickeables → navegan al [[Administrativo · Gestión académica — Detalle de carrera]]

## Flujo de navegación

- Desde sidebar: Gestión académica → esta pantalla
- "Ver todas →" en la sección de carreras → [[Administrativo · Gestión académica — Carreras]]
- Click en una carrera de la lista → [[Administrativo · Gestión académica — Detalle de carrera]]

## Componentes a implementar en React

Todos mapeables a componentes existentes:
- `StatCard` (ya existe con stagger) para las 4 cards superiores
- `GlassCard` para los paneles de eventos y acciones
- Alert de sonner o inline banner para el warning de carreras sin cohorte

## Código fuente (.html)

Ver archivo `html/Administrativo · Gestión académica — Dashboard.html` en la misma carpeta.
