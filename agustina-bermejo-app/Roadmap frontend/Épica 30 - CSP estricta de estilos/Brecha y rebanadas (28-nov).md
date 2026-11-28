---
proyecto: agustina-bermejo-app
tipo: spec
epica: E30
fecha: 2026-11-28
estado: propuesta para aprobación de Gabriel (solo lectura sobre develop c4bf330eb)
relacionado: "[[Épica 30 - CSP estricta de estilos]], [[Épica 29 - Salida a producción y operación real]], E36 Re-styling de toda la app (Issue #1724)"
---

# E30 CSP estricta de estilos: brecha y rebanadas (28-nov)

## 1. Resumen

Avance real: **cerca del 10 %**, y todo es análisis. El Issue #919 («Endurecer la política de seguridad de estilos del front») ya generó el informe `docs/security/csp-estilos-inventario.md` (#1446, 24-nov); en el código no cambió nada: `frontend/Caddyfile` línea 17 sigue sirviendo `style-src 'self' 'unsafe-inline' https://accounts.google.com/gsi/style`, y `frontend/src/caddyHeaders.test.js` sigue fijando que `unsafe-inline` aparece solo en `style-src`.

Hallazgo nuevo que **cambia el riesgo principal** de la nota de la épica: el service worker sí precachea `index.html`. En `frontend/vite.config.js` el `globPatterns` incluye `html`, `frontend/pwa.precache.js` deja pasar todo lo que no esté bajo `assets/` (índice incluido) y `frontend/src/sw.js` registra `NavigationRoute(createHandlerBoundToURL('/index.html'))`. El «precache selectivo» de #883 no lo sacó. Qué implica exactamente para un nonce se explica en §4 y se resuelve con una prueba en la rebanada 30-A.

## 2. Medición hoy (28-nov, develop c4bf330eb)

Comandos desde `frontend/`:

```bash
grep -rnE 'style=\{' src --include='*.jsx' --include='*.js' | grep -v '\.test\.' | wc -l      # 26
grep -rlE 'style=\{' src --include='*.jsx' --include='*.js' | grep -v '\.test\.' | wc -l      # 18
grep -rnE 'style=\{\{' src --include='*.jsx' | grep -v '\.test\.' | wc -l                      # 21 (objeto literal)
grep -rnE 'style=\{' src --include='*.jsx' | grep -v '\.test\.' | grep -v 'style={{' | wc -l  # 5 (variable o ternario)
grep -rnE 'style=\{' src/components/ui | wc -l                                                # 3
grep -rnE '\.style\.' src | grep -v '\.test\.' | wc -l                                         # 2 (useCopyToClipboard)
grep -rnE 'style="|dangerouslySetInnerHTML|<style|insertRule|cssText|adoptedStyleSheets' src | grep -v '\.test\.' | wc -l   # 0
```

El inventario de #1446 contaba 28 usos en 20 archivos; hoy son **26 en 18** (el re-styling ya sacó algunos). Lo que importa para la CSP es la última línea: **cero estilos como texto**. Los 26 `style={}` de React se aplican por CSSOM y la CSP no los bloquea, así que no hay nada que reescribir para la política (confirma la sección 7 de la nota de la épica).

Lo único que sí exige `unsafe-inline` son dos librerías que crean `<style>` en runtime (todavía sin confirmar en navegador; `node_modules` no estaba instalado):

| Origen | Cantidad | Salida |
|---|---|---|
| `sonner` (`components/ui/sonner.jsx`, montado en `App.jsx`; versión `^2.0.8`) | 1 `<style>` por carga | nonce si la versión lo admite, si no toast propio |
| `react-style-singleton` vía `react-remove-scroll` (Dialog, Sheet, Dropdown, Select, AlertDialog de `radix-ui` 1.6.7) | 1 por modal abierto, contenido variable | solo nonce (no admite hash) |
| `motion`, `recharts`, `cmdk` | a verificar | se mide con Report-Only |

## 3. Cómo afecta al re-styling E36 y si conviene hacerlas juntas

E36 (#1724, hoy 10 %) tiene decididas: piso de 12 px, duraciones 120/200/300 ms, sin hover-scale ni rebote, radios por tokens y `GlassCard` → `Card`. Contra el código:

- **`GlassCard`**: 248 archivos (267 imports). Ninguno aporta `style=` propio, así que migrarlo no cambia la CSP. Pero es el mayor volumen de cambio visual del repo.
- **Duraciones y animaciones**: `Stagger.jsx` y `MobileMenu` usan `animation`/`animationDelay` inline; si E36 pasa las duraciones a variables CSS de tokens, esas dos líneas se vuelven clases y el inline desaparece. Es una ganancia gratis, no un requisito.
- **Primitivos `components/ui`** que E36 toca de todos modos: `sonner.jsx` (variables propias de tokens de sonner), `table.jsx` (`maskImage`), `toggle-group.jsx` (variable `--gap`). Si E36 reescribe `sonner.jsx`, ahí conviene resolver la decisión de nonce o toast propio **en el mismo PR**, para no tocar dos veces el mismo componente.
- **Pasada de pantallas por rol**: E30 la necesita para activar con seguridad (política estricta, consola abierta, cada pantalla por la matriz de roles) y E36 la necesita para validar lo visual. Hacerla **una sola vez** al final de E36 ahorra la parte más cara de E30.

**Recomendación: hacerlas en paralelo con una sola fusión, la pasada final.** Las rebanadas 30-A (medir), 30-B (nonce de Caddy y service worker) y 30-C (propagar el nonce) no cambian nada visual y pueden ir ya, sin esperar a E36. La activación (30-D) espera al cierre de E36 y se verifica con las capturas de esa épica. No mezclarlas en un mismo PR: E36 es cambio de aspecto sobre cientos de archivos y E30 es seguridad con reversa de una línea; un PR combinado haría imposible revertir una sin la otra.

## 4. Rebanadas propuestas

Tipo: A = sin pantalla (config, infra, tests), B = cambia una pantalla, C = pantalla nueva. Todas las de E30 son A.

### 30-A Medir con Report-Only y probar el service worker

- **Alcance:** servir `Content-Security-Policy-Report-Only` con `style-src 'self' https://accounts.google.com/gsi/style` **además** de la política vigente, en Caddy (y en la `<meta>` de desarrollo solo si se puede sin romper `vite dev`). Un spike con `npm ci` que busque `createElement('style')` en `node_modules/{sonner,react-style-singleton,motion,recharts,cmdk,radix-ui}`. Y un test del comportamiento real del SW: abrir con nonce, cerrar, reabrir offline y ver qué nonce lleva la respuesta servida desde el precache (hipótesis a confirmar: el precache guarda la respuesta con su cabecera, así que cabecera y `<meta>` coinciden y no se rompe nada, pero el nonce queda **congelado** y deja de ser un nonce por respuesta; si es así hay que decidir entre network-first para la navegación o aceptar el nonce estático solo para el modo offline).
- **Tipo / tamaño:** A / S. **Depende de:** nada. Cierra el último punto abierto de #919 etapa 0.
- **Aceptación:**
  - Given Caddy con la cabecera Report-Only, When se navega la matriz de roles con la consola abierta, Then el informe lista cada `securitypolicyviolation` con su origen (esperado: solo `sonner` y `react-style-singleton`).
  - Given un build con el service worker, When se abre la app, se cierra y se reabre sin conexión, Then el informe dice qué nonce y qué cabecera sirvió el SW, con el comando que lo demuestra.
  - Given `caddyHeaders.test.js`, When corre, Then sigue exigiendo la política vigente y además valida que la cabecera Report-Only no tiene `unsafe-inline`.
- **Seguridad: SÍ (revisión Opus):** cambia la política servida.

### 30-B Nonce por respuesta en Caddy y estrategia del service worker

- **Alcance:** `templates` de Caddy solo sobre `index.html` (`{{uuid}}`), nonce en la cabecera y en `<meta name="csp-nonce">`, `Cache-Control: no-cache` intacto, `index.html` servido network-first o excluido de la precarga según lo que muestre 30-A. Sin cambiar el front todavía.
- **Tipo / tamaño:** A / M. **Depende de:** 30-A.
- **Aceptación:**
  - Given dos requests seguidas a `/`, When se comparan, Then el nonce de la cabecera y del `<meta>` coinciden dentro de cada respuesta y difieren entre ellas.
  - Given una ruta de aplicación (`/director/alumnos`), When Caddy hace `try_files` a `index.html`, Then también se aplica el nonce.
  - Given el service worker activo, When el usuario navega, Then no recibe un nonce vencido ni un `index.html` sin nonce.
  - Given `/assets/*`, When se pide, Then sigue con `immutable` (el template no se aplica ahí).
- **Seguridad: SÍ (revisión Opus).**

### 30-C El front propaga el nonce (y se decide `sonner`)

- **Alcance:** al arrancar (`main.jsx`), leer el `<meta name="csp-nonce">` y llamar `setNonce` de `react-style-singleton`; para `sonner`, usar la opción de nonce si 2.0.8 la trae; si no, **toast propio** (recomendado sobre el hash, que se rompe en cada actualización). Coordinar con E36 si se toca `sonner.jsx` allí.
- **Tipo / tamaño:** A / M (S si `sonner` lo admite). **Depende de:** 30-B. Es la única que roza una pantalla (los toasts), por eso conviene que el diseño de E36 ya esté aprobado.
- **Aceptación:**
  - Given un modal de Radix abierto bajo la política estricta, When se bloquea el scroll, Then el `<style>` creado lleva el nonce y no hay violación.
  - Given un toast, When se dispara cualquier notificación, Then se ve con estilos y sin violación en consola.
  - Given el entorno de desarrollo sin `<meta name="csp-nonce">`, When arranca, Then la app funciona igual (el nonce es opcional en dev).
- **Seguridad: SÍ.**

### 30-D Activar y endurecer el test

- **Alcance:** pasar de Report-Only a la política estricta (`style-src 'self' 'nonce-<n>' https://accounts.google.com/gsi/style`), cambiar la guarda de `caddyHeaders.test.js` de «`unsafe-inline` solo en `style-src`» a «ninguno», agregar el test de que el nonce de la cabecera coincide con el del meta, actualizar `docs/security/plan-produccion.md` y cerrar #919. Verificación por rol con la política activa y las capturas de E36.
- **Tipo / tamaño:** A / S + la pasada manual. **Depende de:** 30-C, y del cierre de E36 para la pasada.
- **Aceptación:**
  - Given la política estricta activa, When un usuario de cada rol recorre sus pantallas, Then no hay violaciones de `securitypolicyviolation` ni pantallas sin estilo.
  - Given `caddyHeaders.test.js`, When se agrega `unsafe-inline` a cualquier directiva, Then el test falla.
  - Given el cierre del service worker, When se abre, cierra y reabre offline y online, Then la app se ve igual en los dos modos.
  - Given un problema post-despliegue, When se revierte la línea de Caddy, Then vuelve la política anterior sin tocar el front.
- **Seguridad: SÍ (revisión Opus).**

### 30-E (opcional, no recomendada ahora) Sacar los 26 `style={}` para poder usar `style-src-attr 'none'`

- Solo si más adelante se quiere endurecer también los atributos. **No hace falta para la meta de la épica.** Parte de lo que hay (animaciones, variables CSS, `maskImage`, anchos dinámicos de barras) se puede aprovechar si E36 ya está moviendo duraciones a tokens. Tipo A, tamaño M, riesgo bajo. Recomiendo anotarla como diferida.

## 5. Lo que requiere a Gabriel (fuera del código)

- Nada técnico bloquea el inicio. La **activación en producción** necesita que el sitio ya esté desplegado con Caddy real (A2 de E29: hosting y dominio), porque la prueba del nonce y del service worker solo es creíble contra el despliegue final con HTTPS.
- La pasada manual por la matriz de roles (30-A y 30-D) la puede hacer un agente con navegador sobre el entorno demo; lo que sí queda para Gabriel es mirar el resultado en un celular real (PWA instalada) una vez.

## 6. Qué puede hacer un agente

30-A, 30-B, 30-C y 30-D completas (la verificación por rol con Playwright sobre el seed demo). Tocan `frontend/Caddyfile`, `frontend/vite.config.js`, `frontend/src/sw.js`, `main.jsx` y los tests de cabeceras; ningún contrato ni migración.

## 7. Preguntas para Gabriel

1. **¿Hacemos E30 en paralelo con E36 y activamos al final?** Recomiendo que sí: 30-A, 30-B y 30-C van ya, y 30-D se activa con las capturas de E36, así la pasada por pantallas se hace una vez. No mezclarlas en el mismo PR.
2. **Si `sonner` 2.0.8 no admite nonce: ¿toast propio o hash?** Recomiendo toast propio: son pocas líneas sobre el contenedor que ya existe, y no se rompe en cada actualización de dependencia, como pasaría con el hash.
3. **¿Aceptás un nonce estático solo para el modo offline si la prueba del SW lo confirma?** Recomiendo que sí, siempre que el HTML online siga con nonce por respuesta: el uso offline de una PWA no es el vector de ataque que la CSP quiere cerrar, y evitamos romper la experiencia sin conexión.
4. **¿Dejamos 30-E (sacar los `style={}`) diferida?** Recomiendo que sí: la CSP no la necesita.
