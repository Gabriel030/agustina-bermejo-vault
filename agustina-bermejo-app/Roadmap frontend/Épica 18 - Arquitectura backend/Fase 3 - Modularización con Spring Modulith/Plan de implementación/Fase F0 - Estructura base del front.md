---
proyecto: agustina-bermejo-app
tipo: spec de fase
estado: diseñada, no implementada
---

# Fase F0 — Estructura base del front

Parte de [[Plan de implementación - Modularización]] (ola 1, en paralelo con M1 y M2).

## Depende de

- [[Fase M0 - Fundaciones de Spring Modulith]] mergeada (solo para fijar los nombres de
  módulos).
- **Queda sin resolver al terminar:** las páginas, componentes y hooks siguen donde están.
  F1 los muda módulo por módulo.

## Archivos propios

`frontend/src/routes/`, la config de ESLint, `frontend/package.json`, las carpetas
nuevas `frontend/src/features/<módulo>/` (vacías, solo con su `routes.jsx`) y
`docs/context/frontend.md`.

## Qué resuelve (funcional)

Nada visible: misma app, mismas pantallas, mismas rutas. Hoy el front está organizado
por rol:
- 60 archivos sueltos en `pages/` (`Alumno*`, `Docente*`, `Director*`…);
- hooks por rol (`useAlumno`, `useDocente`, `useDirector`) que mezclan datos de varios
  módulos;
- 4 carpetas `features/` con nombre en castellano.

Esta fase prepara la estructura para que F1 pueda mover cada módulo **en paralelo sin
pisarse**. El punto caliente es `AppRouter.jsx`, que importa todas las páginas.

Criterios de aceptación:

- Dado `AppRouter.jsx`, entonces deja de importar páginas una por una y compone las rutas
  que exporta cada `features/<módulo>/routes.jsx`. Al terminar esta fase, cada
  `routes.jsx` todavía importa las páginas desde su ubicación actual.
- Dada la app, cuando se navega a cualquier ruta existente, entonces se ve exactamente lo
  mismo, con los mismos permisos por rol.
- Dada la regla de límites de ESLint, entonces está activa en modo `warn`.

## Patrón de diseño usado

- **Feature folders / módulos de front** alineados con los módulos del backend.
- **Composition root:** `AppRouter` solo compone, y cada feature declara sus rutas. Es lo
  que permite que dos agentes muevan páginas de módulos distintos sin tocar el mismo
  archivo.

## Estructura destino

```
frontend/src/
  features/
    identity/            login, registro, recuperar contraseña, perfil, personas, personal
    academic-structure/  materias, carreras, cursos, oferta, ciclos, aulas
    enrollment/          catálogo, inscripción, solicitudes, padrón de alumnos, excepciones
    attendance/          tomar asistencia, solicitudes de cambio, asistencia del alumno
    evaluation/          esquemas, configuración de evaluación, notas, mesas de examen
    billing/             pagos del alumno, facturación, comprobantes, tablero financiero
    graduation/          egresos
    announcements/       avisos del docente, novedades del alumno
    notifications/       campanita
    workspace/           pantallas que combinan varios módulos: inicio del alumno, bandeja de
                         aprobaciones del director, mis comisiones del docente
  components/ui/         shadcn y Vidrio Líquido (compartido)
  layouts/  theme/  lib/  api/client.js  routes/
```

Cada `features/<módulo>/` tiene `routes.jsx`, `pages/`, `components/`, `hooks/` y `api.js`
(las llamadas HTTP de ese módulo).

Reglas:
- Nombres de carpeta en inglés, igual que los módulos del backend (regla de
  identificadores del repo). Las carpetas actuales en castellano
  (`gestion-personas`, `gestion-academica`, `oferta-academica`, `avisos`) se renombran en
  F1.
- Un componente que usan dos o más módulos va a `components/` compartido, no a una
  feature.
- `workspace/` es el equivalente del front del módulo de composición del backend: puede
  importar de varias features, pero solo desde lo que cada una exporta en su `index.js`.

## Regla de límites

`eslint-plugin-boundaries` (o `import/no-restricted-paths` si alcanza):
- `features/<a>/**` no importa `features/<b>/**` salvo `features/<b>/index.js`;
- `components/`, `lib/` y `layouts/` no importan nada de `features/`.

Queda en `warn` hasta M6.

## Migración

No aplica.

## Tests

- `npm --prefix frontend test` y `npm --prefix frontend run lint` en verde.
- Un test de rutas que recorra todas las rutas declaradas y verifique que cada una
  resuelve un componente.

## Verificación

- [ ] `npm --prefix frontend run build` sin errores.
- [ ] A mano: entrar con cada usuario `.demo` y abrir su menú completo.
- [ ] `docs/context/frontend.md` actualizado con la estructura y las reglas.
