---
proyecto: agustina-bermejo-app
tipo: épica (implementación)
estado: anotada el 14-nov-2026; sin lanzar (riesgo residual aceptado para el primer despliegue)
fecha: 2026-11-14
origen: diagnóstico de seguridad de producción del 14-nov (docs/security/plan-produccion.md, sección 2) + decisión de Gabriel de aceptar el riesgo por ahora y tratarlo como épica propia
relacionado: "[[Épica 29 - Salida a producción y operación real]], [[Épica 24 - Resiliencia, errores y seguridad]], [[Análisis - Seguridad de endpoints, roles y errores (8-nov)]], [[Análisis - PWA y proxy entre front y back (8-nov)]]"
---

# Épica 30: CSP estricta de estilos

## 1. Objetivo

Que la política de seguridad de contenido (CSP) del front no permita estilos en línea: sacar `'unsafe-inline'` de `style-src`, de modo que **ni scripts ni estilos** puedan inyectarse desde un atacante aunque encuentre un hueco de XSS.

Hoy los scripts ya son estrictos (`script-src 'self' https://accounts.google.com/gsi/client`). Lo único flojo de toda la política es `style-src 'self' 'unsafe-inline' https://accounts.google.com/gsi/style`.

## 2. Decisión del 14-nov

Gabriel aceptó el riesgo residual para el primer despliegue y pidió tratarlo como épica entera, no como un ítem suelto. Razón de la decisión: un estilo inyectado permite mucho menos que un script (no ejecuta código ni lee `localStorage`), y quitarlo exige probar todas las pantallas por roles, con riesgo de dejar pantallas sin estilos si algo falla.

**Cuándo se lanza:** después de salir a producción y de que la cookie HttpOnly esté en marcha (mismo bloque de seguridad). No bloquea el despliegue.

## 3. Estado real de hoy

- **Producción:** Caddy envía la CSP completa (`frontend/Caddyfile`, bloque `security_headers`). El build de Docker usa `VITE_CSP_IN_HEADER=true`, que quita la `<meta>` de `index.html` y saca el script del tema a `theme-init.js`.
- **Desarrollo y build sin Docker:** `<meta http-equiv="Content-Security-Policy">` en `frontend/index.html`, con el origen de la API como placeholder `__API_ORIGIN__`.
- **Guarda existente:** `frontend/src/caddyHeaders.test.js` obliga a que `unsafe-inline` aparezca solo en `style-src` y falla si se debilita HSTS, `nosniff`, Referrer-Policy, Permissions-Policy, `frame-ancestors` o si aparece `unsafe-eval`/`unsafe-inline` en `script-src`.

## 4. Qué rompería quitar `unsafe-inline` de estilos

Los 25 usos de `style={{...}}` en 16 archivos **no** son el problema: React los aplica con la API del DOM (`element.style.x = ...`), que la CSP no bloquea. Lo que sí rompe son los `<style>` creados como texto en runtime:

| Origen | Qué hace | Cómo se resuelve |
|---|---|---|
| `react-style-singleton` (lo usa `react-remove-scroll`, detrás de los Dialog, Sheet y Dropdown de Radix) | Crea un `<style>` para bloquear el scroll; su contenido cambia (compensación del ancho de la barra), no se puede fijar por hash | Solo admite `nonce`: `setNonce` al arrancar |
| `sonner` (toasts) | Inyecta su CSS con un `<style>` en runtime; contenido fijo por versión | Nonce si la versión lo admite; si no, hash (frágil al actualizar) o toast propio |
| `https://accounts.google.com/gsi/style` | Estilo del botón de Google | Ya listado por URL, sin cambios |
| `cmdk`, `motion`, `recharts` | En el análisis de `node_modules` no aparecieron `<style>` dinámicos | **A verificar** en pantallas reales: Recharts animado, gráficos del dashboard, selects, calendarios |

## 5. Plan

1. **Nonce por respuesta.** `style-src 'self' 'nonce-<n>' https://accounts.google.com/gsi/style`, con un nonce distinto en cada respuesta. Caddy lo genera con la directiva `templates` sobre `index.html` (`{{uuid}}`), escribe la cabecera y un `<meta name="csp-nonce" content="...">`. Hoy `index.html` se sirve con `try_files` y `file_server`; pasa a `templates` solo para esa ruta y mantiene `Cache-Control: no-cache`.
2. **El front lee el nonce.** Al arrancar, lee el meta y llama a `setNonce` de `react-style-singleton`, más la opción equivalente de `sonner` si existe; si no, se decide entre hash o toast propio.
3. **Report-Only primero.** `Content-Security-Policy-Report-Only` durante una pasada manual por todas las pantallas (matriz de roles), leyendo los eventos `securitypolicyviolation` en consola. Recién después se activa.
4. **Service worker.** Si el SW sirve `index.html` desde la precarga, el nonce quedaría congelado y todo fallaría después del primer uso. Hay que excluir `index.html` de la precarga o servirlo network-first con nonce. **Este es el riesgo principal para la PWA:** verificar `injectManifest` en `vite.config.js`. Ojo: en #883 se hizo el precache selectivo; revisar que `index.html` no quedó dentro.
5. **Test.** La guarda de `caddyHeaders.test.js` pasa de «`unsafe-inline` solo en `style-src`» a «ninguno», y se agrega un test de que el nonce de la cabecera coincide con el del meta.
6. **Desarrollo local.** La `<meta>` de CSP en `index.html` también necesita el nonce (o queda en Report-Only en dev). Decidir al implementar.

## 6. Riesgos

| Riesgo | Mitigación |
|---|---|
| Pantallas sin estilos si falla un nonce | Report-Only primero; reversa en una línea de Caddy |
| Service worker congela el nonce | Excluir `index.html` de la precarga o network-first; test del SW |
| Librería nueva que inyecte `<style>` | La guarda de CI no lo detecta; pasada de pantallas en cada actualización grande de dependencias y Report-Only permanente en un entorno de prueba |
| Actualización de `sonner` cambia su CSS (si se usa hash) | Preferir nonce o toast propio |

Riesgo total: **medio**. Tamaño estimado: 1 paquete de front + Caddy, más una pasada manual por roles.

## 7. Qué NO entra

- Cookie HttpOnly, auditoría general y cabeceras: son del bloque G de la [[Épica 29 - Salida a producción y operación real]].
- Reescribir los 25 `style={{}}` de React: no hace falta, la CSP no los bloquea.
- HSTS con `includeSubDomains` y `preload`: depende del dominio definitivo (pendiente de Gabriel).

## 8. Definición de cumplida

1. La CSP de producción no contiene `'unsafe-inline'` en ninguna directiva.
2. Todas las pantallas de todos los roles se ven igual que antes, verificado con la política activa y sin violaciones en consola.
3. El service worker no congela el nonce (probado: abrir, cerrar, reabrir offline y online).
4. El test de cabeceras exige la política estricta.
