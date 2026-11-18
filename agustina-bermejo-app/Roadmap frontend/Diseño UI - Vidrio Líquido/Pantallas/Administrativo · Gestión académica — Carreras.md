---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Administrativo · Gestión académica
rol: Administrativo
archivo original: Administrativo · Gestión académica — Carreras.html
diseño: Vidrio Líquido 2.0
estado: mockup en revisión
---

# Administrativo · Gestión académica — Carreras

Listado completo de carreras del sistema (Pregrado, Grado, Posgrado). Es la pantalla a la que lleva hacer click en "Carreras" en el módulo de Gestión académica, y el padre natural del [[Administrativo · Gestión académica — Detalle de carrera]].

## Preview

<iframe src="file:///Users/gabriel/Documentos%20No%20SYNC/Obsidian-vault/agustina-bermejo-app/Roadmap%20frontend/Diseño%20UI%20-%20Vidrio%20Líquido/Pantallas/html/Administrativo%20·%20Gestión%20académica%20—%20Carreras.html" style="width:720px; height:490px; border:1px solid #ccc; border-radius:12px;"></iframe>

## Taxonomía de carreras

Basada en investigación de mercado (Palermo, Kennedy, Austral, UADE) y regulación CONEAU:

| Nivel | Qué incluye | Regulación | Duración típica |
|---|---|---|---|
| **Pregrado** | Tecnicaturas Superiores, Auxiliaturas | CONEAU | 2–3 años |
| **Grado** | Licenciaturas, Profesorados universitarios | CONEAU | 4–6 años |
| **Posgrado** | Especializaciones, Maestrías, Doctorados | CONEAU/SPU | 1–4 años |

**Fuera de Carreras**: Las Diplomaturas no son carreras reguladas — pertenecen a la sección [[Administrativo · Gestión académica — Cursos y Diplomaturas]] junto con cursos, talleres y seminarios.

## Elementos clave

- **Módulo nav** — underline secundario: Dashboard | Carreras | Cursos y Diplomaturas | Banco de materias
- **Búsqueda** por nombre o código
- **Columna Nivel** (Pregrado / Grado / Posgrado) con filtro Excel-style en el encabezado — dropdown con checkboxes, sin tabs ni segmentos
- **Columna Modalidad** (Presencial / Virtual / Híbrida) con filtro
- **Columna Cohorte activa** — C1 2026 / C2 2026 (cuatrimestral) o 2026 (anual); badge warning si no hay cohorte activa
- **Columna Catálogo** — En catálogo / Sin publicar
- **Pie de tabla** con conteo filtrado y hint de interacción

## Patrón de filtros de columna

El dropdown de la columna Nivel (abierto en el mockup) muestra:
- Sección "Filtrar por nivel" con checkboxes (Grado ✓, Pregrado ✓, Posgrado sin check → filtrado activo)
- Sección "Ordenar" con A→Z y Z→A
- Punto azul en el header cuando hay un filtro activo

Este es el mismo patrón en todas las columnas filtrables del sistema. No hay chips, tabs ni controles adicionales encima de la tabla.

## Flujo de navegación

- Desde sidebar → Gestión académica → Dashboard → tab "Carreras"
- Click en cualquier fila → [[Administrativo · Gestión académica — Detalle de carrera]]

## Decisiones UX

- Sin sub-tabs Grado/Posgrado/Pregrado: el nivel es una columna filtrable, consistente con el resto de la tabla y con el patrón de todo el sistema (feedback reiterado: "otra vez volvemos a los botones").
- Las carreras sin cohorte activa se muestran con badge warning, no se ocultan — el admin puede querer crear la cohorte.
- Diplomaturas explícitamente fuera de esta pantalla: Kennedy las agrupa con "Cursos y Diplomaturas", son no reguladas, tienen estructura diferente.

## Componentes a implementar en React

- `Table` (shadcn/ui) con columnas configurables
- Column header con dropdown de filtro (implementación custom sobre primitivas shadcn)
- `Badge` semántico por nivel y por estado (success/warning/neutral)
- `Input` con ícono de búsqueda

## Código fuente (.html)

Ver archivo `html/Administrativo · Gestión académica — Carreras.html` en la misma carpeta.
