---
proyecto: agustina-bermejo-app
tipo: spec técnica
estado: implementada
rama base: develop
---

# Spec — Fundación técnica y login local

**Este documento es solo diseño — todavía no se implementó nada de lo que describe.** Está escrito para que lo pueda tomar y ejecutar un agente o desarrollador que **no participó de la conversación donde se decidió el diseño visual** (ver [[Diseño UI - Vidrio Líquido]] para las 26 pantallas mockeadas que esta fundación tiene que soportar). Todas las decisiones están explicadas con su motivo, y cada pieza técnica nombra el archivo/paquete exacto donde va.

## Contexto verificado antes de diseñar

- `frontend/` existe pero es el scaffold default de `create-vite --template react`: `package.json` solo tiene `react`/`react-dom` como dependencias, `src/App.jsx` es la página de ejemplo con el contador. No hay router, no hay cliente HTTP, no hay Tailwind, no hay ningún componente propio. Se arranca de cero sobre esta base, no se reescribe el proyecto.
- El backend expone `POST /auth/login` (`AuthController.java:34`) devolviendo `AuthResponse(accessToken, refreshToken, expiresIn)` — **sin** el rol de la persona en el body de la respuesta.
- El JWT (`JwtService.java:50-54`) sí lleva el rol: `sub` = id de la `Person`, claim `roles` = lista de strings (ej. `["ADMINISTRATIVO"]`). Se puede decodificar client-side, pero **no** es la fuente recomendada de verdad para render condicional — ver decisión 3 abajo.
- `GET /me` existe (`PersonController.java`, mapeado en `/me`) y devuelve el perfil completo de la persona autenticada. Es el endpoint correcto para obtener rol + nombre + datos de perfil después de loguear.
- Rate limiting de login ya implementado (`LoginRateLimiter`, Fase de hardening) — un 429 de `/auth/login` es una respuesta esperada bajo uso intensivo, el cliente HTTP tiene que distinguirlo de un 401.

## Decisiones tomadas

1. **Stack: Vite + React 19 (ya está) + Tailwind CSS + shadcn/ui + Motion (Framer Motion) + React Router + Capacitor.** Tailwind para portar los tokens de Vidrio Líquido a clases utilitarias sin repetir `<style>` por pantalla (los 26 mockups `.dc.html` sí lo hacen, porque cada uno es un artboard aislado — el frontend real no debe). shadcn/ui porque genera componentes propios editables (no una dependencia de UI cerrada) sobre los que aplicar el estilo Vidrio Líquido directamente. Motion para las transiciones spring (`cubic-bezier(0.22,1,0.36,1)`) que hoy están escritas a mano en CSS en cada mockup. Capacitor se agrega recién cuando haya pantallas reales que envolver — instalarlo ahora sin contenido sería trabajo prematuro; esta fase deja el proyecto listo (sin acoplar nada a `window`/DOM que no funcione en un WebView) pero no ejecuta `cap init` todavía.
2. **Un solo archivo de tema, no theming por componente.** `src/theme/tokens.css` centraliza las variables OKLCH de la sección "Sistema de diseño" de [[Diseño UI - Vidrio Líquido]] en `:root`, y `tailwind.config.js` las expone como `colors`/`borderRadius`/`boxShadow` extendidos (`accent`, `surface`, `success`, `warning`, `danger`, `neutral`, con sus variantes `-bg`/`-soft`/`-faint` donde corresponda). Ningún componente vuelve a declarar `oklch(...)` inline.
3. **`AuthContext` se hidrata con `GET /me`, no con el JWT decodificado.** Después de `POST /auth/login`, el token se guarda y de inmediato se llama `GET /me` para obtener `{ id, nombre, roles, ... }`. Decodificar el JWT client-side para leer `roles` funcionaría, pero acoplaría el frontend al formato interno del token (que puede cambiar) en vez de a un contrato de API explícito — `GET /me` ya existe y es ese contrato.
4. **Persistencia de sesión: `accessToken` en memoria (contexto de React), `refreshToken` en `localStorage`.** El `accessToken` no se persiste para reducir superficie de robo por XSS; al recargar la página, si hay `refreshToken` en `localStorage`, se llama `POST /auth/refresh` antes de mostrar cualquier pantalla protegida (spinner de carga inicial). Logout limpia ambos y llama `POST /auth/logout`.
5. **Cliente HTTP: un wrapper fino sobre `fetch`, no una librería nueva.** `src/api/client.js` exporta un `apiFetch(path, options)` que: agrega `Authorization: Bearer <accessToken>` automáticamente, en un 401 intenta un único `POST /auth/refresh` y reintenta la request original una vez (si el refresh también falla, dispara logout), y en un 429 lanza un error tipado `RateLimitedError` para que el componente de Login lo distinga de credenciales inválidas. No se suma Axios/React Query en esta fase — se evalúa agregar React Query en la Épica 2 (Autoservicio del alumno) si el volumen de fetching lo justifica, no antes de tener pantallas reales que lo necesiten.
6. **Ruteo por rol con un layout por rol, no un layout único con menús condicionales gigantes.** `src/layouts/AlumnoLayout.jsx`, `PreceptorLayout.jsx`, `DocenteLayout.jsx`, `AdministrativoLayout.jsx`, `DirectorLayout.jsx` — cada uno arma su propio sidebar (los ítems de nav ya están definidos en cada mockup, ej. `PreceptorOfertaAcademica.dc.html` tiene Inicio/Alumnos/Oferta académica/Mesas de examen/Períodos). Un `<ProtectedRoute rol="...">` en `src/routes/ProtectedRoute.jsx` redirige a `/login` si no hay sesión, y a una página 403 propia si el rol no matchea.
7. **Login sin Google en esta fase.** El mockup (`Login.dc.html`) incluye "Continuar con Google", pero el backend hoy solo soporta `AuthProvider.LOCAL` (ver nota en la pantalla) — el botón se renderiza deshabilitado con tooltip "Próximamente" en vez de omitirse, para no tener que rehacer el layout cuando se agregue en **[[Spec - Login con Google (OAuth)]]** (Fase 2 de esta misma épica).

## Alcance

- Configuración de proyecto: Tailwind, shadcn/ui (`components.json` + primitivas base: `Button`, `Input`, `Card`, `Badge`, `Tabs`, `Dialog` **no usado para flujos de pantalla completa** pero sí para confirmaciones puntuales tipo "¿Cerrar sesión?"), Motion.
- `src/theme/tokens.css` + extensión de `tailwind.config.js` con la paleta completa de [[Diseño UI - Vidrio Líquido]].
- Componentes de layout compartidos: `GlassCard` (el `.card` de los mockups: blur + borde + sombra doble), `MeshBackground` (el fondo con gradiente + manchas radiales), `Sidebar` genérico parametrizado por lista de ítems.
- `src/api/client.js` (`apiFetch`, `RateLimitedError`, `AuthError`).
- `src/context/AuthContext.jsx`: `{ usuario, roles, login(username, password), logout(), cargando }`.
- `src/routes/ProtectedRoute.jsx` + `src/routes/AppRouter.jsx` (definición de rutas top-level, una por rol, delegando a las rutas propias de cada fase de pantallas).
- Pantalla `src/pages/Login.jsx`, mapeada 1:1 a `Login.dc.html` salvo el botón de Google (decisión 7).
- Página 403 (`src/pages/NoAutorizado.jsx`) y página de carga inicial (spinner mientras se resuelve el refresh de sesión).

**Explícitamente fuera de esta fase:**
- Cualquier pantalla de negocio (Alumno, Docente, Preceptor, Administrativo, Director) — eso es la Épica 2 (Autoservicio del alumno) y la Épica 3 (Paneles operativos de staff).
- Login con Google — Fase 2 de esta épica, **[[Spec - Login con Google (OAuth)]]**.
- `cap init`/empaquetado móvil — se hace cuando haya pantallas reales, no antes.

## Diseño técnico

### Estructura de carpetas propuesta (`frontend/src/`)

```
src/
  theme/
    tokens.css
  components/
    ui/                  # primitivas shadcn (Button, Input, Card, Badge, Tabs, Dialog)
    GlassCard.jsx
    MeshBackground.jsx
    Sidebar.jsx
  layouts/
    AlumnoLayout.jsx
    PreceptorLayout.jsx
    DocenteLayout.jsx
    AdministrativoLayout.jsx
    DirectorLayout.jsx
  api/
    client.js
  context/
    AuthContext.jsx
  routes/
    ProtectedRoute.jsx
    AppRouter.jsx
  pages/
    Login.jsx
    NoAutorizado.jsx
```

### `apiFetch` — contrato

```js
// src/api/client.js
export class RateLimitedError extends Error {}
export class AuthError extends Error {}

export async function apiFetch(path, options = {}) {
  // agrega Authorization si hay accessToken en memoria
  // en 401: intenta un refresh único, reintenta la request original
  // en 401 tras el reintento: logout() + AuthError
  // en 429: RateLimitedError con el mensaje del backend
  // en cualquier otro !ok: Error con el body de error del backend (mismo formato que GlobalExceptionHandler)
}
```

### `AuthContext` — contrato

```jsx
// src/context/AuthContext.jsx
const AuthContext = createContext(null);

// login(username, password):
//   1. POST /auth/login -> guarda accessToken (memoria) + refreshToken (localStorage)
//   2. GET /me -> guarda { id, nombre, roles } en estado
//   3. si /auth/login devuelve RateLimitedError, se propaga tal cual para que Login.jsx la muestre
```

### Rutas

```
/login                          -> Login.jsx (público)
/alumno/*                       -> ProtectedRoute rol="ALUMNO"        -> AlumnoLayout
/docente/*                      -> ProtectedRoute rol="DOCENTE"       -> DocenteLayout
/preceptor/*                    -> ProtectedRoute rol="PRECEPTOR"     -> PreceptorLayout
/administrativo/*                -> ProtectedRoute rol="ADMINISTRATIVO" -> AdministrativoLayout
/director/*                     -> ProtectedRoute rol="DIRECTOR"      -> DirectorLayout
/no-autorizado                  -> NoAutorizado.jsx
```

`ProtectedRoute` compara contra `usuario.roles` (array — una `Person` puede, en teoría, tener más de un rol asignado, aunque hoy el alta de staff asigna uno solo por vez): si el rol pedido no está en la lista, redirige a `/no-autorizado`; si no hay sesión, a `/login` guardando la ruta original para volver después del login (`state: { from: location }`, patrón estándar de React Router).

## Preguntas abiertas (menores, no bloquean el arranque)

1. ¿Se necesita "recordarme" (sesión más larga) o el ciclo de `refreshToken` en `localStorage` alcanza para todos los casos de uso? No se pidió explícitamente, se asume que sí alcanza.
2. ¿El logo/nombre de la institución ("Agustina Bermejo", visto en el avatar `AB` de los mockups) es fijo o configurable? Se asume fijo por ahora — no hay multi-tenant en el alcance del proyecto.

## Verificación (cuando se implemente)

- `npm run build` sin errores con Tailwind + shadcn instalados.
- Login con credenciales válidas → redirige al layout del rol correspondiente. Con credenciales inválidas → mensaje de error visible, sin redirigir. Con 429 (6 intentos seguidos) → mensaje distinto ("demasiados intentos"), no se confunde con credenciales inválidas.
- Recargar la página estando logueado → no vuelve a pedir login (usa el `refreshToken` guardado) hasta que ese también expire.
- Entrar a `/director/...` logueado como Alumno → redirige a `/no-autorizado`, no rompe ni queda en blanco.
- Cerrar sesión → limpia `accessToken`/`refreshToken`, redirige a `/login`, y una request protegida posterior falla como no autenticada (verifica que no quedó nada en memoria).
- Los 5 colores semánticos (`accent`, `success`, `warning`, `danger`, `neutral`) y sus variantes `-bg` están disponibles como clases Tailwind (`bg-success-bg text-success`, etc.) y producen visualmente el mismo resultado que los mockups `.dc.html` al comparar lado a lado.
