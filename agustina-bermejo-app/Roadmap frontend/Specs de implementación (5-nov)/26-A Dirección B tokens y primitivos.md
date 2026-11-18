# 26-A Dirección B: tokens y primitivos

**Estado: spec de implementación (5-nov-2026), lista para ejecutar tras la compuerta G0.** Parte de [[Épica 26 - Revisión visual y sistema de diseño]]. Cubre fase 26.A completa y el núcleo de 26.B (primitivos + catálogo). Pantallas piloto (26.C) y migración por feature (26.D) quedan fuera.
Rutas relativas a `frontend/` salvo que diga otra cosa. Todos los identificadores en inglés, cero comentarios, todo texto visible en castellano.

## 0. Decisiones respetadas (no reabrir)
Dirección B (gris neutro, acento cian, fondo plano, radios 8/12/16) con: tabs segmentado deslizante, carga shimmer, botón sólido con borde, cards planas con borde, header barra plana full-width, movimiento actual (transiciones actuales). Se elimina vidrio translúcido y degradé de fondo. Manrope se conserva. Mockups aprobados no se rehacen salvo pantallas piloto. Fuente: Épica 26, secciones "Decisión" y "Decisión de patrones".

## 1. Estrategia (migración por capas con flag)
Tres capas, de abajo hacia arriba. Cada paquete deja el repo verde y con **cero cambio visual con el flag apagado**.

| Capa | Qué | Paquete |
|---|---|---|
| 1. Variables | `tokens.css` suma variables nuevas con valor Vidrio Líquido (VL) y `tokens-b.css` las redefine para B bajo `:root[data-design='b']` | P1 |
| 2. Primitivos | Los primitivos pasan de clases literales (`backdrop-blur-[28px]`, `from-brand to-accent-2`) a clases que leen variables. Con flag `vl` el render es idéntico; con `b` cambia | P3, P4, P5 |
| 3. Default | Se cambia el valor por defecto del flag a `b`; VL queda como respaldo hasta 26.D | P6 |

**Flag:** atributo `data-design` en `<html>` (`vl` o `b`), hermano de `data-theme`. Resolución: query `?design=` (se persiste en `localStorage['design']`) > `localStorage` > `%VITE_DEFAULT_DESIGN%` (se inyecta en `index.html`; Vite reemplaza `%VAR%` en HTML) > `vl`. Se prende en dev y para revisión sin deployar nada distinto. El flag es **global, no por pantalla**: la capa 1-2 reestiliza todo a la vez. Las pantallas se pulen luego en 26.C/26.D.

**Por qué un solo juego de clases y no `design-b:` en cada primitivo:** duplicar clases VL/B en cada archivo dobla el mantenimiento y dificulta borrar VL. Con variables, quitar VL = borrar el bloque VL de `tokens.css` y poner los valores B en `:root`. La variante Tailwind `design-b:` se reserva para lo **estructural** (layout del shell, P5), donde no alcanza con una variable.

**Truco clave:** en B, `--accent-2` = `--accent`. Los 32 archivos con `bg-gradient-to-br from-brand to-accent-2` y los 108 `variant="gradient"` quedan planos sin tocarse; los residuos (sombras con glow, `text-white`) se barren en P6.

**Prueba de regresión visual (la que garantiza "cero cambio con flag apagado"):** catálogo `/dev/catalog` + Playwright con `toHaveScreenshot`, matriz diseño (`vl`,`b`) x tema (`light`,`dark`) x ancho (1280, 390). Se capturan baselines VL **antes** de tocar primitivos (fin de P2) y deben seguir idénticas hasta P5. Los baselines B los aprueba Gabriel.

## 2. Compuertas de diseño (nada se codifica sin esto)
| ID | Qué | Quién | Bloquea |
|---|---|---|---|
| G0 | `ux-advisor` revisa la combinación elegida (pendiente desde 4-nov) **y la tabla de tokens B de la sección 4** (valores oscuros, `ink-soft`/`ink-faint` y semánticos son propuestos por esta spec, no por el doc de direcciones) | agente `ux-advisor` + Gabriel | P1 |
| G1 | Mockup Artifact del **shell B** (sidebar plano con borde, header barra full-width, drawer mobile, estado activo del menú) en claro/oscuro/390px, revisado por `ux-advisor`. El Artifact de las 5 pantallas ya aprobado no se verificó que muestre el shell completo | `ux-advisor` + Gabriel | P5 |
| G2 | Gabriel aprueba capturas B del catálogo (claro y oscuro) | Gabriel | P6 |

P1 a P4 **no necesitan mockup nuevo**: reestilizan primitivos con los patrones ya decididos y se validan contra el catálogo.

## 3. Mapa de paquetes
| Paquete | Contenido | Tokens est. | Depende de | Archivos principales |
|---|---|---|---|---|
| P1 | Flag + tokens B + variables nuevas + test de contraste/paridad | ~45k | G0 | `theme/tokens.css`, `theme/tokens-b.css`, `theme/design.js`, `index.css`, `index.html`, `main.jsx` |
| P2 | Catálogo `/dev/catalog` + harness visual + baselines VL | ~55k | P1 | `pages/DesignCatalog.jsx`, `routes/AppRouter.jsx`, `e2e/playwright.visual.config.js`, `e2e/specs/visual/*` |
| P3 | Primitivos de superficie: Button, GlassCard, Card, StatusPill, Badge, Skeleton, MeshBackground, StatCard, ThemeToggle | ~50k | P1, P2 | `components/ui/button.jsx` y otros |
| P4 | Primitivos de entrada y overlays: Input, Select, Textarea, Dialog, Popover/Dropdown/Sheet, Sonner, Table, Tabs | ~60k | P3 | `components/ui/*` |
| P5 | Shell: RoleShell, Sidebar, TopHeader, MobileMenu, scroll | ~55k | P3, P4, G1 | `layouts/RoleShell.jsx`, `components/Sidebar.jsx` y otros |
| P6 | Barrido de residuos + flip del default a `b` + docs | ~50k | P3-P5, G2 | `index.html` (env), `docs/context/*`, residuos |

Orden estricto: P1 -> P2 -> P3 -> P4 -> P5 -> P6. P3 y P4 no se paralelizan (ambos tocan `index.css` por si hace falta una variable más). Modelo sugerido: P1, P2, P5 con Sonnet; P6 barrido mecánico con Haiku.

## 4. Tokens B (propuesta a validar en G0)
Fuente: tabla de [[Direcciones visuales propuestas]] (fondo #F5F6F8, borde #E2E5EB, texto #1A1D29, acento #0F6E8C, th #F0F2F5, oscuro fondo #12141B acento #5CC4E0). Lo que el doc no definía lo propongo yo y lo midió script de contraste WCAG (calculado con script, no con herramienta externa; el test de P1 lo vuelve a verificar).

| Token | Claro | Oscuro | Nota |
|---|---|---|---|
| `--bg1` (= `--bg2` = `--bg3`) | `oklch(97.3% 0.003 265)` | `oklch(19.2% 0.015 272)` | fondo plano |
| `--surface` | `oklch(100% 0 0)` | `oklch(23.2% 0.020 272)` | opaco, sin alpha |
| `--table-head` | `oklch(96.0% 0.005 258)` | `oklch(27.0% 0.023 270)` | nuevo |
| `--border` | `oklch(92.1% 0.009 265)` | `oklch(32.6% 0.026 270)` | opaco |
| `--ink` | `oklch(23.3% 0.024 274)` | `oklch(94.9% 0.008 271)` | 15.5:1 sobre fondo |
| `--ink-soft` | `oklch(44.8% 0.034 270)` | `oklch(78.7% 0.023 272)` | 7.5:1 (el #60667A del doc daba 5.7; se oscurece para separarlo de faint) |
| `--ink-faint` | `oklch(51.5% 0.033 270)` | `oklch(67.1% 0.029 272)` | #6B7186 del doc daba 4.48 sobre fondo (falla AA); #636A7E da 4.99 sobre fondo y 4.55 sobre neutral Decidido (5-nov): revisión G0 de ux-advisor, el claro baja a `oklch(51.5% 0.033 270)`; las razones de contraste de esta nota deben recalcularse con el test de P1. |
| `--accent` | `oklch(50.2% 0.092 226)` | `oklch(76.9% 0.104 218)` | blanco sobre acento 5.79:1 en claro |
| `--accent-2` | `var(--accent)` | `var(--accent)` | aplana los degradés |
| `--accent-soft` | `oklch(94.8% 0.018 218)` | `oklch(30.0% 0.037 222)` | |
| `--on-accent` | `oklch(100% 0 0)` | `oklch(19.2% 0.015 272)` | **blanco sobre el acento oscuro da ~1.9:1**; en oscuro el texto sobre acento es casi negro (9.1:1) |
| `--success` / `-bg` / `-ink` | `oklch(51.8% 0.110 158)` / `oklch(95.2% 0.022 160)` / `oklch(40.8% 0.082 160)` | `oklch(76.1% 0.135 157)` / `oklch(28.3% 0.045 154)` / `var(--success)` | |
| `--warning` / `-bg` / `-ink` | `oklch(56.5% 0.128 65)` / `oklch(95.8% 0.038 85)` / `oklch(45.4% 0.100 68)` | `oklch(79.4% 0.134 81)` / `oklch(29.1% 0.041 85)` / `var(--warning)` | `warning` sobre `warning-bg` = 3.75:1 (falla texto): el texto de pill usa `-ink` (6.63:1) Decidido (5-nov): revisión G0, `--warning` claro pasa a `oklch(56.5% 0.128 65)`. |
| `--danger` / `-bg` / `-ink` (nuevo) | `oklch(54.3% 0.174 30)` / `oklch(93.9% 0.025 27)` / `oklch(49.0% 0.160 30)` | `oklch(74.0% 0.126 28)` / `oklch(27.0% 0.046 27)` / `var(--danger)` | `danger` sobre `danger-bg` = 4.51 en el límite; pill usa `-ink` (5.63) |
| `--neutral-bg` / `-ink` | `oklch(94.2% 0.007 261)` / `oklch(43.3% 0.032 271)` | `oklch(28.6% 0.023 271)` / `oklch(78.7% 0.023 272)` | |
| `--dialog-bg` | `var(--surface)` | `oklch(26.0% 0.021 272)` | un escalón sobre surface para separar el diálogo (valor a medir en el test) |
| `--shimmer-hi` | `oklch(100% 0 0 / 0.7)` | `oklch(50% 0.02 260 / 0.9)` | |

Variables nuevas **con valor VL en `:root` y valor B en `tokens-b.css`** (los primitivos solo leen estas):

| Variable | VL (replica el render actual) | B |
|---|---|---|
| `--r-sm`, `--r-md`, `--r-lg`, `--r-xl`, `--r-2xl` | `0.75rem`, `1rem`, `1.375rem`, `1.75rem`, `1rem` | `0.375rem`, `0.5rem`, `0.5rem`, `0.75rem`, `0.5rem` (mapeo **transitorio**; ver riesgo R3) |
| `--r-control` (input, select, botón común) | `1.375rem` | `0.5rem` |
| `--r-card` (GlassCard, Card) | `1.75rem` | `0.75rem` |
| `--r-dialog` | `1.75rem` | `1rem` |
| `--r-btn-primary` | `1.75rem` | `0.5rem` |
| `--r-seg` / `--r-seg-indicator` (tabs) | `1.375rem` / `1rem` | `0.5rem` / `0.375rem` |
| `--surface-blur` / `--surface-saturate` | `28px` / `1.6` | `0px` / `1` |
| `--overlay-blur` | `4px` | `0px` |
| `--sh-card` | `0 1px 2px oklch(30% 0.03 260 / 0.04), 0 24px 60px -20px oklch(30% 0.08 260 / 0.28)` | `none` |
| `--sh-overlay` | `0 25px 50px -12px rgb(0 0 0 / 0.25)` (equiv. `shadow-2xl`) | claro `0 8px 24px -8px oklch(23% 0.024 274 / 0.18)`; oscuro `0 8px 24px -8px rgb(0 0 0 / 0.5)` |
| `--ring-surface` | `color-mix(in oklab, var(--ink) 10%, transparent)` | `var(--border)` |
| `--page-bg` | `linear-gradient(160deg, var(--bg1), var(--bg2) 55%, var(--bg3))` | `var(--bg1)` |
| `--btn-primary-bg` / `--btn-primary-bg-hover` | `linear-gradient(to bottom right in oklab, var(--accent), var(--accent-2))` / igual | `linear-gradient(var(--accent), var(--accent))` / `linear-gradient(color-mix(in oklch, var(--accent) 88%, black), color-mix(in oklch, var(--accent) 88%, black))` en claro; en oscuro mezcla con blanco 90% |
| `--btn-primary-border` | `transparent` | `color-mix(in oklch, var(--accent) 78%, black)` claro; `color-mix(in oklch, var(--accent) 78%, white)` oscuro |
| `--btn-primary-shadow` / `--btn-primary-shadow-hover` | `0 10px 24px -8px color-mix(in oklch, var(--accent) 60%, transparent)` / `0 16px 34px -8px color-mix(in oklch, var(--accent) 65%, transparent)` | `none` / `none` |
| `--btn-lift-y` | `-0.125rem` | `0px` |
| `--card-lift-y` | `-0.25rem` | `0px` |
| `--seg-indicator-bg` | igual a `--btn-primary-bg` | `var(--accent)` |
| `--seg-indicator-shadow` | `0 4px 16px -4px color-mix(in oklch, var(--accent) 65%, transparent)` | `none` |
| `--nav-indicator-bg` | igual a `--btn-primary-bg` | `var(--accent-soft)` (recomendado; ver pregunta Q2) |
| `--nav-active-fg` | `var(--on-accent)` | `var(--accent)` |
| `--seg-active-fg` | `var(--on-accent)` | `var(--on-accent)` |
| `--control-bg` | `transparent` | `var(--surface)` |
| `--table-head-bg` | `var(--neutral-bg)` | `var(--table-head)` |
| `--table-head-size` | `11px` | `12px` |
| `--pill-success-fg` / `-warning-` / `-danger-` / `-neutral-` | `var(--success)` / `var(--warning)` / `var(--danger)` / `var(--ink-faint)` (igual que hoy) | `var(--success-ink)` / `var(--warning-ink)` / `var(--danger-ink)` / `var(--neutral-ink)` |
| `--shell-pad` / `--shell-gap` | `1.25rem` / `1.25rem` | `0px` / `0px` (P5) |
| `--on-accent` | `oklch(99% 0 0)` | ver tabla de arriba |
| `--danger-ink` | `var(--danger)` | ver tabla de arriba |
| `--table-head` | `var(--neutral-bg)` | ver tabla de arriba |
| `--row-hover` | Decidido (5-nov): token nuevo (revisión G0); valor VL a fijar en P1 | valor B a fijar en P1 con el test de contraste |
| `--row-selected` | Decidido (5-nov): token nuevo (revisión G0); valor VL a fijar en P1 | valor B a fijar en P1 |
| `--overlay-bg` | Decidido (5-nov): token nuevo (revisión G0); valor VL = el fondo de overlay actual | valor B a fijar en P1 |
| `--table-head-border` | Decidido (5-nov): token nuevo (revisión G0); valor VL a fijar en P1 | valor B a fijar en P1 |
| `--focus-ring` | Decidido (5-nov): explícito, opacidad plena, 2 px, con offset de color `--surface`; se deja de usar `outline-ring/50` | igual |
| `--row-h` | `46px` (Decidido (5-nov): D3, VL conserva 46) | `48px` (Decidido (5-nov): D3, B usa 48) |

---

## P1. Flag, tokens B y variables

### 1. Objetivo y "terminado"
Existe `data-design` en `<html>`, `tokens.css` declara todas las variables nuevas con valor VL y `tokens-b.css` las redefine para B (claro y oscuro). Ningún componente cambia.
Terminado: `npm run build` y `npm run test` verdes; con `?design=b` el fondo de la app sigue siendo VL (los primitivos aún no leen las variables) salvo el color base; test de paridad de variables y de contraste en verde.
El diff visual con flag apagado debe ser nulo (no se tocó ningún componente).

### 2. Prerrequisitos
G0 aprobada. Sin dependencias de otros paquetes. Sin migraciones (solo frontend).

### 3. Checklist
1. **Crear `src/theme/design.js`**
```js
export const DESIGNS = ['vl', 'b'];
export const DESIGN_STORAGE_KEY = 'design';
export const DEFAULT_DESIGN = 'vl';

export function resolveDesign({ search = '', stored = null, fallback = DEFAULT_DESIGN } = {}) {
  const fromQuery = new URLSearchParams(search).get('design');
  if (DESIGNS.includes(fromQuery)) return fromQuery;
  if (DESIGNS.includes(stored)) return stored;
  return DESIGNS.includes(fallback) ? fallback : DEFAULT_DESIGN;
}

export function applyDesign(design, root = document.documentElement) {
  root.dataset.design = design;
}
```
2. **Modificar `index.html`**: dentro del `<script>` inline existente, antes de `document.documentElement.dataset.theme = tema;` agregar la resolución del diseño (duplica la lógica de `design.js` a propósito, igual que ya hace con `tema`):
```js
var consulta = new URLSearchParams(window.location.search).get('design');
var guardadoDiseno = localStorage.getItem('design');
var porDefecto = '%VITE_DEFAULT_DESIGN%';
var validos = ['vl', 'b'];
var diseno = validos.indexOf(consulta) >= 0 ? consulta
  : validos.indexOf(guardadoDiseno) >= 0 ? guardadoDiseno
  : validos.indexOf(porDefecto) >= 0 ? porDefecto : 'vl';
if (validos.indexOf(consulta) >= 0) localStorage.setItem('design', consulta);
document.documentElement.dataset.design = diseno;
```
Si `VITE_DEFAULT_DESIGN` no está definida, Vite deja el literal `%VITE_DEFAULT_DESIGN%` y el `indexOf` cae a `'vl'`. Verificarlo.
3. **Crear `.env`** no: no versionar. Documentar en P6 `VITE_DEFAULT_DESIGN=b`. Nada que hacer ahora.
4. **Modificar `src/theme/tokens.css`**:
   a. No tocar los comentarios existentes y no agregar comentarios nuevos.
   b. En `:root` (después de `--shimmer-hi`, línea 53) agregar **todas** las variables VL de la tabla "Variables nuevas" (columna VL). Ejemplo parcial, el resto igual con la tabla:
```css
  --r-sm: 0.75rem;
  --r-md: 1rem;
  --r-lg: 1.375rem;
  --r-xl: 1.75rem;
  --r-2xl: 1rem;
  --r-control: 1.375rem;
  --r-card: 1.75rem;
  --r-dialog: 1.75rem;
  --r-btn-primary: 1.75rem;
  --r-seg: 1.375rem;
  --r-seg-indicator: 1rem;
  --surface-blur: 28px;
  --surface-saturate: 1.6;
  --overlay-blur: 4px;
  --sh-card: 0 1px 2px oklch(30% 0.03 260 / 0.04), 0 24px 60px -20px oklch(30% 0.08 260 / 0.28);
  --sh-overlay: 0 25px 50px -12px rgb(0 0 0 / 0.25);
  --ring-surface: color-mix(in oklab, var(--ink) 10%, transparent);
  --page-bg: linear-gradient(160deg, var(--bg1), var(--bg2) 55%, var(--bg3));
  --btn-primary-bg: linear-gradient(to bottom right in oklab, var(--accent), var(--accent-2));
  --btn-primary-bg-hover: var(--btn-primary-bg);
  --btn-primary-border: transparent;
  --btn-primary-shadow: 0 10px 24px -8px color-mix(in oklch, var(--accent) 60%, transparent);
  --btn-primary-shadow-hover: 0 16px 34px -8px color-mix(in oklch, var(--accent) 65%, transparent);
  --btn-lift-y: -0.125rem;
  --card-lift-y: -0.25rem;
  --seg-indicator-bg: var(--btn-primary-bg);
  --seg-indicator-shadow: 0 4px 16px -4px color-mix(in oklch, var(--accent) 65%, transparent);
  --nav-indicator-bg: var(--btn-primary-bg);
  --nav-active-fg: var(--on-accent);
  --seg-active-fg: var(--on-accent);
  --on-accent: oklch(99% 0 0);
  --danger-ink: var(--danger);
  --table-head: var(--neutral-bg);
  --table-head-bg: var(--neutral-bg);
  --table-head-size: 11px;
  --control-bg: transparent;
  --pill-success-fg: var(--success);
  --pill-warning-fg: var(--warning);
  --pill-danger-fg: var(--danger);
  --pill-neutral-fg: var(--ink-faint);
  --shell-pad: 1.25rem;
  --shell-gap: 1.25rem;
```
   c. **Eliminar el bloque `@media (prefers-color-scheme: dark)`** (líneas 56-86). Justificación: `index.html` y `ThemeProvider` siempre fijan `data-theme`, el bloque es código muerto salvo con JS caído (queda tema claro). Dejar solo `:root[data-theme='dark']` (líneas 87-111) y agregarle al final `--danger-ink: var(--danger);`, `--on-accent: oklch(99% 0 0);` (mismo valor VL) para mantener paridad. Actualizar la nota de `frontend.md` sobre "se definen dos veces a propósito" en P6.
   d. Cierre: `@import './tokens-b.css';` **no** va en `tokens.css`; va en `index.css` (paso 6) para controlar el orden.
5. **Crear `src/theme/tokens-b.css`** con dos bloques de igual especificidad (0,3,0), así no dependen del orden con los bloques VL:
```css
:root[data-design='b'][data-theme='light'] {
  --bg1: oklch(97.3% 0.003 265);
  --bg2: oklch(97.3% 0.003 265);
  --bg3: oklch(97.3% 0.003 265);
  --surface: oklch(100% 0 0);
  --table-head: oklch(96.0% 0.005 258);
  --border: oklch(92.1% 0.009 265);
  --ink: oklch(23.3% 0.024 274);
  --ink-soft: oklch(44.8% 0.034 270);
  --ink-faint: oklch(51.5% 0.033 270);
  --accent: oklch(50.2% 0.092 226);
  --accent-2: var(--accent);
  --accent-soft: oklch(94.8% 0.018 218);
  --on-accent: oklch(100% 0 0);
  --success: oklch(51.8% 0.110 158);
  --success-bg: oklch(95.2% 0.022 160);
  --success-ink: oklch(40.8% 0.082 160);
  --warning: oklch(56.5% 0.128 65);
  --warning-bg: oklch(95.8% 0.038 85);
  --warning-ink: oklch(45.4% 0.100 68);
  --danger: oklch(54.3% 0.174 30);
  --danger-bg: oklch(93.9% 0.025 27);
  --danger-ink: oklch(49.0% 0.160 30);
  --neutral-bg: oklch(94.2% 0.007 261);
  --neutral-ink: oklch(43.3% 0.032 271);
  --dialog-bg: var(--surface);
  --shimmer-hi: oklch(100% 0 0 / 0.7);
  --sh-overlay: 0 8px 24px -8px oklch(23% 0.024 274 / 0.18);
  --btn-primary-bg-hover: linear-gradient(color-mix(in oklch, var(--accent) 88%, black), color-mix(in oklch, var(--accent) 88%, black));
  --btn-primary-border: color-mix(in oklch, var(--accent) 78%, black);
}
:root[data-design='b'][data-theme='dark'] {
  --bg1: oklch(19.2% 0.015 272);
  --bg2: oklch(19.2% 0.015 272);
  --bg3: oklch(19.2% 0.015 272);
  --surface: oklch(23.2% 0.020 272);
  --table-head: oklch(27.0% 0.023 270);
  --border: oklch(32.6% 0.026 270);
  --ink: oklch(94.9% 0.008 271);
  --ink-soft: oklch(78.7% 0.023 272);
  --ink-faint: oklch(67.1% 0.029 272);
  --accent: oklch(76.9% 0.104 218);
  --accent-2: var(--accent);
  --accent-soft: oklch(30.0% 0.037 222);
  --on-accent: oklch(19.2% 0.015 272);
  --success: oklch(76.1% 0.135 157);
  --success-bg: oklch(28.3% 0.045 154);
  --success-ink: var(--success);
  --warning: oklch(79.4% 0.134 81);
  --warning-bg: oklch(29.1% 0.041 85);
  --warning-ink: var(--warning);
  --danger: oklch(74.0% 0.126 28);
  --danger-bg: oklch(27.0% 0.046 27);
  --danger-ink: var(--danger);
  --neutral-bg: oklch(28.6% 0.023 271);
  --neutral-ink: oklch(78.7% 0.023 272);
  --dialog-bg: oklch(26.0% 0.021 272);
  --shimmer-hi: oklch(50% 0.02 260 / 0.9);
  --sh-overlay: 0 8px 24px -8px rgb(0 0 0 / 0.5);
  --btn-primary-bg-hover: linear-gradient(color-mix(in oklch, var(--accent) 90%, white), color-mix(in oklch, var(--accent) 90%, white));
  --btn-primary-border: color-mix(in oklch, var(--accent) 78%, white);
}
:root[data-design='b'] {
  --r-sm: 0.375rem;
  --r-md: 0.5rem;
  --r-lg: 0.5rem;
  --r-xl: 0.75rem;
  --r-2xl: 0.5rem;
  --r-control: 0.5rem;
  --r-card: 0.75rem;
  --r-dialog: 1rem;
  --r-btn-primary: 0.5rem;
  --r-seg: 0.5rem;
  --r-seg-indicator: 0.375rem;
  --surface-blur: 0px;
  --surface-saturate: 1;
  --overlay-blur: 0px;
  --sh-card: none;
  --ring-surface: var(--border);
  --page-bg: var(--bg1);
  --btn-primary-bg: linear-gradient(var(--accent), var(--accent));
  --btn-primary-shadow: none;
  --btn-primary-shadow-hover: none;
  --btn-lift-y: 0px;
  --card-lift-y: 0px;
  --seg-indicator-bg: var(--accent);
  --seg-indicator-shadow: none;
  --nav-indicator-bg: var(--accent-soft);
  --nav-active-fg: var(--accent);
  --seg-active-fg: var(--on-accent);
  --control-bg: var(--surface);
  --table-head-bg: var(--table-head);
  --table-head-size: 12px;
  --pill-success-fg: var(--success-ink);
  --pill-warning-fg: var(--warning-ink);
  --pill-danger-fg: var(--danger-ink);
  --pill-neutral-fg: var(--neutral-ink);
  --shell-pad: 0px;
  --shell-gap: 0px;
}
```
   Los dos primeros bloques (0,3,0) pisan a `:root[data-theme='dark']` (0,2,0) del VL; el tercero (0,2,0) pisa a `:root` (0,1,0). Colisión: el tercero **no** debe redefinir variables que dependen del tema (`--btn-primary-bg-hover`, `--btn-primary-border`, `--sh-overlay` van solo en los dos primeros, ya está así).
6. **Modificar `src/index.css`**:
   a. Línea 4: debajo de `@import "./theme/tokens.css";` agregar `@import "./theme/tokens-b.css";`.
   b. Agregar variante y utilidades en el bloque `@theme inline` (líneas 15-70):
```css
  --color-on-accent: var(--on-accent);
  --color-danger-ink: var(--danger-ink);
  --color-table-head: var(--table-head);
  --color-pill-success: var(--pill-success-fg);
  --color-pill-warning: var(--pill-warning-fg);
  --color-pill-danger: var(--pill-danger-fg);
  --color-pill-neutral: var(--pill-neutral-fg);
  --color-control: var(--control-bg);
  --color-primary-foreground: var(--on-accent);
  --color-destructive-foreground: var(--on-accent);
  --radius-sm: var(--r-sm);
  --radius-md: var(--r-md);
  --radius-lg: var(--r-lg);
  --radius-xl: var(--r-xl);
  --radius-2xl: var(--r-2xl);
  --radius-control: var(--r-control);
  --radius-card: var(--r-card);
  --radius-dialog: var(--r-dialog);
  --shadow-card: var(--sh-card);
  --shadow-overlay: var(--sh-overlay);
```
   y **borrar** las líneas existentes `--color-primary-foreground: oklch(99% 0 0);` (34 del archivo, línea 26), `--color-destructive-foreground: oklch(99% 0 0);` y `--radius-sm/md/lg/xl` (líneas 66-69) para no duplicar definiciones. Con `@theme inline` las utilidades resuelven la variable en uso, así que el flag funciona en runtime.
   c. Después del bloque `@theme inline` agregar `@custom-variant design-b (:root[data-design='b'] &);`
7. **Modificar `src/main.jsx`**: no hace falta (el script inline ya fija el atributo). Verificar que ningún test depende del orden. Si se quiere test de `applyDesign`, no tocar `main.jsx`.

### 4. Tests
| Archivo | Test | Arrange / Act / Assert |
|---|---|---|
| `src/theme/design.test.js` | `query parameter wins over stored design` | `resolveDesign({search:'?design=b', stored:'vl'})` -> `'b'` |
| idem | `stored design is used when query is absent` | `resolveDesign({stored:'b'})` -> `'b'` |
| idem | `invalid values fall back to the default` | `resolveDesign({search:'?design=x', stored:'y', fallback:'z'})` -> `'vl'` |
| idem | `applyDesign sets data-design on the root element` | `applyDesign('b', el)`; `el.dataset.design === 'b'` |
| `src/theme/tokens.test.js` | `design B light and dark define every variable declared in the base root` | `import baseCss from './tokens.css?raw'` y `bCss from './tokens-b.css?raw'`; extraer nombres `--x:` de `:root {` y comprobar que cada nombre aparece en `bCss` **o** está en una lista `SHARED_WITH_BASE` (las variables que B no redefine, p. ej. `--r-*` solo definidas en el tercer bloque) -> sin faltantes |
| idem | `design B text pairs meet WCAG AA in light and dark` | Parsear `oklch(L% C H)` de cada bloque de `tokens-b.css`, convertir a sRGB lineal, ratio. Pares texto (min 4.5): `ink/bg1`, `ink/surface`, `ink-soft/surface`, `ink-soft/bg1`, `ink-faint/surface`, `ink-faint/bg1`, `ink-faint/neutral-bg`, `ink-faint/table-head`, `accent/surface`, `on-accent/accent`, `accent/accent-soft`, `success-ink/success-bg`, `warning-ink/warning-bg`, `danger-ink/danger-bg`, `neutral-ink/neutral-bg`, `ink/dialog-bg`. Pares no-texto (min 3): `border/surface` NO (decorativo); `warning/surface`, `danger/surface`, `success/surface` Decidido (5-nov): agregar al test los pares nuevos (`ink/row-hover`, `ink/row-selected`, `ink/overlay-bg` según corresponda, `ink-faint/table-head` con el borde nuevo, `focus-ring/surface` como no-texto de 3:1) y un chequeo de gamut: cada `oklch()` de `tokens-b.css` debe caer dentro de sRGB sin recorte. |

Esqueleto de la conversión oklch -> sRGB (pegar en `src/theme/contrast.js`, usado solo por el test):
```js
export function oklchToLinearRgb(l, c, hDeg) {
  const h = (hDeg * Math.PI) / 180;
  const a = c * Math.cos(h);
  const b = c * Math.sin(h);
  const l_ = (l + 0.3963377774 * a + 0.2158037573 * b) ** 3;
  const m_ = (l - 0.1055613458 * a - 0.0638541728 * b) ** 3;
  const s_ = (l - 0.0894841775 * a - 1.291485548 * b) ** 3;
  return [
    4.0767416621 * l_ - 3.3077115913 * m_ + 0.2309699292 * s_,
    -1.2684380046 * l_ + 2.6097574011 * m_ - 0.3413193965 * s_,
    -0.0041960863 * l_ - 0.7034186147 * m_ + 1.707614701 * s_,
  ].map((v) => Math.min(1, Math.max(0, v)));
}

export function contrastRatio(foreground, background) {
  const lum = ([r, g, b]) => 0.2126 * r + 0.7152 * g + 0.0722 * b;
  const [hi, lo] = [lum(foreground), lum(background)].sort((x, y) => y - x);
  return (hi + 0.05) / (lo + 0.05);
}
```
Con `l` en 0-1 (dividir el % por 100). Los valores que referencian `var(...)` se resuelven dentro del test con un mapa por bloque.

### 5. Comandos
```
cd frontend && npm run lint && npm run build && npm run test
npm run dev   # abrir http://localhost:5173/login?design=b  y  ?design=vl
```
Verificar a mano: con `?design=b` DevTools muestra `<html data-design="b">`; `getComputedStyle(document.documentElement).getPropertyValue('--surface')` cambia a opaco; la pantalla aún no cambia de forma (los primitivos todavía leen valores viejos), solo cambian colores/fondo base; con `?design=vl` queda igual que `develop`.

### 6. Archivos que toca
Crea: `src/theme/design.js`, `src/theme/design.test.js`, `src/theme/tokens-b.css`, `src/theme/tokens.test.js`, `src/theme/contrast.js`. Modifica: `index.html`, `src/theme/tokens.css`, `src/index.css`.

### 7. Trampas
- Un `@theme inline` con `var()` es lo que permite flag en runtime; sin `inline` Tailwind congela el valor. No quitar `inline`.
- Los tests de Vitest usan `css: true` pero el árbol de Tailwind no se evalúa en jsdom: los tests de color son solo sobre texto de CSS (`?raw`), no sobre estilos computados.
- Hay un test existente `src/test/tokenUsage.test.js` que prohíbe `text-accent`; no introducir `text-accent` (usar `text-brand`).
- `src/theme/tokens.css` empieza con un comentario largo: no agregar comentarios nuevos (regla del repo), tampoco "limpiar" los viejos.
- `--radius-2xl` no existía en `@theme` (usaba el default 1rem); al definirlo con variable el valor VL debe ser exactamente `1rem` o cambia el render de 93 usos.
- Si `--on-accent` no está definido en el bloque dark VL, `bg-primary text-primary-foreground` rompe el dark VL: está listado en el paso 4c.

---

## P2. Catálogo y harness de regresión visual

### 1. Objetivo y "terminado"
Página `/dev/catalog` con todos los primitivos y sus estados, y un spec de Playwright que captura la matriz diseño x tema x ancho sin backend.
Terminado: baselines VL generadas y commiteadas; `npx playwright test -c playwright.visual.config.js` verde dos corridas seguidas (sin flakiness); la ruta no existe en el build de producción normal.
Cero cambio en pantallas reales.

### 2. Prerrequisitos
P1 mergeado. Sin migraciones.

### 3. Checklist
1. **Crear `src/pages/DesignCatalog.jsx`**. Secciones, cada una `<section aria-labelledby>` con `<h2>` en castellano y `data-testid="catalog-<id>"` (ids: `buttons`, `cards`, `pills`, `tabs`, `inputs`, `table`, `dialog`, `skeleton`, `stepper`, `progress`, `selects`). Contenido:
   - `buttons`: `Button` por cada `variant` (`default`, `outline`, `secondary`, `ghost`, `destructive`, `link`, `gradient`) x `size` (`default`, `sm`, `lg`, `icon`), más `disabled` y `loading`.
   - `cards`: `GlassCard`, `GlassCard interactive`, `StatCard`.
   - `pills`: `StatusPill` en sus 5 tonos con y sin `dot`.
   - `tabs`: `Tabs` con `TabsList variant="segmented"` y 4 `TabsTrigger`, uno activo (`defaultValue`).
   - `inputs`: `Input` normal, con valor, `aria-invalid`, `disabled`, `readOnly`; `Textarea`; `PasswordInput`; `Checkbox`; `Switch`.
   - `selects`: `Select` cerrado, y abierto controlado (`open` fijo con `?open=select`).
   - `table`: `Table` dentro de `GlassCard` con 4 filas, fila `data-state="selected"`.
   - `dialog`: botón que abre `Dialog` (con `?open=dialog` se abre solo al montar).
   - `skeleton`: `Skeleton` x3 con ancho distinto.
   - `stepper`, `progress`: `Stepper` con 4 pasos, `ProgressBar` en 3 tonos.
   Datos 100% estáticos en el archivo (sin `useQuery`). Textos de ejemplo en castellano. Exportar `export function DesignCatalog()`.
2. **Modificar `src/routes/AppRouter.jsx`**: dentro del `<Route element={<PublicLayout />}>` (línea ~33), después del `map` de `PUBLIC_ROUTES`:
```jsx
{showCatalog && <Route path="/dev/catalog" element={<DesignCatalog />} />}
```
   con `const showCatalog = import.meta.env.DEV || import.meta.env.VITE_ENABLE_CATALOG === 'true';` al tope del módulo e import de `DesignCatalog`. **No** agregar la ruta a `featureRoutes.jsx` (rompería `routeTable.test.jsx` y su snapshot `src/routes/__snapshots__/routeTable.test.jsx.snap`).
3. **Crear `src/pages/DesignCatalog.test.jsx`** (ver Tests).
4. **Crear `e2e/playwright.visual.config.js`**:
```js
import { defineConfig } from '@playwright/test';

const port = process.env.E2E_VISUAL_PORT ?? '4180';

export default defineConfig({
  testDir: './specs/visual',
  fullyParallel: false,
  workers: 1,
  timeout: 60_000,
  reporter: [['list']],
  expect: { toHaveScreenshot: { maxDiffPixelRatio: 0.001, animations: 'disabled' } },
  snapshotPathTemplate: '{testDir}/__screenshots__/{projectName}/{testFilePath}/{arg}{ext}',
  use: { baseURL: `http://localhost:${port}`, locale: 'es-AR', reducedMotion: 'reduce' },
  projects: [{ name: 'chromium', use: { browserName: 'chromium' } }],
  webServer: {
    command: `VITE_ENABLE_CATALOG=true npm run build && npm run preview -- --port ${port} --strictPort`,
    cwd: '../frontend',
    url: `http://localhost:${port}/dev/catalog`,
    timeout: 180_000,
    reuseExistingServer: false,
  },
});
```
5. **Modificar `e2e/playwright.config.js`**: agregar `'**/visual/**'` a `testIgnore` (hoy `'**/demo/**'`): `testIgnore: ['**/demo/**', '**/visual/**']`.
6. **Crear `e2e/specs/visual/catalog.spec.js`**:
```js
import { test, expect } from '@playwright/test';

const DESIGNS = ['vl', 'b'];
const THEMES = ['light', 'dark'];
const VIEWPORTS = [{ name: 'desktop', width: 1280, height: 900 }, { name: 'mobile', width: 390, height: 844 }];
const SECTIONS = ['buttons', 'cards', 'pills', 'tabs', 'inputs', 'selects', 'table', 'skeleton', 'stepper', 'progress'];

for (const design of DESIGNS) {
  for (const theme of THEMES) {
    for (const viewport of VIEWPORTS) {
      test.describe(`${design}-${theme}-${viewport.name}`, () => {
        test.use({ viewport: { width: viewport.width, height: viewport.height } });

        test.beforeEach(async ({ page }) => {
          await page.route('**/api/**', (route) => route.fulfill({ status: 401, json: {} }));
          await page.addInitScript(([d, t]) => {
            localStorage.setItem('design', d);
            localStorage.setItem('tema', t);
          }, [design, theme]);
          await page.goto('/dev/catalog');
          await page.evaluate(() => document.fonts.ready);
        });

        for (const section of SECTIONS) {
          test(`section ${section}`, async ({ page }) => {
            await expect(page.getByTestId(`catalog-${section}`)).toHaveScreenshot(`${section}.png`);
          });
        }

        test('section dialog', async ({ page }) => {
          await page.goto('/dev/catalog?open=dialog');
          await expect(page.getByRole('dialog')).toHaveScreenshot('dialog.png');
        });
      });
    }
  }
}
```
   Ajustar la URL del API al valor real de `VITE_API_URL`/`apiFetch` (verificar `src/api/client.js`; la ruta `**/api/**` es una suposición no verificada).
7. **Modificar `e2e/package.json`**: script `"test:visual": "playwright test -c playwright.visual.config.js"` y `"test:visual:update": "playwright test -c playwright.visual.config.js --update-snapshots"`.
8. **Generar baselines VL**: ejecutar solo los proyectos `vl-*` (`npx playwright test -c playwright.visual.config.js -g "^vl-" --update-snapshots`). Los `b-*` se generan al final de P4 y P5 (no ahora: aún no cambian).

### 4. Tests
| Archivo | Test | Arrange / Act / Assert |
|---|---|---|
| `src/pages/DesignCatalog.test.jsx` | `renders every catalog section` | `renderWithProviders(<DesignCatalog />)`; para cada id esperar `getByTestId('catalog-<id>')` presente |
| idem | `opens the dialog when the open parameter is dialog` | render con ruta `/dev/catalog?open=dialog` (usar el helper de `src/test/renderWithProviders.jsx`, verificar su firma); `getByRole('dialog')` presente |
| `e2e/specs/visual/catalog.spec.js` | `section <id>` (matriz) | ver paso 6 |

### 5. Comandos
```
cd frontend && npm run lint && npm run build && npm run test
cd ../e2e && npm run test:visual:update -- -g "^vl-"
cd ../e2e && npm run test:visual -- -g "^vl-"     # 2 corridas seguidas, ambas verdes
cd ../frontend && npm run build && grep -c "dev/catalog" dist/assets/*.js     # debe dar 0 en cada archivo
```

### 6. Archivos que toca
Crea: `src/pages/DesignCatalog.jsx`, `src/pages/DesignCatalog.test.jsx`, `e2e/playwright.visual.config.js`, `e2e/specs/visual/catalog.spec.js`, `e2e/specs/visual/__screenshots__/**`. Modifica: `src/routes/AppRouter.jsx`, `e2e/playwright.config.js`, `e2e/package.json`.

### 7. Trampas
- Las capturas dependen de SO y de fuentes: Manrope/Sora se cargan de Google Fonts (`index.html:11`). Sin red las capturas usan fallback y todo difiere. Decisión: **baselines solo locales (macOS), no se corren en GitHub Actions**; el job de CI no cambia. Ver pregunta Q4.
- `reducedMotion: 'reduce'` desactiva el shimmer (la regla global de `index.css:102-108` baja duraciones a 0.01ms), pero `animation-iteration-count: 1` deja el barrido en su estado final; el `Skeleton` debe capturarse igual. Si flapea, ocultar `.skeleton-shimmer::after` con `page.addStyleTag`.
- `AppRouter` muestra `CargaInicial` mientras `useAuth().cargando`; sin backend `AuthContext` hace `apiFetch('/auth/refresh')` y falla. Está sin verificar que `cargando` termina en false con 401; si no, el catálogo no se ve. Probar a mano primero con `npm run preview` sin backend.
- Radix `Select` y `Dialog` van en portal: capturar `page.getByRole('dialog')` / `listbox`, no el testid de la sección.
- `matchMedia` ya está polyfilleado en `src/test/setup.js` para Vitest.

---

## P3. Primitivos de superficie

### 1. Objetivo y "terminado"
Button, GlassCard, Card, StatusPill, Badge, Skeleton, MeshBackground, StatCard y ThemeToggle leen variables en vez de clases fijas.
Terminado: capturas `vl-*` del catálogo **idénticas** a las baselines de P2; `b-*` muestran botón sólido con borde, cards planas con borde, fondo plano, sin blur ni glow.
`npm run lint`, `build`, `test` verdes.

### 2. Prerrequisitos
P1, P2.

### 3. Checklist
1. **Modificar `src/components/GlassCard.jsx`** (reemplazar el cuerpo; sin comentarios):
```jsx
import { cn } from '@/lib/utils';

export function GlassCard({ className, interactive = false, ...props }) {
  return (
    <div
      className={cn(
        'rounded-card border border-border bg-surface shadow-card backdrop-blur-(--surface-blur) backdrop-saturate-(--surface-saturate)',
        interactive &&
          'cursor-pointer transition-[transform,border-color,box-shadow] duration-300 ease-[cubic-bezier(0.22,1,0.36,1)] hover:translate-y-(--card-lift-y) hover:border-brand/40',
        className,
      )}
      {...props}
    />
  );
}
```
   Se elimina la prop `style` con `boxShadow` inline (reemplazada por `shadow-card`). Si algún caller pasa `style` sigue yendo por `...props`. Verificar: `grep -rn "<GlassCard[^>]*style=" src`.
2. **Modificar `src/components/ui/button.jsx`**: 
   a. Base (línea 9): `rounded-lg` -> `rounded-control`.
   b. Variante `gradient` (líneas 23-26) por:
```js
        gradient:
          "rounded-(--r-btn-primary) border-(--btn-primary-border) bg-(image:--btn-primary-bg) font-semibold text-on-accent shadow-(--btn-primary-shadow) hover:translate-y-(--btn-lift-y) hover:bg-(image:--btn-primary-bg-hover) hover:shadow-(--btn-primary-shadow-hover) active:translate-y-0",
        primary:
          "rounded-(--r-btn-primary) border-(--btn-primary-border) bg-(image:--btn-primary-bg) font-semibold text-on-accent shadow-(--btn-primary-shadow) hover:translate-y-(--btn-lift-y) hover:bg-(image:--btn-primary-bg-hover) hover:shadow-(--btn-primary-shadow-hover) active:translate-y-0",
```
   (`primary` es el nombre definitivo; `gradient` queda como alias hasta que 26.D lo reemplace por codemod en los 108 usos.) Quitar el comentario de las líneas 23-24 **no** (preexistente; no tocar).
   c. `outline`: `bg-background` -> `bg-control`; sacar `dark:bg-input/30 dark:hover:bg-input/50` solo si `b-dark` se ve mal (decidir con la captura).
   d. `xs`/`sm`/`icon-xs`/`icon-sm`: reemplazar `rounded-[min(var(--radius-md),10px)]` y `rounded-[min(var(--radius-md),12px)]` por `rounded-control` (en VL esos eran `min(1rem,10px)` = 10px y 12px; cambiar a `rounded-control` altera VL: **conservar los `min(...)` tal cual** y que en B resuelvan por `--radius-md` = 0.5rem). No tocar.
3. **Modificar `src/components/ui/card.jsx`**: línea 15 `rounded-xl` -> `rounded-card`, `ring-1 ring-foreground/10` -> `ring-1 ring-(--ring-surface)`, `*:[img:first-child]:rounded-t-xl` y `*:[img:last-child]:rounded-b-xl` -> `rounded-t-card` / `rounded-b-card`; `CardHeader` `rounded-t-xl` -> `rounded-t-card`; `CardFooter` `rounded-b-xl` -> `rounded-b-card`. (Card no tiene uso hoy; igual se alinea para no dejar un primitivo con radio viejo.)
4. **Modificar `src/components/StatusPill.jsx`** (líneas 8-14 y 28):
```js
const TONOS = {
  success: 'bg-success-bg text-pill-success',
  warning: 'bg-warning-bg text-pill-warning',
  danger: 'bg-danger-bg text-pill-danger',
  accent: 'bg-accent-soft text-primary',
  neutral: 'bg-neutral-bg text-pill-neutral',
};
```
   La forma (`rounded-full px-3 py-1 text-[11px] font-bold`) no cambia (B mantiene píldora). 
5. **Modificar `src/components/ui/badge.jsx` línea 8**: `rounded-4xl` queda (píldora en B); sin cambios salvo `default: "bg-primary text-primary-foreground"` que ya hereda `--on-accent`. Solo verificar la captura.
6. **Modificar `src/components/Skeleton.jsx`**: `rounded-lg` -> `rounded-control`.
7. **Modificar `src/components/MeshBackground.jsx`** (sin comentarios):
```jsx
export function MeshBackground() {
  return (
    <div className="fixed inset-0 -z-10 overflow-hidden">
      <div className="absolute inset-0" style={{ background: 'var(--page-bg)' }} />
      <div
        className="mesh-blob absolute -top-44 -left-36 h-[620px] w-[620px] rounded-full blur-md"
        style={{ background: 'radial-gradient(circle, var(--accent-2) 0%, transparent 70%)', opacity: 0.4 }}
      />
      <div
        className="mesh-blob absolute -bottom-56 -right-40 h-[680px] w-[680px] rounded-full blur-md"
        style={{ background: 'radial-gradient(circle, var(--accent) 0%, transparent 70%)', opacity: 0.35 }}
      />
    </div>
  );
}
```
   y en `src/index.css` (al final de `@layer base`): `:root[data-design='b'] .mesh-blob { display: none; }` (fuera de `@layer`, después del bloque base, porque `display:none` debe ganarle a las utilidades).
8. **Modificar `src/components/ThemeToggle.jsx`** línea 13: `'bg-gradient-to-br from-brand to-accent-2'` -> `'bg-(image:--btn-primary-bg)'`.
9. **Modificar `src/components/StatCard.jsx`**: sin cambios (usa `GlassCard`); verificar captura.
10. Regenerar capturas y comparar: `vl-*` deben pasar **sin actualizar**; generar baselines `b-*` de las secciones `buttons`, `cards`, `pills`, `skeleton`, `progress`.

### 4. Tests
| Archivo | Test | Arrange / Act / Assert |
|---|---|---|
| `src/components/GlassCard.test.jsx` (nuevo) | `uses card radius and surface tokens` | render `<GlassCard data-testid="c" />`; `toHaveClass('rounded-card','bg-surface','shadow-card')` |
| idem | `interactive variant adds the lift hover class` | render con `interactive`; `toHaveClass('hover:translate-y-(--card-lift-y)')` |
| idem | `does not set an inline box shadow` | `expect(el.style.boxShadow).toBe('')` |
| `src/components/ui/button.test.jsx` (nuevo) | `gradient and primary variants share the same token classes` | render ambos; comparar que cada uno contiene `bg-(image:--btn-primary-bg)` y `rounded-(--r-btn-primary)` |
| idem | `loading disables the button and shows the spinner` | `render(<Button loading>Guardar</Button>)`; `toBeDisabled()` |
| `src/components/StatusPill.test.jsx` (nuevo) | `warning tone uses the readable pill foreground token` | `render(<StatusPill tone="warning">Pendiente</StatusPill>)`; `toHaveClass('text-pill-warning')` y no `text-warning` |
| idem | `dot is rendered only when requested` | con/sin `dot`; `container.querySelectorAll('span span').length` 1 / 0 |

### 5. Comandos
```
cd frontend && npm run lint && npm run build && npm run test
cd ../e2e && npm run test:visual -- -g "^vl-"          # debe pasar sin tocar baselines
cd ../e2e && npm run test:visual:update -- -g "^b-.*(buttons|cards|pills|skeleton|progress)"
```
Revisión manual en `?design=b` claro y oscuro.

### 6. Archivos que toca
`src/components/GlassCard.jsx`, `ui/button.jsx`, `ui/card.jsx`, `StatusPill.jsx`, `Skeleton.jsx`, `MeshBackground.jsx`, `ThemeToggle.jsx`, `index.css`, tests nuevos de GlassCard/Button/StatusPill, baselines `b-*`.

### 7. Trampas
- `bg-gradient-to-br` en Tailwind v4 interpola en `oklab`; por eso el token VL lleva `in oklab`. Si la captura VL del botón difiere en el degradé, es esto.
- Sintaxis v4 de valores por variable: `bg-(image:--x)`, `shadow-(--x)`, `rounded-(--x)`, `border-(--x)`, `hover:translate-y-(--x)`, `backdrop-blur-(--x)`. Si `backdrop-blur-(--surface-blur)` no genera CSS con `0px`, usar `backdrop-blur-[var(--surface-blur)]`.
- `border-(--btn-primary-border)` con valor `transparent` mantiene el `border border-transparent` de la base: el ancho no cambia entre VL y B (1px).
- `text-white` del botón se pasa a `text-on-accent`: en VL vale `oklch(99% 0 0)` vs `white` (diferencia imperceptible, pero la captura exige `maxDiffPixelRatio` 0.001; si falla, usar `--on-accent: white` en VL).
- `hover:-translate-y-0.5` era negativo: la variable `--btn-lift-y` ya está firmada (`-0.125rem`).
- `StatusPill` usa `text-primary` en `accent`: `--primary` = `--accent`, en B oscuro contrasta 6.7:1 sobre `accent-soft`.
- Tests existentes con `toHaveClass` (DataTable, BillingRunsPage, DirectorSubjectReview, PageContainer) no tocan estas clases, pero correr la suite completa.

---

## P4. Primitivos de entrada, overlays, tabla y tabs

### 1. Objetivo y "terminado"
Input, Select, Textarea, Dialog, Popover, Dropdown, Sheet, Sonner, Table y Tabs leen variables.
Terminado: `vl-*` idénticas a baselines; `b-*` muestran inputs de 8px con fondo de superficie y borde, diálogo plano con borde y sombra suave sin blur, tabla con encabezado `--table-head`, tabs segmentado con indicador sólido sin glow.
Lint, build y test verdes.

### 2. Prerrequisitos
P3.

### 3. Checklist
1. **`src/components/ui/input.jsx` línea 15**: `rounded-lg border border-input bg-transparent` -> `rounded-control border border-input bg-control`; quitar `dark:bg-input/30` solo si la captura `b-dark` lo exige (en VL dark debe conservarse: no tocar `dark:`).
2. **`src/components/ui/select.jsx`**: línea 42 `rounded-lg` -> `rounded-control` y `bg-transparent` -> `bg-control`; línea 42 `data-[size=sm]:rounded-[min(var(--radius-md),10px)]` queda; línea 67 `rounded-lg` -> `rounded-control`, `ring-foreground/10` -> `ring-(--ring-surface)`, `backdrop-blur-[28px] backdrop-saturate-[1.6]` -> `backdrop-blur-(--surface-blur) backdrop-saturate-(--surface-saturate)`.
3. **`src/components/ui/textarea.jsx`**: mismo tratamiento que Input (radio y fondo).
4. **`src/components/ui/dialog.jsx`**: 
   - Overlay (línea 42): `supports-backdrop-filter:backdrop-blur-xs` -> `supports-backdrop-filter:backdrop-blur-(--overlay-blur)`.
   - Content (línea 61): `rounded-xl bg-dialog-bg ... ring-1 ring-foreground/10 backdrop-blur-[28px] backdrop-saturate-[1.6]` -> `rounded-dialog bg-dialog-bg ... ring-1 ring-(--ring-surface) shadow-overlay`, y eliminar blur/saturate (el diálogo ya es sólido por `--dialog-bg`). Para VL no perder fidelidad: `shadow-overlay` en VL vale `--sh-overlay` (ver tabla) pero hoy el diálogo **no** tiene sombra: definir `--sh-overlay` VL = `none` para Dialog y usar otra variable para popovers; **corrección**: crear `--sh-dialog` (VL `none`, B `var(--sh-overlay)`), y que Dialog use `shadow-(--sh-dialog)`. Agregar esa variable a `tokens.css` y `tokens-b.css` dentro de este paso.
   - Footer (línea 101): `rounded-b-xl` -> `rounded-b-dialog`.
   - Textos en inglés heredados (`Close` línea 70, línea 108): traducir a `Cerrar` (texto visible).
5. **`src/components/ui/popover.jsx`, `dropdown-menu.jsx`, `sheet.jsx`, `command.jsx`**: reemplazar `backdrop-blur-[28px] backdrop-saturate-[1.6]` por las variables; `ring-foreground/10` por `ring-(--ring-surface)`; en `sheet.jsx` línea 40 `supports-backdrop-filter:backdrop-blur-*` por `backdrop-blur-(--overlay-blur)`. Comando de verificación al final.
6. **`src/components/ui/sonner.jsx` línea 41**: `"cn-toast backdrop-blur-[28px] backdrop-saturate-[1.6]"` -> `"cn-toast backdrop-blur-(--surface-blur) backdrop-saturate-(--surface-saturate)"`.
7. **`src/components/ui/table.jsx`**: línea 26 `bg-muted` -> `bg-(--table-head-bg)`; línea 78 `text-[11px]` -> `text-(length:--table-head-size)`; el resto igual. Conservar `font-bold`.
8. **`src/components/ui/tabs.jsx`**:
   - Línea 23 (`tabsListVariants`): `rounded-lg` -> `rounded-(--r-seg)` solo en variante segmentada; para no alterar `default` y `line`, mover: base `rounded-lg` queda; en `segmented` agregar `rounded-(--r-seg)` (twMerge de `cn` deja el último). En VL `--r-seg` = `1.375rem` = `rounded-lg`, idéntico.
   - Línea 92 (indicador): reemplazar `rounded-md bg-gradient-to-br from-brand to-accent-2 shadow-[0_4px_16px_-4px_color-mix(in_oklch,var(--accent)_65%,transparent)]` por `rounded-(--r-seg-indicator) bg-(image:--seg-indicator-bg) shadow-(--seg-indicator-shadow)`.
   - Línea 113: `data-active:text-white` (variante segmentada) -> `group-data-[variant=segmented]/tabs-list:data-active:text-(--seg-active-fg)`.
9. **`src/index.css` `.skeleton-shimmer`, `.scroll-fade-y`**: sin cambios.
10. Capturas: `vl-*` deben pasar; generar `b-*` de `inputs`, `selects`, `table`, `tabs`, `dialog`, `stepper`.
11. **Comprobación de residuos** (debe imprimir solo lo planeado para P6):
```
cd frontend && grep -rn "backdrop-blur-\[28px\]\|backdrop-saturate-\[1.6\]" src/components/ui src/components/GlassCard.jsx
```
    Debe dar 0 líneas en `components/ui` y `GlassCard`. Quedan fuera de este paquete: `DocenteTomarAsistencia.jsx`, `SeccionAsistencia.jsx`, `InscripcionWizard.jsx`, `AlumnoMateriaDetalle.jsx`, `TermRowMenu.jsx`, `NotificationBell.jsx`, `MonthlyRunItemsTable.jsx`, `PaymentActionsMenu.jsx`, `MobileMenu.jsx` (P5/P6), `CartesianChart.jsx`.

### 4. Tests
| Archivo | Test | Arrange / Act / Assert |
|---|---|---|
| `src/components/ui/input.test.jsx` (nuevo) | `uses the control radius and control background tokens` | render `<Input aria-label="Nombre" />`; `toHaveClass('rounded-control','bg-control')` |
| `src/components/ui/tabs.test.jsx` (nuevo) | `segmented list renders the sliding indicator with token classes` | render `Tabs`/`TabsList variant="segmented"`/2 triggers; mockear `offsetLeft/offsetWidth` para que `useSlidingIndicator` mida; indicador `[aria-hidden]` con `bg-(image:--seg-indicator-bg)` |
| idem | `active segmented trigger exposes role tab and selected state` | `getByRole('tab', { name: 'Resumen' })` con `aria-selected="true"` |
| `src/components/ui/table.test.jsx` (nuevo) | `header uses the table head token and size variable` | render `Table`; `getByRole('columnheader')` con clase `text-(length:--table-head-size)` |
| `src/components/ui/dialog.test.jsx` (nuevo) | `close button is labelled in Spanish` | abrir `Dialog open`; `getByRole('button', { name: 'Cerrar' })` |
| `src/theme/tokens.test.js` | `design B defines the dialog shadow variable` | `bCss` contiene `--sh-dialog` |

### 5. Comandos
```
cd frontend && npm run lint && npm run build && npm run test
cd ../e2e && npm run test:visual -- -g "^vl-"
cd ../e2e && npm run test:visual:update -- -g "^b-.*(inputs|selects|table|tabs|dialog|stepper)"
```

### 6. Archivos que toca
`src/components/ui/{input,select,textarea,dialog,popover,dropdown-menu,sheet,command,sonner,table,tabs}.jsx`, `src/theme/tokens.css`, `src/theme/tokens-b.css`, tests nuevos, baselines `b-*`.

### 7. Trampas
- `components/ui/` viene del CLI de shadcn: si en el futuro alguien corre `npx shadcn add` sobre uno de estos archivos pisa los cambios. Anotar en `docs/context/frontend.md` (P6) que estos archivos tienen modificaciones locales.
- `DataTable` (`components/table/DataTable.jsx:25,51`) define sombras y celdas sticky con `bg-dialog-bg`: con B `--dialog-bg` en oscuro es un escalón sobre `surface`, lo que dejaría las celdas sticky de otro tono que la fila. Verificar en el catálogo con tabla ancha y, si pasa, usar `bg-surface` en `STICKY_START_CELL` (cambia VL: es traslúcido). Alternativa: que `--dialog-bg` B oscuro = `--surface` (opción más segura; ver Q3).
- `Tabs` variante `default` y `line` no se migran (no se usan: la convención es `segmented`).
- El `useSlidingIndicator` mide con `MutationObserver` sobre `class`/`data-state`: cambiar `rounded-*` no afecta; pero un cambio de `padding` sí. No tocar el padding del trigger.
- Lo más probable que flapee: `Select` abierto (animación `zoom-in-95`); con `reducedMotion: 'reduce'` queda resuelto.

---

## P5. Shell (layout, sidebar, header, drawer)

### 1. Objetivo y "terminado"
Con `data-design='b'`: sidebar plano de alto completo con borde derecho, header como barra plana de ancho completo con borde inferior, contenido con padding propio, drawer mobile plano. Con `vl` el shell queda igual.
Terminado: capturas del shell B (claro, oscuro, 390px) coinciden con el mockup aprobado en G1; test de `RoleShell` verde; capturas VL del catálogo siguen idénticas.

### 2. Prerrequisitos
P3, P4 y **G1 aprobada** (mockup Artifact del shell revisado por `ux-advisor`). No empezar sin eso.

### 3. Checklist
1. **`src/layouts/RoleShell.jsx`**:
   - Línea 32: `flex h-screen flex-col gap-5 overflow-hidden p-5 lg:flex-row` -> `flex h-screen flex-col gap-(--shell-gap) overflow-hidden p-(--shell-pad) lg:flex-row`.
   - Línea 40: `flex min-w-0 flex-1 flex-col gap-5 overflow-hidden` -> `flex min-w-0 flex-1 flex-col gap-(--shell-gap) overflow-hidden`.
   - Línea 48 `<main className="flex min-w-0 flex-1 flex-col overflow-y-auto">` -> agregar `design-b:px-4 design-b:py-5 sm:design-b:px-8 sm:design-b:py-6` (B necesita padding propio porque el shell ya no lo da). Las clases con variante `design-b:` solo aplican en B.
   - Línea 58 (contenedor del breadcrumb) y `PageContainer` mantienen `max-w-[1200px]`.
2. **`src/components/Sidebar.jsx`**:
   - Línea 14 `NAV_ITEM_BASE`: `rounded-lg` -> `rounded-control`; **quitar** `hover:translate-x-[3px]` solo en B: agregar `design-b:hover:translate-x-0`.
   - Línea 15 `NAV_ITEM_ACTIVO`: `'nav-item-activo text-white'` -> `'nav-item-activo text-(--nav-active-fg)'`.
   - Línea 48: `<GlassCard className="hidden h-full w-64 ... p-5 lg:flex">` -> agregar `design-b:rounded-none design-b:border-0 design-b:border-r`.
   - Línea 70 (indicador deslizante): `rounded-lg bg-gradient-to-br from-brand to-accent-2 shadow-sm` -> `rounded-control bg-(image:--nav-indicator-bg) design-b:shadow-none shadow-sm`. En VL queda el `shadow-sm` actual.
   - Se **conserva** el indicador deslizante (decisión "movimiento actual"). Verificar contra G1 si el activo es relleno suave o sólido (Q2).
3. **`src/components/TopHeader.jsx`**:
   - Línea 19 (wrapper `mx-auto w-full max-w-[1200px] shrink-0`): agregar `design-b:max-w-none`.
   - Línea 20 (`GlassCard` del header): agregar `design-b:rounded-none design-b:border-0 design-b:border-b design-b:px-4 sm:design-b:px-8`.
   - Línea 33 avatar: `bg-gradient-to-br from-primary to-brand text-white` -> `bg-primary text-on-accent` (en VL pierde el degradé `primary->brand`, que son el mismo color (`--primary` = `--accent`): sin cambio visual real; confirmar con captura).
   - Línea 29 `rounded-xl` del avatar -> `rounded-control`.
4. **`src/components/MobileMenu.jsx`**: línea 11 `NAV_ITEM_ACTIVO = 'bg-gradient-to-br from-brand to-accent-2 text-white shadow-sm'` -> `'bg-(image:--nav-indicator-bg) text-(--nav-active-fg) shadow-sm design-b:shadow-none'`; línea 87: reemplazar `backdrop-blur-[28px] backdrop-saturate-[1.6]` por variables y `shadow-2xl` por `shadow-overlay` (VL: ver nota); línea 78 revisar el botón hamburguesa.
5. **`src/components/Breadcrumb.jsx`**: revisar radios (`grep -n "rounded" src/components/Breadcrumb.jsx`); sin cambios previstos.
6. **`src/layouts/PublicLayout.jsx` y las 7 pantallas con `MeshBackground`**: sin cambios (usa `--page-bg`).
7. **`src/index.css`**: `.scroll-fade-y` se conserva. Sin cambios.
8. Capturas del shell: agregar al catálogo una sección `shell` no es viable (RoleShell necesita router/auth). En su lugar, spec extra `e2e/specs/visual/shell.spec.js` con `page.route` que simula `/me` de un DIRECTOR (usar la misma técnica de stub que la Épica 26 menciona en el diagnóstico) y captura `/inicio` en `vl|b` x claro/oscuro x 1280/390. Datos stub mínimos: usuario con `roles:['DIRECTOR']`. Las rutas de API a stubear hay que relevarlas al empezar (suposición no verificada: `/me`, `/auth/refresh`, notificaciones).

### 4. Tests
| Archivo | Test | Arrange / Act / Assert |
|---|---|---|
| `src/layouts/RoleShell.test.jsx` (nuevo) | `shell wrapper reads the spacing variables` | render dentro de `MemoryRouter` + providers con `items` mínimos; `container.firstChild` con clases `p-(--shell-pad)` y `gap-(--shell-gap)` |
| `src/components/Sidebar.test.jsx` (nuevo) | `active item carries the navigation marker used by the sliding indicator` | render con ruta activa; `getByRole('link', { name: 'Inicio' })` con clase `nav-item-activo` |
| idem | `logout button is rendered and calls logout` | mock de `useAuth`; click `Cerrar sesión`; `logout` llamado una vez |
| `src/layouts/DirectorLayout.test.jsx`, `AdministrativoLayout.test.jsx` | existentes: deben seguir verdes sin cambios | — |

### 5. Comandos
```
cd frontend && npm run lint && npm run build && npm run test
cd ../e2e && npm run test:visual -- -g "^vl-"
cd ../e2e && npm run test:visual:update -- -g "^b-.*shell"
```
Prueba manual: `?design=b` en `/inicio` de cada rol (director, administrativo, docente, alumno, platform admin) en 1280, 768 y 390; navegar entre rutas viendo el indicador deslizante; abrir drawer.

### 6. Archivos que toca
`src/layouts/RoleShell.jsx`, `src/components/{Sidebar,TopHeader,MobileMenu}.jsx`, tests nuevos, `e2e/specs/visual/shell.spec.js`.

### 7. Trampas
- `RoleShell` fija `h-screen overflow-hidden`: con padding 0 en B el scroll lo tiene `<main>`; si el padding se pone en el wrapper en vez de en `<main>`, la barra de scroll queda separada del borde.
- La variante `design-b:` genera `:root[data-design='b'] .clase`: especificidad mayor que utilidades normales, por eso gana sin `!important`. Si una utilidad base con variante `lg:` compite, el orden de generación decide: probar en 1280 y 390.
- `hidden lg:flex` del Sidebar y `MobileMenu` nunca conviven (comentario existente en `RoleShell`); no romperlo.
- El `ThemeToggle` y la campana (`NotificationBell`, `rounded-*` y blur propios, `NotificationBell.jsx:68`) quedan para P6.
- `useBreadcrumb` + `max-w-[1200px]` alinean con `PageContainer`; con el nuevo padding horizontal de `<main>` el ancho útil cambia 16-32px: revisar pantallas anchas (tomar asistencia, `DataTable` con `minWidth`).

---

## P6. Barrido de residuos, flip del default y documentación

### 1. Objetivo y "terminado"
Sin brillos ni blur residuales en B; `VITE_DEFAULT_DESIGN=b`; docs actualizadas.
Terminado: `grep` de residuos limpio o justificado; capturas B aprobadas por Gabriel (G2); lint/build/test verdes; el default en producción es B.

### 2. Prerrequisitos
P3-P5 y **G2**. Este paquete es mecánico: modelo Haiku para los reemplazos, revisión de capturas por Sonnet.

### 3. Checklist
1. **Inventario de residuos** (guardar la salida en la descripción del PR):
```
cd frontend
grep -rn "backdrop-blur\|backdrop-saturate" src --include='*.jsx'
grep -rn "shadow-\[" src --include='*.jsx'
grep -rln "bg-gradient\|from-brand\|to-accent-2" src --include='*.jsx'
grep -rn "text-white" src --include='*.jsx' | wc -l
grep -rn "oklch(" src --include='*.jsx' --include='*.css' | grep -v "src/theme/"
```
2. **Reemplazos mecánicos** (por regex, revisar cada diff):
   - `backdrop-blur-[28px] backdrop-saturate-[1.6]` (y `[20px]`) -> `backdrop-blur-(--surface-blur) backdrop-saturate-(--surface-saturate)` en `SeccionAsistencia.jsx`, `InscripcionWizard.jsx`, `AlumnoMateriaDetalle.jsx`, `TermRowMenu.jsx`, `NotificationBell.jsx`, `MonthlyRunItemsTable.jsx`, `PaymentActionsMenu.jsx`, `MobileMenu.jsx`, `DocenteTomarAsistencia.jsx`, `CartesianChart.jsx`.
   - Gradientes sobre botones raw (p. ej. `ForgotPassword.jsx:270`): `bg-gradient-to-br from-brand to-accent-2 ... shadow-[...]` -> `<Button variant="primary">` si es un `<button>` crudo; si es un bloque decorativo (`DetalleCurso.jsx:55`, `DetalleCarrera.jsx:69`, `AlumnoInicio.jsx:142`, `Stepper.jsx:62`, `InscripcionWizard.jsx:584`) dejar el degradé (aplana solo) y quitar su `shadow-[...]` con glow.
   - `text-white` sobre fondo de acento -> `text-on-accent` (en B oscuro el acento es claro y el blanco es ilegible). Los que están sobre fondo oscuro fijo (overlays de imagen) se dejan. Lista de 46 apariciones: revisar una por una.
   - `STICKY_SHADOW` (`DataTable.jsx:25`, `GradeGridTable.jsx:19-20`, `DocenteTomarAsistencia.jsx:555`): son sombras funcionales de scroll horizontal, **no** brillo: no tocar.
3. **Flip del default**: crear `frontend/.env.production` con `VITE_DEFAULT_DESIGN=b` y el mismo valor en `.env.development`; documentar en `README.md` de `frontend`. (Verificar que `.env*` no está ignorado por git y que Docker/CI hacen build con esos archivos: `docker-compose*.yml` y workflows. Sin verificar.)
4. **Documentación** (obligatoria según `docs/context/components.md`): 
   - `docs/context/frontend.md`: reemplazar la sección "Sistema visual Vidrio Líquido 2.0" por "Sistema visual (dirección B)": flag `data-design`, lista de variables, regla "cero `oklch()` ni sombras con color de marca fuera de `src/theme/`", botón `variant="primary"` (alias `gradient`), `design-b:` solo para estructura; borrar la frase "Los tokens oscuros se definen dos veces a propósito".
   - `docs/context/components.md`: GlassCard (ya sin vidrio; el nombre queda hasta 26.D), MeshBackground, Button (`primary`), Table.
   - Obsidian: `Documento maestro - Stack y sistema de diseño.md` y la nota de Épica 26 (marcar 26.A y 26.B hechas, con fecha).
5. **Regenerar todas las baselines B** y adjuntar las capturas claro/oscuro/390 para G2.
6. Lista de deuda a 26.D (escribirla en la nota de Épica 26): codemod `variant="gradient"` -> `primary` (108 usos); `GlassCard` -> `Surface`; `rounded-*` de 82/186/93 usos -> `rounded-control|card|dialog`; 748 `text-[Npx]` -> escala nombrada; borrar el bloque VL, `tokens-b.css` pasa a `:root`, `design-b:` y el flag; borrar `.card-avisos`/`.tabla-avisos` (`index.css:171-229`) y los `backdrop-blur` de celdas sticky.

### 4. Tests
| Archivo | Test | Arrange / Act / Assert |
|---|---|---|
| `src/test/tokenUsage.test.js` (existente, agregar) | `no component hardcodes a glass blur value` | reutilizar `sources`; regex `/backdrop-blur-\[\d+px\]/`; offenders vacío |
| idem | `no component outside the theme declares oklch colors inline` | regex `/oklch\(/` en fuentes fuera de `/src/theme/` y fuera de `DataTable.jsx` (sombra funcional) -> vacío; si hay falsos positivos, lista de excepciones explícita |
| idem | `buttons that want white text on the brand color use the on-accent token` | regex `/bg-primary[^"']*text-white/`; offenders vacío |

### 5. Comandos
```
cd frontend && npm ci && npm run lint && npm run build && npm run test
cd ../e2e && npm run test:visual            # matriz completa vl y b
cd ../frontend && npm run build && npm run preview     # abrir sin ?design= y confirmar data-design="b"
```

### 6. Archivos que toca
Los ~12 archivos de la lista del paso 2, `src/test/tokenUsage.test.js`, `.env.production`, `.env.development`, `README.md`, `docs/context/frontend.md`, `docs/context/components.md`, Obsidian.

### 7. Trampas
- Un `<Link>`/`<button>` con `text-white` sobre fondo `bg-brand` pasa de 5.8:1 (claro) a ilegible en oscuro B (1.9:1) si no se migra a `text-on-accent`.
- `bg-primary` = acento: texto `text-primary-foreground` ya resuelve por `--color-primary-foreground`; solo los `text-white` literales fallan.
- Las capturas VL deben seguir pasando hasta el último commit del PR; el flip solo cambia el default, no las baselines (que fijan el diseño por `localStorage`).
- Tests de snapshot: solo `routeTable.test.jsx` (rutas), no afectado.
- No eliminar VL en este PR: hace falta como respaldo hasta cerrar 26.C/26.D.

---

## 5. Riesgos y mitigaciones
| # | Riesgo | Mitigación |
|---|---|---|
| R1 | El flag cambia **toda** la app a la vez; pantallas sin revisar pueden verse rotas en B | Default `vl` hasta P6; G2 exige revisar catálogo y el shell; 26.C/26.D corrigen pantalla por pantalla con `?design=b` activo |
| R2 | Regresión sutil de VL al reescribir primitivos | Baselines VL previas a P3; cada paquete debe pasarlas sin actualizar; `maxDiffPixelRatio` 0.001 |
| R3 | Mapeo transitorio de radios globales (`rounded-lg|xl|2xl` ahora 8/12/8) produce mezclas raras (fila de 8px dentro de card de 12px, o botones raw de 12px) | Aceptado y acotado hasta 26.D; codemod a clases semánticas; revisión visual en catálogo y pilotos 26.C |
| R4 | Contraste: `ink-faint` del doc original falla AA (4.48) y blanco sobre acento oscuro es ilegible | Valores corregidos en sección 4; test de contraste en CI de Vitest; `--on-accent` por tema |
| R5 | Baselines de Playwright dependen del SO y de Google Fonts | Solo local en macOS; no entra al CI de GitHub; Q4 |
| R6 | Conflictos con épicas en curso (Épica 27/28 tocan las mismas pantallas) | P1-P5 solo tocan `theme/`, `components/ui/`, shell y 6 componentes compartidos; ninguna pantalla de feature salvo P6 (12 archivos, cambios de 1 línea) |
| R7 | Estructura del shell (header full-width) no se resuelve con variables | Variante `design-b:` acotada a P5 y solo detrás de G1 |
| R8 | `shadcn add` posterior pisa los `ui/` modificados | Nota en `frontend.md`; revisar el diff tras cualquier `add` |
| R9 | Quitar el bloque `prefers-color-scheme` rompe a quien tenga JS bloqueado | Equivale a tema claro; el script inline ya cubre todos los casos con JS |
| R10 | Mockups aprobados bajo VL quedan desfasados | Decisión ya tomada (no se rehacen salvo pilotos); marcarlos "superado por dirección B" en Obsidian al hacer P6 |
| R11 | Decidido (5-nov), riesgo nuevo: trampa de `localStorage` con `?design=b` (el diseño elegido queda persistido y puede sorprender en otra sesión o rama) | Mitigación a definir en P1 junto con el interruptor del flag (ver pendientes) |
| R12 | Decidido (5-nov), riesgo nuevo: deriva P1 a P6 (los valores de tokens cambian entre paquetes y se desfasan de lo revisado en G0) | Test de contraste y de paridad en cada paquete; no editar `tokens-b.css` fuera de P1 sin repetir el test |
| R13 | Decidido (5-nov), riesgo nuevo: usos de `--accent-2` que el truco `--accent-2` = `--accent` no aplana (por ejemplo sombras o `color-mix`) | Inventariar con `grep -rn "accent-2" src` en P6 y revisar uno por uno |

## PENDIENTES DE DECISIÓN DEL USUARIO (revisión G0, 5-nov)

- PENDIENTE DE DECISIÓN DEL USUARIO: `--border-strong` (token de borde reforzado propuesto por la revisión G0).
- PENDIENTE DE DECISIÓN DEL USUARIO: barra de acento de 3 px en el ítem activo del menú.
- PENDIENTE DE DECISIÓN DEL USUARIO: tarjetas planas sin sombra.
- PENDIENTE DE DECISIÓN DEL USUARIO: interruptor dev-only del flag de diseño.

## 6. Preguntas abiertas (con recomendación)
| ID | Pregunta | Recomendación |
|---|---|---|
| Q1 | Fuente de títulos: ¿se mantiene Sora (hoy `font-heading`, `index.css:17`) o B pasa todo a Manrope? El doc de direcciones solo menciona Manrope | Mantener Sora en títulos por ahora (menor cambio); decidir con G0 **Decidido (5-nov): D1, Q1 cerrada, se mantiene Sora en títulos.** |
| Q2 | Ítem activo del menú lateral: ¿relleno suave de acento con texto de acento (como el mockup Claridad Operativa) o sólido? | Suave (`accent-soft` + texto `accent`): 4.99:1 en claro, 6.7:1 en oscuro, y es lo que lee como "plano" **Decidido (5-nov): D2, ítem activo suave (`accent-soft` + texto `accent`).** |
| Q3 | `--dialog-bg` oscuro: ¿un escalón sobre `surface` o igual a `surface`? | Igual a `surface` si la separación se logra con borde y overlay; evita el desajuste con celdas sticky de `DataTable` |
| Q4 | ¿Las capturas visuales corren en CI? | No en esta etapa (fuentes y SO); correr local antes de cada PR de la épica; reevaluar si se fijan fuentes con `@fontsource` |
| Q5 | Altura de fila de tabla: B pide 48 px, `DataTable` hoy usa `h-[46px]` (test `DataTable.test.jsx:183`) | Dejar 46 en 26.A; densidad configurable en 26.B/26.D **Decidido (5-nov): D3, filas de 48 px en B (VL 46 px vía `--row-h`); ya no se deja 46 para ambos.** |
| Q6 | Objetivos táctiles de 44 px en mobile (hallazgo de `ux-advisor` sobre el mockup): botón por defecto mide `h-8` (32 px) | Aplicar `min-h-11` bajo `md` solo en B, en 26.D con las pantallas; no en este paquete |
| Q7 | Nombre definitivo de `GlassCard` (ya no es vidrio) | `Surface`, renombre mecánico en 26.D (120 archivos) |
| Q8 | ¿La "UM" de benchmark es Universidad de Mendoza? (Q1 abierta de la Épica 26) | No bloquea 26.A |
| Q9 | Marca de la institución: ¿el acento cian `#0F6E8C` debe respetar algún color institucional real? | No bloquea; los tokens son reemplazables en `tokens-b.css` |

## 7. Checklist global de aceptación
- [ ] G0, G1, G2 registradas con fecha y aprobador.
- [ ] `vl` idéntico a `develop` en la matriz completa tras P5.
- [ ] Tabla de contraste en verde (test de P1).
- [ ] `docs/context/frontend.md` y `components.md` actualizados (P6).
- [ ] Deuda a 26.D escrita en la nota de Épica 26.
