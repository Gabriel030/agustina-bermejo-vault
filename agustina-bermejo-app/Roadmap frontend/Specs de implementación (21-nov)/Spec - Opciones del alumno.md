---
proyecto: agustina-bermejo-app
tipo: spec funcional y técnica
estado: diseño aprobado por Gabriel el 21-nov-2026; plan técnico del líder pendiente (cell-plan)
fecha: 2026-11-21
issue: "#1089"
---

# Spec: Opciones del alumno (/alumno/opciones)

La fuente viva es el Issue de GitHub (cuerpo y comentarios). Esta nota es la versión ordenada para el vault.

Mockup aprobado: https://claude.ai/artifact/PMexjsPz7FhNcM3zpJ7GJE

## Qué (Épica 2, Spec 7B / Opciones del alumno; diseño APROBADO por Gabriel el 20-nov)
Hoy el menú del alumno tiene "Opciones" sin pantalla (`routes/roleMenu.js` y los tests `menuAccess`/`roleMenu` la marcan como pendiente). Se construye `/alumno/opciones` **sin endpoints nuevos**, con secciones que enlazan o incrustan lo existente: Apariencia (tema claro/oscuro con `ThemeToggle`), Notificaciones (`NotificationMatrix`), Seguridad (cambiar contraseña, con las reglas existentes) y Cerrar sesión. El toggle de push solo si ya existe en la app; no inventar otras opciones.

## Decisiones de Gabriel (vigentes)
- Pantalla nueva con secciones (no se quita el ítem del menú).
- Mi perfil **enlaza a Opciones**: Seguridad y Notificaciones viven solo en Opciones (se quitan las pestañas duplicadas de Mi perfil y queda un enlace).
- Ajustar `roleMenu.test.jsx` y `menuAccess.test.jsx`: "opciones" pasa a tener pantalla real.

## Tipo y puesto
Solo frontend, sin backend ni migración ni contrato: frontend Haiku, una subtarea ≤60k, una revisión. Tests: cambiar tema persiste, la matriz guarda, cambiar contraseña valida; el menú del alumno no lleva a `Placeholder`. Prioridad baja (higiene de navegación); lanzar cuando haya un puesto libre.
