---
proyecto: agustina-bermejo-app
tipo: spec técnica
estado: implementada
rama base: develop
---

Ver [[QA - Fase 2, registro y catálogo]] para el reporte de pruebas.

# Spec técnica — Frontend, registro y catálogo de autoservicio

**Solo diseño, todavía no implementado.** Depende de
[[Spec técnica - Backend, registro independiente y solicitud de alta]]
implementada primero — los contratos de acá asumen esos endpoints reales.

## Contexto verificado

- `Login.jsx` ya existe (Épica 1 Fase 1) con el patrón de `GlassCard` +
  `MeshBackground` — la pantalla de Registrarse sigue el mismo esqueleto
  visual, no arranca de cero.
- `AuthContext` hoy expone `{ usuario, roles, login, logout, cargando }` — no
  tiene un método `register`. Se agrega siguiendo el mismo patrón que
  `login` (llama al endpoint, guarda tokens, hidrata `usuario` vía `GET
  /me`).
- `ProtectedRoute` hoy redirige a `/no-autorizado` si el rol no matchea — un
  `usuario` con `roles: []` (recién registrado, sin nada aprobado) no
  matchea ningún `rol="..."` de `RUTAS_POR_ROL` (`AppRouter.jsx`). Hace falta
  una ruta nueva fuera de ese mapa, accesible con sesión pero sin rol
  específico.
- **Mockups ya diseñados** ([[Registrarse]], [[Catálogo]]) — ver
  [[Diseño UI - Vidrio Líquido]]. Falta todavía el mockup de "Mis
  solicitudes" y "Detalle de solicitud" (no bloquea el arranque de esta
  fase, se puede diseñar en paralelo a la implementación de Registrarse/
  Catálogo).

## Decisiones tomadas

1. **`/catalogo` es una ruta compartida, no exclusiva de "sin rol".**
   Decisión revisada (2026-08-27): el Catálogo no es solo la pantalla de
   bienvenida de alguien recién registrado — un Alumno que ya cursa una
   carrera también tiene que poder sumarse a un curso suelto (es
   justamente el caso de negocio de vender cursos online: un alumno actual
   es un comprador tan válido como alguien nuevo). Un solo Catálogo sirve
   para los dos momentos, evitando duplicar pantalla/lógica. Se descarta el
   `AutoservicioLayout` como layout aparte — en su lugar:
   - `/catalogo` y `/mis-solicitudes*` quedan fuera de `RUTAS_POR_ROL`,
     protegidas solo por "hay sesión" (`ProtectedRoute` sin `rol`, o una
     variante `AnyAuthenticatedRoute` — a definir el nombre al implementar),
     nunca por un rol específico.
   - Quien no tiene ningún rol todavía ve esas rutas dentro de un layout
     mínimo propio (`AutoservicioLayout.jsx`, sidebar reducido: Catálogo +
     Mis solicitudes) — sigue existiendo, pero ya no es "descartable": es
     el layout de alguien sin rol, sea temporal o no.
   - Quien ya tiene rol `ALUMNO` ve el mismo `/catalogo` como un ítem más
     de su `AlumnoLayout` normal (`frontend/src/layouts/AlumnoLayout.jsx`)
     — se agrega `{ to: '/catalogo', label: 'Catálogo' }` a su `ITEMS`,
     junto a Inicio/Mis cursos/Notas/Asistencia/Mesas de examen/Opciones.
     Este es un cambio real de código sobre un archivo ya implementado y
     mergeado (Épica 1 Fase 1) — se hace en el commit de esta fase, no
     antes.
2. **`Registrarse` es una pantalla nueva** (`pages/Registrarse.jsx`), no un
   modo del componente `Login` — mismo motivo que el usuario dio
   explícitamente: son flujos distintos, no comparten formulario.
3. **Reusa `PasswordInput`** (ya construido en Épica 1 Fase 3) para el campo
   de contraseña del registro — mismo componente, no se reimplementa.
4. **Wizard de solicitud de carrera con React Hook Form + Zod** (primera
   pantalla del proyecto que lo usa — ver
   [docs/context/frontend.md](../../../../../proyectos/agustina-bermejo-app/docs/context/frontend.md),
   ya estaba anticipado como primer candidato). El upload de los 3
   documentos es parte del mismo flujo, no una pantalla aparte.
5. **Sin React Query todavía**: el volumen de esta fase (catálogo, bandeja,
   una solicitud) sigue siendo chico — se evalúa recién si Épica 2 lo suma
   antes, para no introducirlo por partes.

## Patrones de implementación

- **Strategy** (ya establecido en el proyecto): el ruteo por "rol o sin rol"
  extiende el mismo patrón de `RUTAS_POR_ROL` en vez de agregar un `if`
  especial — un caso más del mapa, no una excepción a la regla.
- **Composición**: el catálogo reusa `GlassCard` para cada ítem (carrera o
  curso) en vez de un componente de card nuevo — mismo criterio de "no
  reimplementar la superficie base" del sistema de diseño.

## Diseño técnico

### Rutas nuevas (`AppRouter.jsx`)

```
/registrarse                    público (redirige a /catalogo si ya hay sesión)
/catalogo                       autenticado, sin rol específico
/mis-solicitudes                autenticado, sin rol específico
/mis-solicitudes/:id             autenticado, sin rol específico, dueño de la solicitud
```

### `AuthContext` — método nuevo

```js
async function register({ nombre, apellido, email, username, password, institutionId }) {
  const tokens = await apiFetch('/auth/register', { method: 'POST', body: JSON.stringify({...}) });
  // mismo patrón que login(): guarda tokens, hidrata con GET /me
}
```

### Componentes/páginas nuevas

```
src/
  layouts/
    AutoservicioLayout.jsx      # sidebar: Catálogo, Mis solicitudes — solo para roles.length === 0
    AlumnoLayout.jsx             # MODIFICADO: suma { to: '/catalogo', label: 'Catálogo' } a ITEMS
  pages/
    Registrarse.jsx
    Catalogo.jsx                 # lista Program[] + Course[], GET /programs + GET /courses
    MisSolicitudes.jsx           # GET /me/program-enrollment-requests
    DetalleSolicitud.jsx         # upload de documentos, estado, motivo si rechazada
```

## Observabilidad

Sin logging propio del frontend (no hay infra de logging de cliente en el
proyecto) — los errores de red ya los maneja `apiFetch` con sus tipos
(`AuthError`, `RateLimitedError`, mensaje genérico por status), mismo
criterio que el resto de las pantallas.

## Tests

Siguiendo [docs/context/testing.md](../../../../../proyectos/agustina-bermejo-app/docs/context/testing.md):

- **Component**: `Registrarse.jsx` — validación de campos requeridos,
  mensaje de error si el username ya existe (409).
- **Component**: `DetalleSolicitud.jsx` — sube un documento, se refleja en
  la lista de subidos; muestra el motivo cuando el estado es `REJECTED`.
- **Integration (crítico)**: flujo completo registro → ver catálogo → pedir
  alta en una carrera → ver la solicitud en `PENDING` en la bandeja — mismo
  criterio que el integration test ya existente de login (flujo de punta a
  punta con MSW, no mockeando componentes internos).

## Alcance

**Implementado por completo** (2026-08-28) — las 4 pantallas: Registrarse,
Catálogo, [[Mis solicitudes]] y [[Detalle de solicitud]] (mockups de estas
dos últimas diseñados y aprobados en esta misma sesión, siguiendo el mismo
sistema Vidrio Líquido que el resto).

**Nota de implementación real**: `apiFetch` (`src/api/client.js`) no
soportaba `FormData` — forzaba siempre `Content-Type: application/json`
sobre cualquier body presente, lo que hubiera roto el multipart de
`agregarDocumento`. Se corrigió la Facade para saltear ese header cuando
`body instanceof FormData` (el browser fija el boundary solo). Es la
primera vez que el frontend sube un archivo — cualquier upload futuro
reusa esta misma corrección, no hace falta repetirla.

**Gap real encontrado, no de esta implementación**: no hay endpoint `GET`
que liste los documentos ya subidos de una solicitud — ver [[Deuda técnica
y gaps de QA]] entrada 9. `DetalleSolicitud.jsx` solo puede reflejar el
estado "subido" durante la sesión del navegador en la que se subió.

**Explícitamente fuera**: catálogo público sin sesión (ver pregunta abierta
de la spec funcional), cualquier pantalla de negocio del alumno ya
matriculado (Épica 2).

## Verificación

- `npm run test` en verde con los tests nuevos.
- Manual: registrarse → ver catálogo → solicitar una carrera → subir los 3
  documentos → como Preceptor (otra sesión), aprobar → recargar como el
  alumno → ver `ProgramEnrollment` reflejado (redirige fuera de
  `/catalogo`, ya tiene rol `ALUMNO` real).
