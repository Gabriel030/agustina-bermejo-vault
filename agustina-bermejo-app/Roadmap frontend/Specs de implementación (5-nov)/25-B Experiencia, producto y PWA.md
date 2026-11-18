---
proyecto: agustina-bermejo-app
tipo: spec de implementación
epica: 25 (bloques C, D y E)
estado: borrador 5-nov-2026, sin aprobar; solo lectura del código, nada ejecutado
base: worktree agustina-bermejo-app-da927a; migraciones: origin/develop llega a V179, origin/master a V110
---

# 25-B Experiencia, producto y PWA

Fuente: [[Épica 25 - Mejoras (rendimiento, robustez, experiencia, producto y PWA)]] bloques 25.C, 25.D, 25.E. Lo que ya cubren [[Épica 27 - Auditoría de pantallas (descubrimiento)]] y [[Épica 28 - Mejoras de flujos (implementación de hallazgos)]] (auditoría por pantalla y backlog Q-/I-/A-/N-) NO se repite acá: los paquetes C y D solo agregan lo transversal que esas épicas no tienen.

## 0. Estado real del código (verificado leyendo, 5-nov)

| Hecho | Evidencia |
|---|---|
| No hay manifest, service worker, íconos PNG ni `theme-color`; el único ícono es `vite.svg` | `frontend/public/` (solo `vite.svg`), `frontend/index.html:4` |
| `<html lang="en">` en una app en castellano | `frontend/index.html:2` |
| Fuentes de Google por CDN (`Sora`, `Manrope`) | `frontend/index.html:5-9` |
| Sin Playwright ni carpeta `e2e/`; los flujos son Vitest + MSW | `frontend/package.json`, `frontend/src/test/flows/` (login, registro) |
| `QueryClient` sin reintentos; mutaciones sin `networkMode` (TanStack pausa mutaciones offline por defecto) | `frontend/src/api/queryClient.js:5-8` |
| Reintentos HTTP: GET/HEAD/PUT/DELETE o POST con `Idempotency-Key`, 3 intentos, circuito | `frontend/src/api/retryPolicy.js:1-20`, `frontend/src/api/idempotencyKey.js` |
| Refresh token en `localStorage`; limpieza de sesión en un único lugar | `frontend/src/api/client.js:70,81`, `frontend/src/context/AuthContext.jsx:29-34` |
| Campana de notificaciones por polling cada 15 s | `frontend/src/features/notifications/hooks/useNotifications.js:8` |
| Notificaciones in-app nacen en DOS caminos: `InAppNotificationChannel.send` (eventos de dominio) e `InAppDeliveryChannel.deliver` (framework de entregas/cobranza) | `backend/.../notification/InAppNotificationChannel.java:26-37`, `.../notification/delivery/service/InAppDeliveryChannel.java:`deliver` |
| Preferencias por evento y canal ya existen (`APP`, `EMAIL`), `notification_preference(person_id,event,channel,enabled)` | `backend/.../identity/entity/NotificationChannel.java`, migración `V56__notification_preference.sql`, UI `frontend/src/features/identity/components/NotificationMatrix.jsx` |
| Matriz de autorización exige una fila por endpoint | `backend/src/test/resources/security/authorization-matrix.csv` (cabecera: `method,path,anonymous,ALUMNO,DOCENTE,PRECEPTOR,ADMINISTRATIVO,DIRECTOR,PLATFORM_ADMIN,ownership,body`) |

## 1. Decisiones fijadas (derivadas de la Épica 25 y 24; cambiarlas = avisar)

1. Una sola estrategia de service worker: `vite-plugin-pwa` con `strategies: 'injectManifest'` (SW propio en `src/sw.js`), porque el push exige código propio en el SW.
2. El SW NUNCA cachea respuestas de la API (host `VITE_API_BASE_URL`): sin ruta registrada = red directa. Solo precache del app shell y fuentes.
3. Offline = lectura primero (decisión 3 de la Épica 25). Escrituras sin conexión fallan rápido con `NetworkError`; no hay cola de escrituras en esta spec.
4. Push: opt-in explícito por dispositivo; el cuerpo del push es genérico (no incluye montos, notas ni nombres) porque aparece en la pantalla de bloqueo.
5. Push es un aviso best-effort; la fuente de verdad sigue siendo la notificación in-app. Sin outbox propio (ver riesgo R-PUSH-1).
6. Pantallas nuevas (tarjeta de push en Mi perfil, banner offline, aviso de actualización): mockup con `ux-advisor` antes de codificar, con los tokens de la dirección B (Épica 26).

## 2. Preguntas abiertas (con recomendación)

| # | Pregunta | Recomendación |
|---|---|---|
| Q1 | ¿Qué datos se guardan offline? | Lista blanca mínima: notificaciones, horarios/comisiones de hoy, avisos. Excluir facturación, notas y datos personales hasta el pentest (24.6). Lo de "notas ya cargadas" del texto de la épica queda como segunda lista blanca opcional |
| Q2 | ¿Fuentes de Google o autoalojadas? | Autoalojar Sora y Manrope en `public/fonts/` (offline real y sin tercero); si no, queda fallback `system-ui` offline |
| Q3 | ¿Push desde ya o solo instalable + offline? | Entregar PKG-01 a 04 y 07 primero; push (PKG-05/06) después, porque exige claves VAPID en el entorno y decisión de privacidad |
| Q4 | Texto del push | Título "Agustina Bermejo" + cuerpo "Tenés una novedad" + deep link; no mostrar el mensaje |
| Q5 | ¿Pruebas de uso con personas reales (25.C2)? | Pendiente de Gabriel: 3 a 5 por rol. Sin respuesta, PKG-C2 queda como plantilla lista |
| Q6 | iOS | Push solo con la PWA instalada (iOS 16.4+); documentarlo en la tarjeta |

## 3. Mapa de paquetes

| Paquete | Qué | Depende de | Mockup | Tokens est. | Toca |
|---|---|---|---|---|---|
| PKG-01 | Accesibilidad y base de experiencia transversal (25.C) | Épica 26.A recomendado | No | 60k | index.html, layouts, test helper |
| PKG-02 | Auditoría heurística y plan de mejoras: guion y plantillas (25.C1-C3) | Épicas 27/28 | No | 30k (solo docs) | Obsidian |
| PKG-03 | Manifest, íconos, instalabilidad | - | Sí (ícono/splash) | 50k | public/, index.html, vite.config.js |
| PKG-04 | Service worker, actualización de versión, shell offline, estado de conexión | PKG-03 | Sí (banner, aviso) | 80k | sw.js, layouts, queryClient |
| PKG-05 | Lectura offline persistida | PKG-04, Q1 | No | 70k | main/App, hooks marcados, AuthContext |
| PKG-06 | Push backend (V180, canal, endpoints) | Q3 | No | 90k | notification/push/*, identity enum, SecurityConfig matrix |
| PKG-07 | Push frontend (suscripción, tarjeta, SW push) | PKG-04, PKG-06 | Sí (tarjeta en Mi perfil) | 70k | sw.js, MiPerfil, hook |
| PKG-08 | Pruebas PWA: Playwright (offline, lento, actualización, sesión vencida) + Lighthouse | PKG-04 | No | 90k | e2e/, CI |
| PKG-09 | Descubrimiento de producto 25.D (documento de propuesta) | Épica 27 B | No | 40k (docs) | Obsidian |

Orden: PKG-01 y PKG-03 en paralelo, luego PKG-04, PKG-05 y PKG-08; PKG-06 y PKG-07 al final. Un solo agente por paquete (las correcciones las hace el mismo).

---

## PKG-01 Accesibilidad y base de experiencia transversal

**1. Objetivo y terminado.** Cerrar defectos transversales de accesibilidad detectables hoy. Terminado: `lang="es"`, enlace "Saltar al contenido", foco visible, objetivos táctiles de 44 px en los controles de cabecera, y pruebas `axe` en verde sobre Login, `NotificationBell`, `Sidebar` y `RoleShell`. Sin pantallas nuevas.

**2. Prerrequisitos.** Ninguna migración. Si la Épica 26.A ya cambió tokens, usar los vigentes (no literales de color). Instalar `vitest-axe`.

**3. Pasos.**
1. `frontend/package.json` (modificar): `npm i -D vitest-axe@^0.1.0 axe-core@^4.10.0`.
2. `frontend/index.html` (modificar): línea 2 `<html lang="es">`.
3. `frontend/src/test/setup.js` (modificar): agregar
```js
import * as axeMatchers from 'vitest-axe/matchers';
import { expect } from 'vitest';
expect.extend(axeMatchers);
```
4. `frontend/src/test/axe.js` (crear):
```js
import { configureAxe } from 'vitest-axe';

export const axe = configureAxe({ rules: { 'color-contrast': { enabled: false } } });
```
(contraste se mide con Lighthouse en PKG-08, jsdom no lo calcula bien).
5. `frontend/src/components/SkipToContent.jsx` (crear):
```jsx
export function SkipToContent({ targetId = 'main-content' }) {
  return (
    <a
      href={`#${targetId}`}
      className="sr-only focus:not-sr-only focus:fixed focus:left-4 focus:top-4 focus:z-50 focus:rounded-xl focus:bg-surface focus:px-4 focus:py-2 focus:text-ink focus:ring-2 focus:ring-ring"
    >
      Saltar al contenido
    </a>
  );
}
```
6. `frontend/src/layouts/RoleShell.jsx` (modificar): renderizar `<SkipToContent />` como primer hijo del `div` raíz y agregar `id="main-content" tabIndex={-1}` al `<main>`. Repetir en `AutoservicioLayout.jsx` y `PublicLayout.jsx` (verificar con `grep -n "<main" frontend/src/layouts/*.jsx`).
7. `frontend/src/features/notifications/components/NotificationBell.jsx` (modificar): el botón ya mide `h-10 w-10` (40 px); subir a `h-11 w-11` (44 px). Repetir para `ThemeToggle.jsx` y el botón de `MobileMenu.jsx` (`grep -n "h-10 w-10" frontend/src/components/*.jsx`).
8. Revisar que todo `button` de ícono tenga `aria-label` (`grep -rn "<button" frontend/src --include=*.jsx -A2 | grep -L aria-label` como guía; corregir los de `src/components/` y `src/layouts/`; no tocar pantallas, eso es Épica 28/Q-07).

**4. Tests.**
- `frontend/src/components/SkipToContent.test.jsx`: `skipLinkIsHiddenUntilFocusedAndTargetsMainContent` (arrange render; act `user.tab()`; assert link con nombre "Saltar al contenido" tiene `href="#main-content"` y recibe foco).
- `frontend/src/layouts/RoleShell.a11y.test.jsx`: `roleShellHasNoAxeViolations` (render con `renderWithProviders`, `expect(await axe(container)).toHaveNoViolations()`).
- `frontend/src/features/notifications/components/NotificationBell.a11y.test.jsx`: `notificationBellHasNoAxeViolations` y `notificationBellAnnouncesUnreadCountInLabel`.
- `frontend/src/pages/Login.a11y.test.jsx` (ruta real: `find frontend/src -name "Login*.jsx"`): `loginFormHasNoAxeViolations`.

**5. Comandos.** `cd frontend && npm run lint && npm run test -- a11y SkipToContent && npm run build`.

**6. Archivos que toca.** index.html, package.json(+lock), test/setup.js, test/axe.js, components/SkipToContent.jsx(+test), layouts/RoleShell.jsx, AutoservicioLayout.jsx, PublicLayout.jsx, NotificationBell.jsx, ThemeToggle.jsx, MobileMenu.jsx, 3 tests a11y.

**7. Riesgos.** R1: tocar `index.html` choca con PKG-03 (mismo archivo) -> mergear PKG-01 primero o resolver el conflicto en 1 línea. R2: subir a 44 px puede romper el alto del `TopHeader` -> verificar en claro/oscuro y 375 px en el navegador.

---

## PKG-02 Auditoría heurística y plan de mejoras (25.C1-C3) — solo documentos

**1. Objetivo.** Producir el guion de pruebas de uso (C2) y la plantilla de priorización (C3) enlazando lo que ya sale de Épicas 27/28. Terminado: 3 notas en Obsidian y el backlog de Épica 28 con columna "Impacto/Esfuerzo" completa.

**2. Prerrequisitos.** Notas de auditoría de Épica 27 existentes. Sin migración.

**3. Pasos.**
1. Crear `Roadmap frontend/Épica 25 - .../Guion de pruebas de uso (25.C2).md`: por rol (ALUMNO, DOCENTE, PRECEPTOR, ADMINISTRATIVO, DIRECTOR) 5 tareas con criterio de éxito, tiempo objetivo y errores a contar. Tareas semilla: alumno (ver horario de hoy, inscribirse a una materia, subir comprobante, ver faltas), docente (tomar asistencia, cargar notas), preceptor (aprobar justificación, armar ciclo), administrativo (revisar comprobante), director (aprobar excepción). Usar `docs/context/test-users.md` (todos `Test1234`).
2. Crear `Plantilla de priorización (25.C3).md`: tabla `ID | Hallazgo | Rol | Impacto 1-5 | Esfuerzo S/M/L | Evidencia (medición o nota) | Épica 28 ID`.
3. Crear `Checklist heurística (25.C1).md`: las 10 heurísticas de Nielsen + estados vacío/error/cargando + teclado/lector/44 px/móvil; cada auditoría de Épica 27 debe marcar cuáles verificó. Delegar el recorrido al agente `ux-advisor` con 1 pantalla por invocación.
4. En la nota de Épica 28 agregar columna "Impacto/Esfuerzo" a las tablas 3.x (sin cambiar IDs).

**4. Tests.** N/A (documentos). Criterio de revisión: cada ítem de Épica 28 tiene evidencia enlazada.

**5. Comandos.** Ninguno.

**6. Archivos.** Solo Obsidian.

**7. Riesgos.** R1: duplicar el trabajo de Épica 27 -> no re-auditar pantallas ya hechas, solo enlazar.

---

## PKG-03 Manifest, íconos e instalabilidad

**1. Objetivo.** La app es instalable en Android Chrome, desktop Chrome/Edge e iOS ("Agregar a inicio"). Terminado: `npm run build` genera `manifest.webmanifest`, íconos 192/512/maskable/apple-touch y `index.html` los referencia; Lighthouse "Installable" en verde (se mide en PKG-08).

**2. Prerrequisitos.** Mockup del ícono y pantalla de arranque con `ux-advisor` (colores de marca de la dirección B). Sin migración.

**3. Pasos.**
1. `cd frontend && npm i -D vite-plugin-pwa@^1.0.3 workbox-precaching@^7.3.0 workbox-routing@^7.3.0 workbox-strategies@^7.3.0 workbox-expiration@^7.3.0 workbox-cacheable-response@^7.3.0 && npm ls vite vite-plugin-pwa` (verificar que el peer acepte vite 7; si no, fijar la versión compatible).
2. `frontend/public/icons/` (crear): `icon-192.png`, `icon-512.png`, `icon-maskable-512.png` (contenido en zona segura 80%), `apple-touch-icon-180.png`, `favicon.svg`. Fuente SVG del isotipo la aporta el diseño aprobado.
3. `frontend/vite.config.js` (modificar): importar y agregar
```js
import { VitePWA } from 'vite-plugin-pwa'
// dentro de plugins:
VitePWA({
  strategies: 'injectManifest',
  srcDir: 'src',
  filename: 'sw.js',
  registerType: 'prompt',
  injectRegister: false,
  manifest: {
    name: 'Agustina Bermejo',
    short_name: 'Agustina B.',
    description: 'Gestión académica del instituto',
    lang: 'es-AR',
    start_url: '/',
    scope: '/',
    display: 'standalone',
    orientation: 'portrait',
    background_color: '#0f172a',
    theme_color: '#0f172a',
    icons: [
      { src: '/icons/icon-192.png', sizes: '192x192', type: 'image/png' },
      { src: '/icons/icon-512.png', sizes: '512x512', type: 'image/png' },
      { src: '/icons/icon-maskable-512.png', sizes: '512x512', type: 'image/png', purpose: 'maskable' },
    ],
  },
  injectManifest: { globPatterns: ['**/*.{js,css,html,svg,png,woff2}'] },
  devOptions: { enabled: false },
}),
```
(los dos colores se reemplazan por los tokens finales de la Épica 26.A; son los únicos hex permitidos porque el manifest no lee CSS).
4. `frontend/index.html` (modificar): reemplazar línea 4 y agregar en `<head>`:
```html
<link rel="icon" type="image/svg+xml" href="/icons/favicon.svg" />
<link rel="apple-touch-icon" href="/icons/apple-touch-icon-180.png" />
<meta name="theme-color" content="#0f172a" />
<meta name="apple-mobile-web-app-capable" content="yes" />
<meta name="apple-mobile-web-app-title" content="Agustina B." />
<meta name="viewport" content="width=device-width, initial-scale=1.0, viewport-fit=cover" />
```
(sacar el `<meta viewport>` anterior, línea 6).
5. `frontend/public/vite.svg` (borrar) tras confirmar con `grep -rn "vite.svg" frontend/src frontend/index.html`.
6. `frontend/src/sw.js` (crear, mínimo hasta PKG-04):
```js
import { precacheAndRoute, cleanupOutdatedCaches } from 'workbox-precaching';

cleanupOutdatedCaches();
precacheAndRoute(self.__WB_MANIFEST);
```

**4. Tests.**
- `frontend/src/pwa/manifest.test.js` `manifestDeclaresInstallableFieldsAndIcons`: arrange lee `vite.config.js` vía import del objeto exportado de un módulo `frontend/pwa.manifest.js` (extraer el objeto `manifest` a ese archivo y usarlo en el config); assert `name`, `display==='standalone'`, `start_url`, íconos 192 y 512 y uno `purpose: 'maskable'`, y que cada `src` exista en `public/` (`fs.existsSync`).
- `frontend/src/pwa/indexHtml.test.js` `indexHtmlLinksManifestIconsAndSpanishLang`: lee `index.html` como texto; assert `lang="es"`, `theme-color`, `apple-touch-icon`.

**5. Comandos.** `cd frontend && npm run lint && npm run test -- pwa && npm run build && ls dist/manifest.webmanifest dist/sw.js dist/icons`.

**6. Archivos.** package.json(+lock), vite.config.js, pwa.manifest.js (nuevo), index.html, src/sw.js, public/icons/*, public/vite.svg (borrado), 2 tests.

**7. Riesgos.** R1: `injectManifest` falla si `self.__WB_MANIFEST` falta en `sw.js` -> el test de build (`ls dist/sw.js`) lo detecta. R2: el plugin con vite 7 -> paso 1 lo verifica. R3: el CSP futuro (pentest) debe permitir `worker-src 'self'` -> anotar en Épica 24.

---

## PKG-04 Service worker, actualización de versión, shell offline y estado de conexión

**1. Objetivo.** Navegar sin red muestra el shell y una página "Sin conexión" en vez del dinosaurio; hay aviso "Nueva versión" con botón; el usuario ve un banner cuando está offline; las mutaciones fallan rápido sin conexión. Terminado: tests de abajo en verde y el SW no intercepta la API.

**2. Prerrequisitos.** PKG-03 mergeado. Mockup de: banner offline, aviso de actualización (toast con acción) y página offline.

**3. Pasos.**
1. `frontend/src/sw.js` (reemplazar):
```js
import { precacheAndRoute, cleanupOutdatedCaches, createHandlerBoundToURL } from 'workbox-precaching';
import { NavigationRoute, registerRoute } from 'workbox-routing';
import { CacheFirst } from 'workbox-strategies';
import { ExpirationPlugin } from 'workbox-expiration';
import { CacheableResponsePlugin } from 'workbox-cacheable-response';

cleanupOutdatedCaches();
precacheAndRoute(self.__WB_MANIFEST);

registerRoute(
  new NavigationRoute(createHandlerBoundToURL('/index.html'), {
    denylist: [/^\/assets\//, /\.[a-z0-9]+$/i],
  }),
);

registerRoute(
  ({ url }) => url.origin === 'https://fonts.gstatic.com',
  new CacheFirst({
    cacheName: 'fonts',
    plugins: [
      new CacheableResponsePlugin({ statuses: [0, 200] }),
      new ExpirationPlugin({ maxEntries: 20, maxAgeSeconds: 60 * 60 * 24 * 365 }),
    ],
  }),
);

self.addEventListener('message', (event) => {
  if (event.data?.type === 'SKIP_WAITING') self.skipWaiting();
});
```
(sin ruta para la API: pasa a la red). Si se resuelve Q2, quitar la ruta de `gstatic` y precachear `/fonts/*.woff2`.
2. `frontend/src/pwa/useOnlineStatus.js` (crear):
```js
import { useSyncExternalStore } from 'react';

function subscribe(callback) {
  window.addEventListener('online', callback);
  window.addEventListener('offline', callback);
  return () => {
    window.removeEventListener('online', callback);
    window.removeEventListener('offline', callback);
  };
}

export function useOnlineStatus() {
  return useSyncExternalStore(subscribe, () => navigator.onLine, () => true);
}
```
3. `frontend/src/pwa/OfflineBanner.jsx` (crear): usa `useOnlineStatus`; si offline renderiza `<div role="status" aria-live="polite">` con ícono `WifiOff` (lucide) y texto "Sin conexión. Podés ver lo último que cargaste; los cambios necesitan internet." Estilo con tokens (`bg-warning-bg text-warning`), sin literales de color. Retorna `null` online.
4. `frontend/src/pwa/UpdatePrompt.jsx` (crear):
```jsx
import { useEffect } from 'react';
import { toast } from 'sonner';
import { useRegisterSW } from 'virtual:pwa-register/react';

export function UpdatePrompt() {
  const { needRefresh: [needRefresh], updateServiceWorker } = useRegisterSW({
    onRegisteredSW(_url, registration) {
      if (registration) setInterval(() => registration.update(), 60 * 60 * 1000);
    },
  });

  useEffect(() => {
    if (!needRefresh) return;
    toast('Hay una versión nueva', {
      duration: Infinity,
      id: 'pwa-update',
      action: { label: 'Actualizar', onClick: () => updateServiceWorker(true) },
    });
  }, [needRefresh, updateServiceWorker]);

  return null;
}
```
5. `frontend/src/vite-env.d.ts` o `jsconfig.json` (modificar): agregar `"types": ["vite-plugin-pwa/react"]` si el editor lo pide; para Vitest agregar alias en `vite.config.js` `test.alias: { 'virtual:pwa-register/react': '/src/test/mocks/pwaRegister.js' }`.
6. `frontend/src/test/mocks/pwaRegister.js` (crear): `export function useRegisterSW() { return { needRefresh: [false, () => {}], offlineReady: [false, () => {}], updateServiceWorker: async () => {} }; }`.
7. `frontend/src/layouts/RoleShell.jsx`, `AutoservicioLayout.jsx`, `PublicLayout.jsx` (modificar): renderizar `<OfflineBanner />` arriba de `<TopHeader />` / contenido. `frontend/src/App.jsx` (modificar): renderizar `<UpdatePrompt />` dentro de `ThemeProvider`, junto a `<Toaster />`.
8. `frontend/src/api/queryClient.js` (modificar):
```js
mutations: { retry: false, networkMode: 'always' },
```
y en `queries` agregar `networkMode: 'offlineFirst'` (sirve el cache aunque no haya red; sin cache falla por `NetworkError`).
9. `frontend/public/offline.html` (crear) estático de respaldo (HTML con estilos en línea mínimos, texto "Sin conexión", botón recargar) y precachearlo: en `sw.js` `precacheAndRoute([...self.__WB_MANIFEST, { url: '/offline.html', revision: '1' }])`; el `NavigationRoute` se envuelve en `try { ... } catch { return caches.match('/offline.html') }` mediante handler propio solo si el shell no está en precache (caso borde: primera visita sin red no tiene SW, no hay solución).

**4. Tests.**
- `frontend/src/pwa/useOnlineStatus.test.jsx` `useOnlineStatusReflectsOnlineAndOfflineEvents`: render del hook; `window.dispatchEvent(new Event('offline'))` con `navigator.onLine` mockeado a false; assert false, luego `online` -> true.
- `frontend/src/pwa/OfflineBanner.test.jsx` `bannerShowsOnlyWhileOffline` y `bannerIsAnnouncedPolitely` (assert `role="status"`).
- `frontend/src/api/queryClient.test.js` `mutationsFailFastWhenOffline`: crear client, `navigator.onLine=false`, ejecutar `mutate` con `mutationFn` que rechaza `NetworkError`; assert estado `error` (no `paused`). Y `queriesDefaultToOfflineFirst`.
- `frontend/src/pwa/UpdatePrompt.test.jsx` `updatePromptOffersRefreshWhenNewVersionIsWaiting`: mock de `useRegisterSW` con `needRefresh [true]`; assert toast con botón "Actualizar" que llama `updateServiceWorker(true)`.
- `frontend/src/pwa/sw.test.js` `serviceWorkerDoesNotRegisterApiRoutes`: lee `src/sw.js` como texto; assert que no contiene `VITE_API_BASE_URL`, `/api`, ni `apiFetch` y que contiene `SKIP_WAITING`.

**5. Comandos.** `cd frontend && npm run lint && npm run test -- pwa queryClient && npm run build && npm run preview` y verificar en DevTools > Application que el SW activa (dato a reportar: no verificado si no se corre en navegador).

**6. Archivos.** src/sw.js, src/pwa/{useOnlineStatus.js,OfflineBanner.jsx,UpdatePrompt.jsx}, test/mocks/pwaRegister.js, vite.config.js(test.alias), layouts (3), App.jsx, api/queryClient.js, public/offline.html + 5 tests.

**7. Riesgos.** R1 (consistencia): `networkMode: 'always'` en mutaciones evita que TanStack encole POST sin `Idempotency-Key` y los reenvíe al volver la red -> es el motivo del paso 8. R2: SW viejo sirviendo JS viejo tras un deploy -> `cleanupOutdatedCaches` + aviso de actualización; probar en PKG-08 (caso "actualización de versión"). R3: `refetchInterval: 15_000` de la campana seguirá disparando fallos offline -> en `useNotifications.js` agregar `refetchIntervalInBackground: false` y `refetchInterval: () => (navigator.onLine ? 15_000 : false)`.

---

## PKG-05 Lectura offline persistida

**1. Objetivo.** Con la PWA abierta sin red se ven los últimos datos de la lista blanca (Q1) y se borran al cerrar sesión. Terminado: cache en IndexedDB solo con queries marcadas `meta.offline`, máx. 24 h, purgada en logout y al cambiar de usuario.

**2. Prerrequisitos.** PKG-04. Q1 respondida (si no, usar la recomendación). Sin migración.

**3. Pasos.**
1. `cd frontend && npm i @tanstack/react-query-persist-client@^5.102.0 @tanstack/query-async-storage-persister@^5.102.0 idb-keyval@^6.2.1`.
2. `frontend/src/api/offlinePersistence.js` (crear):
```js
import { createAsyncStoragePersister } from '@tanstack/query-async-storage-persister';
import { del, get, set } from 'idb-keyval';

export const OFFLINE_CACHE_KEY = 'offline-query-cache';
export const OFFLINE_MAX_AGE_MS = 24 * 60 * 60 * 1000;

export const offlinePersister = createAsyncStoragePersister({
  key: OFFLINE_CACHE_KEY,
  storage: {
    getItem: (key) => get(key),
    setItem: (key, value) => set(key, value),
    removeItem: (key) => del(key),
  },
});

export const offlineDehydrateOptions = {
  shouldDehydrateQuery: (query) => query.state.status === 'success' && query.meta?.offline === true,
};

export async function clearOfflineCache() {
  await del(OFFLINE_CACHE_KEY);
}
```
3. `frontend/src/App.jsx` (modificar): sustituir `QueryClientProvider` por
```jsx
<PersistQueryClientProvider
  client={queryClient}
  persistOptions={{
    persister: offlinePersister,
    maxAge: OFFLINE_MAX_AGE_MS,
    buster: import.meta.env.VITE_APP_VERSION ?? 'dev',
    dehydrateOptions: offlineDehydrateOptions,
  }}
>
```
y fijar `gcTime: OFFLINE_MAX_AGE_MS` en `createQueryClient` (`defaultOptions.queries.gcTime`), requisito de la persistencia.
4. `frontend/src/context/AuthContext.jsx` (modificar `limpiarSesion`, línea 29-34): llamar `clearOfflineCache()` y `queryClient.clear()` (obtener el client con `useQueryClient()` dentro de `AuthProvider`; está bajo `QueryClientProvider`, ver `App.jsx`). Hacer lo mismo en `logout` y en `login` antes de guardar tokens nuevos (evita ver datos del usuario anterior).
5. `frontend/vite.config.js` (modificar): `define: { 'import.meta.env.VITE_APP_VERSION': JSON.stringify(process.env.GITHUB_SHA ?? Date.now().toString()) }`.
6. Marcar la lista blanca con `meta: { offline: true }`: `frontend/src/features/notifications/hooks/useNotifications.js` (`useMisNotificaciones`) y los hooks de horarios/comisiones del día (localizar con `grep -rn "useQuery" frontend/src/features/workspace frontend/src/features/attendance frontend/src/features/academic-structure | grep -i "horario\|schedule\|comision\|section"`). NO marcar facturación ni notas ni datos personales.

**4. Tests.**
- `frontend/src/api/offlinePersistence.test.js` `onlyQueriesFlaggedOfflineAreDehydrated`: arrange dos queries (una con `meta.offline`, otra sin), assert `shouldDehydrateQuery` true/false; `dehydrationSkipsErroredQueries`.
- `frontend/src/context/AuthContext.test.jsx` (agregar): `logoutClearsOfflineCacheAndQueryClient` (spy sobre `clearOfflineCache`, assert llamado y `queryClient.getQueryCache().getAll()` vacío) y `loginAsDifferentUserDoesNotExposePreviousUserCache`.
- `frontend/src/features/notifications/hooks/useNotifications.test.jsx` `notificationsQueryIsMarkedForOfflineAndStopsPollingWhenOffline`.
- `frontend/src/api/offlinePersistence.guard.test.js` `billingAndGradesQueriesAreNeverMarkedOffline`: recorre con `fs` los hooks de `features/billing` y `features/evaluation` y falla si aparece `offline: true`.

**5. Comandos.** `cd frontend && npm run lint && npm run test && npm run build`.

**6. Archivos.** package.json(+lock), api/offlinePersistence.js, api/queryClient.js, App.jsx, context/AuthContext.jsx, vite.config.js, hooks marcados, 4 tests.

**7. Riesgos.** R1 (datos sensibles en el dispositivo): lista blanca + guard test + purga en logout; riesgo residual si el dispositivo es compartido y el usuario no cierra sesión -> documentar y revisar en el pentest (24.6), decisión de cifrado diferida. R2: datos viejos -> `maxAge` 24 h y cada pantalla muestra "Última actualización" (si se pide, mockup). R3: cambio de forma de una respuesta tras un deploy -> `buster` por versión descarta el cache.

---

## PKG-06 Push backend

**1. Objetivo.** El backend guarda suscripciones Web Push por dispositivo y envía un aviso genérico cuando se crea una notificación in-app, respetando la preferencia `PUSH` del usuario. Terminado: ITs en verde, matriz de autorización completa y envío fuera de la transacción.

**2. Prerrequisitos.** Q3, Q4. **Migración: `V180__push_subscription.sql`** (verificar antes de crear: `git fetch origin && git ls-tree -r origin/develop --name-only | grep db/migration | sort -V | tail -2` y lo mismo con `origin/master`; usar el siguiente número libre). Claves VAPID en entorno: generarlas una vez (`npx web-push generate-vapid-keys`) y cargarlas como `APP_PUSH_VAPID_PUBLIC_KEY`, `APP_PUSH_VAPID_PRIVATE_KEY`, `APP_PUSH_SUBJECT` (mailto institucional). Sin claves el módulo queda apagado y `GET /me/push-config` devuelve 404 `PUSH_DISABLED`.

**3. Pasos.** (Patrón del repo: `controller / usecase / service / entity / repository / dto / exception`, ver `docs/context/backend.md` y `notification/delivery/usecase`.)
1. `backend/pom.xml` (modificar): dependencias `nl.martijndwars:web-push:5.1.1` y `org.bouncycastle:bcprov-jdk18on` (versión que ya traiga Spring Boot BOM; verificar con `./mvnw dependency:tree | grep bouncy`). Después correr `./mvnw -q dependency-check` solo si el CI lo exige.
2. `backend/src/main/resources/db/migration/V180__push_subscription.sql` (crear):
```sql
create table push_subscription (
    id bigint generated by default as identity,
    person_id bigint not null,
    endpoint varchar(700) not null,
    p256dh varchar(200) not null,
    auth varchar(100) not null,
    user_agent varchar(300),
    created_at timestamp(6) not null,
    last_success_at timestamp(6),
    failure_count integer not null default 0,
    primary key (id),
    constraint fk_push_subscription_person foreign key (person_id) references person (id) on delete cascade,
    constraint uq_push_subscription_endpoint unique (endpoint)
);
create index idx_push_subscription_person on push_subscription (person_id);
```
3. `identity/entity/NotificationChannel.java` (modificar): agregar `PUSH` al enum (`APP, EMAIL, PUSH`). Verificar `NotificationEvent.isMandatoryOn(PUSH)` = false para todos los eventos (`identity/entity/NotificationEvent.java:24`) y que `NotificationMatrix.jsx` (front) tolere la columna nueva.
4. `identity/api/NotificationPreferenceFinder.java` (modificar): agregar
```java
public boolean isPushEnabled(Long personId, NotificationEvent event) {
    return isEnabled(personId, event, NotificationChannel.PUSH);
}
```
5. `notification/push/entity/PushSubscription.java` (crear): `@Entity @Table(name="push_subscription") @Getter @Builder @NoArgsConstructor(access=PROTECTED) @AllArgsConstructor` con `Long id; @ManyToOne(fetch=LAZY) Person person; String endpoint; String p256dh; String auth; String userAgent; LocalDateTime createdAt; LocalDateTime lastSuccessAt; int failureCount;` y métodos `void markDelivered(LocalDateTime now)` (`lastSuccessAt=now; failureCount=0`) y `void markFailed()` (`failureCount++`).
6. `notification/push/repository/PushSubscriptionRepository.java` (crear):
```java
public interface PushSubscriptionRepository extends JpaRepository<PushSubscription, Long> {
    Optional<PushSubscription> findByEndpoint(String endpoint);
    List<PushSubscription> findByPersonId(Long personId);
    void deleteByEndpoint(String endpoint);
}
```
7. DTOs (`notification/push/dto/`): `record PushSubscriptionRequest(@NotBlank @Size(max=700) String endpoint, @NotNull @Valid Keys keys, @Size(max=300) String userAgent) { public record Keys(@NotBlank String p256dh, @NotBlank String auth) {} }`, `record PushSubscriptionResponse(Long id)`, `record PushConfigResponse(String publicKey)`.
8. `notification/push/usecase/RegisterPushSubscriptionUseCase.java`: `PushSubscriptionResponse register(Long personId, PushSubscriptionRequest request);` y `RegisterPushSubscriptionService` con `@Transactional`: busca por `endpoint`; si existe y es de otra persona la reasigna (mismo dispositivo, otro usuario); si no existe la crea. Idempotente (misma entrada = mismo `id`). Unique constraint como segunda red: capturar `DataIntegrityViolationException` y reintentar `findByEndpoint` una vez.
9. `notification/push/usecase/RemovePushSubscriptionUseCase.java`: `void remove(Long personId, Long subscriptionId);` servicio `@Transactional`: si no existe o es de otra persona lanza `PushSubscriptionNotFoundException` (404, mismo para ajeno, como `OwnershipKind.strangerStatus` del alumno).
10. `notification/push/exception/PushSubscriptionNotFoundException.java` (404, patrón de excepciones de `shared/exception`; implementa `ReportsErrorCode` para código `PUSH_SUBSCRIPTION_NOT_FOUND`) y `PushDisabledException` (404, `PUSH_DISABLED`).
11. `notification/push/controller/MePushController.java` (crear):
```java
@RestController
public class MePushController {
    @GetMapping("/me/push-config") public PushConfigResponse config()
    @PutMapping("/me/push-subscriptions") public PushSubscriptionResponse register(@Valid @RequestBody PushSubscriptionRequest request)
    @DeleteMapping("/me/push-subscriptions/{id}") @ResponseStatus(HttpStatus.NO_CONTENT) public void remove(@PathVariable Long id)
}
```
(persona actual vía `CurrentPersonService.resolveCurrentPerson().getId()`, igual que `MeNotificationController`). `PUT` en vez de `POST` para que el front lo reintente solo (política 24.2).
12. `notification/push/config/PushProperties.java`: `@ConfigurationProperties("app.push") record PushProperties(String vapidPublicKey, String vapidPrivateKey, String subject) { boolean enabled() }`; `application.properties`: `app.push.vapid-public-key=${APP_PUSH_VAPID_PUBLIC_KEY:}` (y las otras dos).
13. `notification/push/config/PushExecutorConfig.java`: `@Bean("pushExecutor") ThreadPoolTaskExecutor` core 2, max 4, queue 200, `RejectedExecutionHandler` = descartar y loguear (política de `docs/context/overload-protection.md`: sin crecimiento sin tope).
14. Evento: `notification/InAppNotificationCreated.java` (crear) `public record InAppNotificationCreated(Long personId, NotificationType type, String relatedEntityType, Long relatedEntityId) {}`. Modificar `InAppNotificationChannel.send` (tras `notificationRepository.save`) y `InAppDeliveryChannel.deliver` (tras `notificationRepository.save`) para inyectar `ApplicationEventPublisher` y publicar el evento.
15. `notification/push/service/WebPushSender.java` (crear):
```java
@Component
public class WebPushSender {
    @Async("pushExecutor")
    @TransactionalEventListener(phase = TransactionPhase.AFTER_COMMIT)
    public void onNotificationCreated(InAppNotificationCreated event)
}
```
Lógica: si `!properties.enabled()` salir; si `UserPreferenceEventResolver.resolve(type)` presente y `!preferenceFinder.isPushEnabled(personId, e)` salir; armar `PushPayloadFactory.build(event)` (JSON `{"title":"Agustina Bermejo","body":"Tenés una novedad","url":"/...","tag":"<type>"}`; `url` con las mismas reglas de `NotificationBell.jsx:34-46`: anuncios -> `/alumno/inicio?aviso={id}`, `PROGRAM_APPLICATION_APPROVED` -> `/mis-solicitudes/{id}`, resto `/`); por cada suscripción de la persona enviar con `PushService`; respuesta 404/410 -> borrar suscripción; otro error -> `markFailed()` y borrar a los 5 fallos; éxito -> `markDelivered`. Cada envío en su `try/catch` (una suscripción rota no frena las otras) y con timeout de 5 s. Como `@TransactionalEventListener` + `@Async` necesitan transacción propia para actualizar, el borrado/actualización va en `PushSubscriptionMaintenanceService` con `@Transactional(propagation = REQUIRES_NEW)`.
16. `SecurityConfig` (`backend/.../config/SecurityConfig.java:100`): sin cambio (cae en `authenticatedExceptPlatformAdmin`); verificar con la matriz.
17. Matriz: agregar a `backend/src/test/resources/security/authorization-matrix.csv`:
```
GET,/me/push-config,DENY,ALLOW,ALLOW,ALLOW,ALLOW,ALLOW,DENY,,
PUT,/me/push-subscriptions,DENY,ALLOW,ALLOW,ALLOW,ALLOW,ALLOW,DENY,,{"endpoint":"https://push.example/x","keys":{"p256dh":"a","auth":"b"}}
DELETE,/me/push-subscriptions/{id},DENY,ALLOW,ALLOW,ALLOW,ALLOW,ALLOW,DENY,,
```
(revisar formato de `body` y de `ownership` en filas vecinas, p. ej. `grep -n "me/notifications" authorization-matrix.csv`, y agregar la fila `ownership` correspondiente en `AuthorizationMatrixOwnershipTest` si el DELETE debe probar dueño vs ajeno).

**4. Tests (backend, JUnit).**
- `RegisterPushSubscriptionServiceIT` `registerIsIdempotentForSameEndpoint`, `registerReassignsEndpointToCurrentPerson`, `concurrentRegistrationsOfSameEndpointCreateOneRow` (dos hilos reales, assert 1 fila).
- `RemovePushSubscriptionServiceIT` `removeDeletesOwnSubscription`, `removeOfStrangerSubscriptionReturnsNotFound`.
- `MePushControllerIT` `configReturnsPublicKeyWhenEnabled`, `configReturnsNotFoundWhenDisabled`, `putWithBlankEndpointReturnsBadRequest`.
- `WebPushSenderTest` (Mockito, `PushService` falso) `sendsGenericPayloadWithoutMessageContent`, `skipsWhenPushPreferenceDisabled`, `deletesSubscriptionOnGone410`, `keepsSendingToOtherSubscriptionsWhenOneFails`, `doesNothingWhenVapidKeysAreMissing`.
- `PushPayloadFactoryTest` `announcementPayloadLinksToStudentHomeWithNoticeId`, `unknownTypeLinksToRoot`.
- `NotificationPushAfterCommitIT` `pushIsNotSentWhenTransactionRollsBack` (publicar evento dentro de tx revertida; assert 0 envíos) y `inAppNotificationIsCreatedEvenIfPushFails`.
- `AuthorizationMatrixTest` / `AuthorizationMatrixCompletenessTest` existentes deben pasar con las filas nuevas.

**5. Comandos.** `cd backend && ./mvnw -q -Dtest='*Push*Test,*Push*IT,AuthorizationMatrix*' test` (necesita Docker) y, antes del PR, `./mvnw clean verify`; luego confirmar exit code y `target/surefire-reports/*.txt` (ver `docs/context/workflow.md:49`). Si aparecen violaciones Modulith, revisar `docs/context/modules.md` (el módulo `notification` ya consume `identity.api`).

**6. Archivos.** pom.xml; V180__push_subscription.sql; application.properties; identity/entity/NotificationChannel.java; identity/api/NotificationPreferenceFinder.java; notification/InAppNotificationChannel.java; notification/delivery/service/InAppDeliveryChannel.java; notification/InAppNotificationCreated.java; notification/push/{entity,repository,dto,usecase,service,controller,exception,config}/*; authorization-matrix.csv; tests listados.

**7. Riesgos.** R-PUSH-1 (consistencia): el push sale después del commit y es best-effort; si el proceso cae entre commit y envío, se pierde el aviso pero la notificación in-app queda (fuente de verdad); se acepta, sin outbox, porque un push perdido no cambia datos. R-PUSH-2: llamada HTTP dentro de la transacción -> evitado con `AFTER_COMMIT` + `@Async` acotado. R-PUSH-3: privacidad en pantalla de bloqueo -> payload genérico, probado por `sendsGenericPayloadWithoutMessageContent`. R-PUSH-4: reasignar el endpoint entre usuarios evita que un dispositivo compartido reciba avisos del usuario anterior. R-PUSH-5: la dependencia nueva entra al escaneo de dependencias del CI -> correrlo local.

---

## PKG-07 Push frontend

**1. Objetivo.** Desde Mi perfil el usuario activa o desactiva avisos en ese dispositivo; el SW muestra el push y abre la pantalla correcta. Terminado: tests en verde; en iOS aparece la aclaración "instalá la app en el inicio".

**2. Prerrequisitos.** PKG-04 y PKG-06 mergeados. Mockup con `ux-advisor` de la tarjeta "Avisos en este dispositivo" (estados: no soportado, bloqueado por el navegador, desactivado, activado, error) y de la columna Push en `NotificationMatrix`.

**3. Pasos.**
1. `frontend/src/features/notifications/api.js` (crear o ampliar) con `fetchPushConfig = () => apiFetch('/me/push-config')`, `savePushSubscription = (body) => apiFetch('/me/push-subscriptions', { method: 'PUT', body: JSON.stringify(body) })`, `deletePushSubscription = (id) => apiFetch(`/me/push-subscriptions/${id}`, { method: 'DELETE' })`.
2. `frontend/src/features/notifications/lib/pushSupport.js` (crear):
```js
export function getPushSupport() {
  if (!('serviceWorker' in navigator) || !('PushManager' in window) || !('Notification' in window)) return 'unsupported';
  return Notification.permission === 'denied' ? 'blocked' : 'available';
}

export function urlBase64ToUint8Array(base64) {
  const padded = base64.padEnd(base64.length + ((4 - (base64.length % 4)) % 4), '=');
  const raw = atob(padded.replace(/-/g, '+').replace(/_/g, '/'));
  return Uint8Array.from(raw, (char) => char.charCodeAt(0));
}
```
3. `frontend/src/features/notifications/hooks/usePushSubscription.js` (crear): `useMutation` `enablePush` (pide permiso con `Notification.requestPermission()`, `registration = await navigator.serviceWorker.ready`, `registration.pushManager.subscribe({ userVisibleOnly: true, applicationServerKey })`, `PUT` con `{ endpoint, keys: { p256dh, auth } , userAgent: navigator.userAgent.slice(0,300) }` usando `subscription.toJSON()`, guarda el `id` en `localStorage['pushSubscriptionId']`) y `disablePush` (`subscription.unsubscribe()` + `DELETE` del `id` guardado). Expone `status: 'unsupported'|'blocked'|'off'|'on'`. Envolver `localStorage` en try/catch.
4. `frontend/src/features/notifications/components/PushDeviceCard.jsx` (crear) con el diseño aprobado; texto visible en castellano: "Avisos en este dispositivo", "Activar avisos", "Desactivar", "Tu navegador bloqueó los avisos. Habilitalos desde la configuración del sitio.", "En iPhone, primero instalá la app desde Compartir > Agregar a inicio." Reusar `GlassCard`/card plana de la dirección B, `Button`, `StatusPill`.
5. `frontend/src/features/identity/pages/MiPerfil.jsx` (modificar): montar `PushDeviceCard` debajo de `NotificationMatrix`. `NotificationMatrix.jsx` (modificar): agregar columna "Push" para los eventos que no sean obligatorios.
6. `frontend/src/sw.js` (modificar, agregar):
```js
self.addEventListener('push', (event) => {
  const data = event.data?.json() ?? {};
  event.waitUntil(
    self.registration.showNotification(data.title ?? 'Agustina Bermejo', {
      body: data.body ?? 'Tenés una novedad',
      icon: '/icons/icon-192.png',
      badge: '/icons/icon-192.png',
      tag: data.tag,
      data: { url: data.url ?? '/' },
    }),
  );
});

self.addEventListener('notificationclick', (event) => {
  event.notification.close();
  const url = event.notification.data?.url ?? '/';
  event.waitUntil(
    self.clients.matchAll({ type: 'window', includeUncontrolled: true }).then((clients) => {
      const open = clients.find((client) => 'focus' in client);
      if (open) {
        open.navigate(url);
        return open.focus();
      }
      return self.clients.openWindow(url);
    }),
  );
});
```
7. `AuthContext.jsx` (modificar `logout`): antes de limpiar tokens llamar `disablePush` silencioso (try/catch) para que un dispositivo compartido no reciba avisos del usuario anterior.

**4. Tests.**
- `pushSupport.test.js` `reportsUnsupportedWithoutServiceWorker`, `reportsBlockedWhenPermissionDenied`, `urlBase64ToUint8ArrayDecodesVapidKey`.
- `usePushSubscription.test.jsx` `enablePushRegistersSubscriptionWithBackend` (mock `navigator.serviceWorker.ready` y `pushManager.subscribe`; MSW intercepta `PUT /me/push-subscriptions`; assert body con `endpoint` y `keys`), `enablePushDoesNothingWhenPermissionDenied`, `disablePushUnsubscribesAndDeletesRemote`.
- `PushDeviceCard.test.jsx` `showsInstallHintOnIosWhenNotStandalone`, `showsBlockedMessageWhenPermissionDenied`, `toggleCallsEnableAndDisable`.
- `AuthContext.test.jsx` (agregar) `logoutDisablesPushForThisDevice`.
- Contrato: agregar los 3 endpoints a `frontend/src/test/contract/` si el OpenAPI de `contracts/openapi.json` ya los incluye (regenerar desde backend: ver `docs/context/testing.md`).

**5. Comandos.** `cd frontend && npm run lint && npm run test && npm run build`. Prueba manual (declarar como no verificado si no se hace): Chrome Android con la PWA instalada, enviar una notificación de aviso y confirmar el push; Safari iOS 16.4+ instalada.

**6. Archivos.** sw.js, features/notifications/{api.js,lib/pushSupport.js,hooks/usePushSubscription.js,components/PushDeviceCard.jsx}, features/identity/{pages/MiPerfil.jsx,components/NotificationMatrix.jsx}, context/AuthContext.jsx, 4 tests.

**7. Riesgos.** R1: permiso denegado es irreversible desde la app -> pedir permiso solo tras el clic del usuario (nunca al cargar), con explicación previa. R2: suscripción huérfana si el usuario borra datos del sitio -> el backend la elimina al recibir 410 (PKG-06). R3: clave VAPID rotada invalida todas las suscripciones -> `PUT` re-suscribe al abrir la tarjeta si `applicationServerKey` cambió (comparar con `subscription.options.applicationServerKey`).

---

## PKG-08 Pruebas de la PWA (25.E3)

**1. Objetivo.** Matriz caso de uso × estado automatizada. Terminado: Playwright corre en local contra `vite preview` + backend de demo, con los estados online, offline, conexión lenta, reanudación, actualización de versión y sesión vencida; Lighthouse PWA/Performance/Accessibility con presupuestos.

**2. Prerrequisitos.** PKG-04 (y PKG-05/07 para sus casos). Backend de pruebas en perfil `local,demo` (ver `docs/context/test-users.md`, contraseña `Test1234`). Playwright no está instalado hoy. Sin migración.

**3. Pasos.**
1. `cd frontend && npm i -D @playwright/test@^1.50.0 @lhci/cli@^0.14.0 && npx playwright install chromium webkit`.
2. `frontend/playwright.config.js` (crear):
```js
import { defineConfig } from '@playwright/test';

export default defineConfig({
  testDir: './e2e',
  retries: 1,
  use: { baseURL: 'http://localhost:4173', serviceWorkers: 'allow' },
  webServer: { command: 'npm run build && npm run preview -- --port 4173', port: 4173, reuseExistingServer: true },
  projects: [{ name: 'chromium', use: { browserName: 'chromium' } }, { name: 'webkit', use: { browserName: 'webkit' } }],
});
```
3. `frontend/e2e/helpers/login.js` (crear): `export async function loginAs(page, username) { await page.goto('/login'); ... }` con los usuarios `.demo` de `docs/context/test-users.md`.
4. Escenarios en `frontend/e2e/` (cada uno en su archivo):
   - `install.spec.js`: manifest accesible y SW activo (`await page.evaluate(() => navigator.serviceWorker.ready)`).
   - `offline-shell.spec.js`: tras login y carga, `context.setOffline(true)`, recargar: aparece shell y `OfflineBanner`.
   - `offline-read.spec.js`: con PKG-05, la lista de notificaciones sigue visible offline; tras logout el IndexedDB `keyval-store` queda sin `offline-query-cache`.
   - `offline-write.spec.js`: offline, intentar una escritura (p. ej. marcar notificación como leída): aparece error de conexión y NO se encola; al volver online no se reenvía sola (assert con `page.route` contando pedidos).
   - `slow-network.spec.js`: throttling vía CDP (`Network.emulateNetworkConditions`), el shell carga y aparece el esqueleto.
   - `resume.spec.js`: `context.setOffline(true)`, esperar, `setOffline(false)` + evento `online`: el banner desaparece y las queries se refrescan.
   - `update.spec.js`: publicar dos builds con distinto `VITE_APP_VERSION`; con el SW viejo activo aparece el aviso "Hay una versión nueva" y "Actualizar" recarga con el nuevo.
   - `session-expired.spec.js`: `page.route('**/me', ...)` responde 401 y `/auth/refresh` 401: vuelve a login sin bucle (assert pedidos a `/me` <= 3, por Épica 24.0).
   - `push.spec.js` (solo chromium): conceder permiso de notificaciones con `context.grantPermissions(['notifications'])` y verificar el registro `PUT /me/push-subscriptions`.
5. `frontend/lighthouserc.json` (crear): URLs `/login` y `/alumno/inicio` (con cookie/storage de sesión por script), `preset: mobile`, aserciones: `categories:pwa >= 0.9`... (la categoría PWA fue retirada en Lighthouse 12; usar auditorías `installable-manifest`, `service-worker`, `themed-omnibox`, `viewport`), `categories:accessibility >= 0.95`, `largest-contentful-paint <= 2500`, `cumulative-layout-shift <= 0.1`, `total-blocking-time <= 300`. Confirmar qué auditorías existen en la versión instalada.
6. `frontend/package.json` (modificar scripts): `"e2e": "playwright test"`, `"lighthouse": "lhci autorun"`.
7. `.github/workflows/ci.yml` (modificar, job frontend): agregar paso opcional `npm run e2e -- --project=chromium` detrás de `if: github.event_name == 'push'`; dado que el CI de Actions está sin minutos (memoria 9-oct), se exige correr `npm run e2e` y `npm run lighthouse` en local antes del PR y pegar el resultado en el PR.

**4. Tests.** Son los de arriba; nombres de los `test(...)`: `appIsInstallableAndServiceWorkerActivates`, `shellLoadsOfflineAfterFirstVisit`, `whitelistedDataReadableOffline`, `offlineWriteFailsFastAndIsNotQueued`, `shellLoadsOnSlow3g`, `appRecoversWhenConnectionReturns`, `newVersionShowsUpdatePromptAndReloads`, `expiredSessionRedirectsToLoginWithoutRequestLoop`, `pushSubscriptionIsRegisteredAfterPermissionGranted`.

**5. Comandos.** `cd frontend && npm run build && npm run e2e && npm run lighthouse`.

**6. Archivos.** package.json(+lock), playwright.config.js, lighthouserc.json, e2e/*, .github/workflows/ci.yml, `.gitignore` (agregar `playwright-report/`, `test-results/`, `.lighthouseci/`).

**7. Riesgos.** R1: tests dependientes de un backend con datos -> usar `page.route` para fijar respuestas en los casos de red y backend demo solo para el login. R2: flakiness del SW entre tests -> `serviceWorkers: 'allow'` con contexto nuevo por test y `await registration.unregister()` en `afterEach`. R3: webkit no soporta `setOffline` igual que chromium en todos los casos -> marcar webkit como informativo si falla por limitación del motor, y anotarlo en la nota de resultados.

---

## PKG-09 Descubrimiento de producto (25.D1-D2) — documento

**1. Objetivo.** Lista priorizada de funciones para una academia, cruzada con lo que ya existe y con el backlog de Épica 28, con decisiones para Gabriel. Terminado: una nota `Propuesta de producto para academias (25.D).md` con la tabla y 5 decisiones.

**2. Prerrequisitos.** Notas B de Épica 27 (ángulo producto). Sin migración. No hay código.

**3. Pasos.**
1. Crear la nota en la carpeta de Épica 25 con tabla `Función | Rol | Valor | Esfuerzo | Estado hoy (Listo/Parcial/Falta, con archivo:línea) | Épica/ID existente | Add-on (sí/no) | Riesgo`.
2. Semilla de filas a verificar leyendo el código (no asumir): comunicación con familias, agenda y recordatorios (ya hay avisos y notificaciones: `notification/*`), calendario académico (feriados: `HolidayController`), certificados (Épicas 21 y 23), asistencia por QR, tablero de riesgo de deserción (asistencia/pagos: Épica 15), encuestas, portal de familias, videollamadas (depende de Modalidad, I-07), importación masiva (A-07 parking), becas/descuentos (billing), mensajería, biblioteca.
3. Para el estudio de competidores delegar a un agente de investigación con tope 40k tokens y exigir fuentes; marcar lo que sea inferencia.
4. Cerrar con las decisiones: qué módulos son add-on (Épica 19, venta por instituto), prioridad, y dependencias con facturación pausada.

**4. Tests.** N/A. Revisión: cada fila "Listo/Parcial" tiene `archivo:línea`.

**5. Comandos.** Ninguno.

**6. Archivos.** Solo Obsidian.

**7. Riesgos.** R1: proponer lo que ya existe -> columna "Estado hoy" obligatoria. R2: ruido de funciones fuera del MVP -> separar "MVP", "Add-on", "Descartado".

---

## 4. Checklist global de entrega (por paquete de código)

1. Rama propia desde `origin/develop`, PR a `develop` (`--base develop`), commit y push con aprobación de Gabriel.
2. Frontend: `cd frontend && npm ci && npm run lint && npm run build && npm run test` en verde.
3. Backend (PKG-06): `cd backend && ./mvnw clean verify` en verde.
4. Identificadores en inglés, cero comentarios en código nuevo (los esqueletos de arriba ya vienen sin comentarios), texto visible en castellano.
5. No verificado en esta spec: ningún comando fue ejecutado; versiones de librerías, compatibilidad `vite-plugin-pwa` con Vite 7, formato exacto de `body`/`ownership` en la matriz y nombres de los hooks de horarios deben confirmarse en el primer paso de cada paquete.
