# 26-B Migración de pantallas a dirección B

Estado: spec de implementación, 5-nov-2026, sin aprobar. Épica 26 parte B (fases 26.C/26.D de la nota madre [[Épica 26 - Revisión visual y sistema de diseño]]).
Decisión vigente (4-nov): dirección B (gris neutro, acento cian, fondo plano, radios 8/12/16), tabs segmentado deslizante, shimmer, botón sólido con borde, cards planas con borde, header barra plana full-width, movimiento actual. Memoria: `project_diseno_direccion_b_epica_26`.
Reglas: identificadores en inglés, cero comentarios, texto visible en castellano, colores solo por tokens, tests en inglés. Todo diseño nuevo pasa por `ux-advisor`; esta migración NO rediseña flujos (eso es Épica 28): solo reestiliza.

## 0. Supuestos y contrato con 26.A / 26.B (primitivos)

Esta spec arranca cuando 26.A (tokens) y 26.B (primitivos) estén mergeadas. Contrato que asumo (si difiere, ajustar solo la tabla 2):

| Elemento | Contrato asumido tras 26.A/26.B |
|---|---|
| `src/theme/tokens.css` | Sin `--bg1/2/3`, sin `--shimmer-hi` translúcido; `--surface` opaco; radios `--radius-control` (8), `--radius-container` (12), `--radius-dialog` (16). Un solo bloque oscuro (hoy duplicado en `tokens.css:60-86` y `:87-111`). |
| `components/GlassCard.jsx` | Mantiene nombre y props (`className`, `interactive`, `style`) pero queda plana: `rounded-container border border-border bg-surface`, sin blur ni sombra doble. NO se renombra (120 archivos lo importan). |
| `components/ui/button.jsx` | `variant="default"` = sólido con borde (botón c); `variant="gradient"` queda como alias deprecado igual a `default` hasta el paquete P12. |
| `components/ui/tabs.jsx` | `variant="segmented"` sin glow ni blur (ya es el estándar). |
| `components/ui/{dialog,select,popover,sheet,sonner}.jsx` | Sin `backdrop-blur`, fondo `bg-popover` opaco. |
| `components/{Sidebar,TopHeader,MobileMenu}.jsx`, `layouts/RoleShell.jsx` | Header barra plana full-width, sin `MeshBackground`. Si 26.B no los cubre, es el paquete P0 de abajo. |

Cuantificación del trabajo residual (grep real, 4-nov, `frontend/src`): 120 archivos con `GlassCard`, 76 con `variant="gradient"`, 487 ocurrencias `rounded-*`, 748 `text-[Npx]`, 17 archivos con `backdrop-blur` (GlassCard.jsx:11, ui/dialog, ui/select, ui/popover, ui/sheet, ui/sonner, MobileMenu, charts/CartesianChart y 9 de feature), 8 archivos con `MeshBackground` (RoleShell.jsx, Login.jsx, Registrarse.jsx, ForgotPassword.jsx, VerificacionEmail.jsx, NoAutorizado.jsx, CargaInicial.jsx, MeshBackground.jsx). Un solo snapshot en el repo (`routes/__snapshots__/routeTable.test.jsx.snap`, solo rutas: no se afecta).

Consecuencia de diseño: como `GlassCard`, `Button`, `Tabs`, `Dialog` cambian por dentro, la mayoría de las pantallas "se migran solas". El trabajo por pantalla es el residuo: (a) `rounded-*` y `text-[Npx]` sueltos, (b) `backdrop-blur`/sombras inline, (c) `variant="gradient"` explícito, (d) hover/translate de cards interactivas, (e) layouts propios con colores o fondos ad hoc, (f) revisión visual. Eso es lo que se reparte en paquetes.

## 1. Inventario de pantallas por rol

Rutas desde `features/*/routes.jsx`, nav desde `routes/roleConfig.js:1-33`. Líneas = LOC de .jsx sin tests de la carpeta (tamaño del paquete).

### Públicas / sin rol (identity, enrollment)
`/login` Login, `/registrarse` Registrarse, `/olvide-mi-contrasena` ForgotPassword, `/verificar-email` VerificacionEmail, `/no-autorizado` NoAutorizado, CargaInicial, `/catalogo`, `/catalogo/carreras/:id`, `/catalogo/cursos/:id`, `/…/inscribirme`, `/mis-solicitudes/:id` DetalleSolicitud, `/perfil` MiPerfil (compartida).

### Alumno (`/alumno/*`)
- Inicio `AlumnoInicio` (workspace), Mis cursos `AlumnoMisCursos`, Mis carreras `AlumnoMisCarreras`, `mis-carreras/materias/:id` `AlumnoMateriaDetalle` (usa backdrop-blur), Opciones (placeholder).
- Pagos (billing): `AlumnoPagos`, `AlumnoPagoEstado`, `AlumnoPagoDetalle` (curso/carrera), `AlumnoPagarSeleccion`, `AlumnoPagarTransferencia`, `AlumnoPagarOnline`, `MyCreditNotesPage`, `MyDiscountsTab/MyDiscountCard`.

### Docente (`/docente/*`)
Inicio (placeholder), `DocenteMisComisiones`, `DocenteComisionDetalle`, `AvisoWizard`, `AvisoEditar`, `DocenteTomarAsistencia` (usa backdrop-blur), `DocenteConfiguracionEvaluacion`.

### Preceptor (`/preceptor/*`)
`PreceptorOfertaAcademica`, `PreceptorDetalleCarrera`, `PreceptorDetalleCurso`, `PreceptorCalendario`, `PreceptorNuevoCiclo` (Alta de ciclo, wizard), `StaffSectionRoster`, `PreceptorMesaExamen`, `SolicitudesAsistencia` (compartida con administrativo), `PreceptorPeriodos`/`PreceptorPeriodoForm` (compartidas con administrativo y director), `PadronAlumnos`, `LegajoAlumno`, `NuevoAlumno`.

### Administrativo (`/administrativo/*`)
Gestión académica: `AdministrativoSubjects`, `AdministrativoSubjectWizard`, `CarreraWizard`, `CarreraDetalle`, `CarreraEditarDatos`, `CursoWizard`, `CursoDetalle`, `CursoEditarDatos` (+ `PanelAgregarMateria/Correlativas/Modulo`). Personal: `GestionPersonal`, `LegajoPersonal`. Alumnos: `PadronAlumnos`, `LegajoAlumno`, `NuevoAlumno`. Facturación (compartida con director): `AdministrativoFacturacion`, `AdministrativoCargarComprobante`, `CreateCreditNotePage`, `RequestRefundPage`, `GrantDiscountPage`, `DiscountsPage` y detalle/forma, `BillingRunsPage`, `MonthlyRunPage`, `ReminderSettingsPage`, `SimulatedMailsPage`, `AuthorizationInboxPage`/`AuthorizationRequestDetailPage` (aprobaciones), `FinancialDashboardPage` (financiero).

### Director (`/director/*`)
`DirectorAprobaciones` (workspace) y sus subbandejas: `DirectorAprobacionesExcepciones`, `DirectorExcepcionDetalle`, `DirectorAprobacionesEgresos`, `DirectorEgresoDetalle`, `DirectorAprobacionesConfigEvaluacion`, `AuthorizationInboxPage` (facturación); `DirectorSubjectReview`, `DirectorAniosLectivos`, `DirectorEsquemasEvaluacion`, `DirectorRevisarConfiguracion`; comparte con administrativo: personal, alumnos, facturación, descuentos, recordatorios, corridas, emisión mensual, financiero, períodos.

### Platform admin (`/platform_admin/*`)
`PrimerDirector` (platform), inicio redirige.

### Chrome transversal (todas las pantallas)
`layouts/RoleShell.jsx` (+ 6 layouts por rol), `components/{Sidebar,TopHeader,MobileMenu,Breadcrumb,ThemeToggle,InstitutionBrand,PageContainer,StatCard,StatusPill,EmptyState,Skeleton,Stepper,ProgressBar,Paginador,BannerCarousel}`, `components/table/*`, `components/charts/*`, `features/notifications/components/NotificationBell.jsx`.

Nota de compartición: casi todo el staff comparte páginas (billing: administrativo+director; períodos: tres roles; personal/alumnos: varios). Por eso los paquetes se cortan por carpeta/feature, no por rol, para no tocar el mismo archivo desde dos paquetes.

## 2. Receta común de migración (se referencia desde cada paquete)

Orden de aplicación en cada archivo de pantalla. Todo reemplazo es mecánico; lo que no cabe en la tabla se anota en el PR, no se improvisa.

| # | Hoy (grep) | Nuevo |
|---|---|---|
| R1 | `variant="gradient"` | `variant="default"` |
| R2 | `rounded-2xl` / `rounded-3xl` en cards, contenedores, filas | `rounded-container` |
| R3 | `rounded-lg` / `rounded-md` / `rounded-xl` en inputs, botones, controles | `rounded-control` |
| R4 | `rounded-full` | se conserva solo en `StatusPill`, `Badge`, avatar, chip; en otro lado `rounded-control` |
| R5 | `text-[10px]`/`[11px]` | `text-xs` |
| R6 | `text-[12px]`/`[13px]` | `text-sm` |
| R7 | `text-[14px]`-`[16px]` | `text-base` |
| R8 | `backdrop-blur-*`, `backdrop-saturate-*` | eliminar; fondo `bg-surface` o `bg-popover` |
| R9 | `style={{ boxShadow: ... }}` o `shadow-[...]` | eliminar (jerarquía por borde) |
| R10 | `hover:-translate-y-*`, `hover:scale-*` en cards | `hover:border-brand/40` |
| R11 | fila clickeable `rounded-2xl px-4 py-3 hover:bg-neutral-bg/60` | `rounded-control px-4 py-3 hover:bg-neutral-bg/60` |
| R12 | fondo propio (`bg-gradient-*`, `from-*`, `via-*`, `to-*`) | `bg-surface` / `bg-neutral-bg` |
| R13 | `<MeshBackground />` | eliminar import y uso |
| R14 | colores Tailwind literales o `oklch(...)` | token semántico (`text-ink`, `text-ink-soft`, `bg-neutral-bg`, `text-danger`...) |

Las clases `rounded-control`, `rounded-container`, `rounded-dialog` salen del `@theme inline` de `src/index.css` (confirmar los nombres reales publicados por 26.A antes de empezar; si difieren, reemplazar en esta tabla).

Regla de alcance: no cambiar lógica, textos, props, hooks, rutas ni estructura DOM salvo lo imprescindible para R1-R14. No tocar archivos de `src/components/` ni `src/components/ui/` fuera de P0 (evita conflictos entre paquetes paralelos); si una pantalla necesita un cambio ahí, se anota en "Pedido a P0" del PR.

### Componentes compartidos nuevos (solo si 26.B no los trajo)
Máximo tres, todos en P0, para evitar duplicación en pantallas:
1. `components/PageSection.jsx` — encabezado de sección dentro de una página (título `text-base font-semibold`, descripción `text-sm text-ink-soft`, acción a la derecha).
2. `components/MetricRow.jsx` — fila de KPI que reemplaza usos ad hoc de `StatCard` en grillas (hoy `StatCard.jsx:1-16`).
3. `components/FormSection.jsx` — agrupador de campos de formularios/wizards con borde y `rounded-container`.
Pregunta abierta Q3 recomienda NO crearlos hasta que dos paquetes los necesiten.

## 3. Verificación visual 390 / 1440, claro / oscuro (transversal)

Se define una vez (paquete P1) y se usa en todos los demás.

- Mecanismo: spec de Playwright `e2e/specs/visual/direction-b.spec.js` que, por cada ruta registrada en `e2e/specs/visual/routes.js`, hace login con el rol (`e2e/fixtures/accounts.js:3-13`, contraseña `PASSWORD`), fija el tema escribiendo `localStorage.tema` (clave real en `ThemeContext.jsx:6` y `dataset.theme` en `:17`) y captura `page.screenshot({ fullPage: true })` en 4 combinaciones: 390x844 claro, 390x844 oscuro, 1440x900 claro, 1440x900 oscuro. Salida: `e2e/visual-output/<paquete>/<ruta>-<ancho>-<tema>.png` (carpeta en `.gitignore`).
- Aserciones automáticas por captura (sin baseline de píxeles, ver Q4): sin scroll horizontal (`document.documentElement.scrollWidth <= clientWidth`), cero elementos con `backdrop-filter` distinto de `none`, `getComputedStyle(body).backgroundImage === 'none'`, y cero elementos con `border-radius` computado fuera del conjunto {0, 8px, 12px, 16px, 9999px}.
- Revisión humana/agente: el implementador abre las 4 capturas de cada ruta de su paquete y las adjunta al PR (rutas y carpeta en la descripción). Incumplimiento = no se pide merge.
- Datos: la suite usa el backend de pruebas del sistema (`SystemTestApplication`, `playwright.config.js:20-30`) y su semilla demo; rutas con id se resuelven vía API en `routes.js` con `BackendApi.as(request, role)`. Pantallas sin datos suficientes se registran con `skipReason` y se verifican a mano contra el entorno demo (rama `demo/seed-data`).

## 4. Orden y paralelismo

Orden por valor/uso (alumno y entrada son lo que ve todo el mundo; staff de facturación es lo más usado por el equipo; plataforma es marginal):
1. Cimientos: P0 (chrome + compat) y P1 (arnés + guardia).
2. Entrada y alumno: P2, P3, P4.
3. Docente: P5.
4. Staff por volumen de uso: P6, P7 (facturación), P8 (preceptor), P10 (personas), P9 (gestión académica), P11 (director).
5. Cierre: P12.

Archivos disjuntos garantizados entre paquetes (cada paquete lista sus carpetas): se pueden correr en paralelo sin conflicto de archivos. Restricción de máquina (memoria `feedback_concurrencia_maquina_29oct`): máximo 3 paquetes de front simultáneos (Vitest con 2 workers; los e2e visuales de a uno por vez).

| Ola | Paquetes | Depende de |
|---|---|---|
| A | P0, P1 (en paralelo; P1 no toca src salvo `package.json`) | 26.A y 26.B mergeadas |
| B | P2, P3, P5 | P0, P1 |
| C | P4, P6, P8 | P0, P1 (P4 no depende de P3; comparten solo `components/alumno`, que es de P4) |
| D | P7, P9, P10 | P0, P1 |
| E | P11 | P0; después de P6 (comparte `features/billing/authorization`) |
| F | P12 | todos |

Choques conocidos entre paquetes (resueltos por asignación): `features/billing/authorization` -> P6 (director lo usa desde P11, solo lectura); `features/evaluation/components` -> P11, pero `DocenteConfiguracionEvaluacion.jsx` (página) -> P5 (si P5 necesita cambiar un componente de evaluation/components, pedir a P11 y esperar); `PadronAlumnos`/`LegajoAlumno`/`NuevoAlumno` -> P10; `PreceptorPeriodos*` -> P8; `SolicitudesAsistencia` y `DocenteTomarAsistencia` -> P5 solo la segunda, la primera P8.

Coordinación con Épica 28: "cada pantalla se toca una sola vez". Si una pantalla tiene un hallazgo de 28 pendiente de lógica, no se bloquea la migración (solo estilos). Si la pantalla se va a rediseñar con mockup nuevo, el mockup ya sale en dirección B y se omite de este paquete (anotar en PR). Ver Q2.

---

## Paquete P0 — Cimientos del chrome y compat de primitivos

**1. Objetivo y terminado.**
- Dejar en dirección B todo lo transversal: RoleShell, Sidebar, TopHeader, MobileMenu, GlassCard, StatCard, PageContainer, StatusPill, EmptyState, Skeleton, Stepper, tablas y charts; eliminar `MeshBackground`.
- Terminado: `grep -rn "MeshBackground\|backdrop-blur" src/components src/layouts` = 0 y un login con cualquier rol muestra header plano, sidebar con borde, fondo `bg-background` en 390 y 1440, claro y oscuro.
- `Button variant="gradient"` sigue funcionando (alias) para no romper paquetes en curso.

**2. Prerrequisitos.** 26.A (tokens) y 26.B (Button/Input/Select/Card/Badge/Dialog/Tabs/Table). Si 26.B ya hizo parte de esto, saltear los pasos correspondientes y dejar constancia en el PR.

**3. Checklist.**
1. `frontend/src/components/GlassCard.jsx` — modificar. Reemplazar el cuerpo por:
```jsx
import { cn } from '@/lib/utils';

export function GlassCard({ className, interactive = false, ...props }) {
  return (
    <div
      className={cn(
        'rounded-container border border-border bg-surface',
        interactive &&
          'cursor-pointer transition-colors duration-200 ease-out hover:border-brand/40',
        className,
      )}
      {...props}
    />
  );
}
```
(se elimina la prop `style`; antes de borrarla ejecutar `grep -rn "GlassCard[^>]*style=" src` y migrar las ocurrencias a `className`).
2. `frontend/src/layouts/RoleShell.jsx` — modificar. Quitar `import { MeshBackground }` (línea 4) y `<MeshBackground />`; contenedor raíz pasa de `flex h-screen flex-col gap-5 overflow-hidden p-5 lg:flex-row` a `flex h-screen flex-col overflow-hidden bg-background lg:flex-row`; columna de contenido sin `gap-5`; `<main>` con `px-4 py-6 lg:px-8`. Mantener `useOutlet`, `AnimatePresence mode="popLayout"` y la animación de opacidad de 0.15 s sin cambios.
3. `frontend/src/components/Sidebar.jsx` y `TopHeader.jsx` — modificar: sidebar `border-r border-border bg-surface` de alto completo, sin `rounded-*` ni margen exterior; TopHeader barra plana `h-14 border-b border-border bg-surface` de ancho completo; ítem activo `bg-accent-soft text-brand rounded-control`.
4. `frontend/src/components/MobileMenu.jsx` — modificar: quitar `backdrop-blur`, panel `bg-surface` opaco.
5. `frontend/src/components/MeshBackground.jsx` — NO borrar todavía (las pantallas públicas lo importan hasta P2); marcarlo sin uso en el PR de P2. Se borra en P12.
6. `frontend/src/components/{StatCard,PageContainer,StatusPill,EmptyState,Skeleton,Stepper,ProgressBar,Paginador,BannerCarousel,Breadcrumb,ThemeToggle,InstitutionBrand}.jsx` y `components/table/*`, `components/ui/*` restantes y `components/charts/CartesianChart.jsx` — modificar aplicando receta R1-R14.
7. `frontend/src/components/StatCard.jsx` — cambiar etiqueta `text-[11px] font-bold uppercase tracking-wide` a `text-xs font-medium uppercase tracking-wide text-ink-faint`.
8. `frontend/src/components/PageContainer.jsx` — título `font-heading text-2xl font-bold` a `text-2xl font-semibold`.
9. `frontend/src/features/notifications/components/NotificationBell.jsx` — aplicar receta (usa backdrop-blur).
10. `frontend/src/layouts/{Alumno,Docente,Preceptor,Administrativo,Director,Platform,Publico,Autoservicio}Layout.jsx` — revisar; solo se toca si importan `MeshBackground` o fondos propios (grep).

**4. Tests.**
- `GlassCard.test.jsx` (nuevo en `src/components/`): `rendersFlatSurfaceWithoutBlurClasses` (render, assert que `className` contiene `border-border` y no contiene `backdrop-blur`); `interactiveAddsHoverBorderOnly` (assert contiene `hover:border-brand/40` y no `hover:-translate-y`).
- Actualizar `AdministrativoLayout.test.jsx` y `DirectorLayout.test.jsx` solo si aserciones dependen de clases removidas (correr y corregir).

**5. Comandos.**
`cd frontend && npm run lint && npm run test && npm run build`; `grep -rn "MeshBackground\|backdrop-blur" src/components src/layouts`; luego visual P1 con `--grep "@p0"`.

**6. Archivos que toca.** `frontend/src/components/**`, `frontend/src/layouts/**`, `frontend/src/features/notifications/components/NotificationBell.jsx`.

**7. Trampas.** `RoleShell` fija `h-screen overflow-hidden`: sidebar y `<main>` scrollean por separado, no romper (feedback explícito). `AnimatePresence popLayout` sin translate (evita flash). `Dialog` usa `--dialog-bg` porque `bg-popover` era translúcido: tras 26.A volver a `bg-popover` y borrar `--dialog-bg`. Los charts toman colores de `components/charts/chartTheme.js`: verificar que no hardcodeen alpha del vidrio. `GlassCard` con `style=` en uso: grep antes de quitar la prop.

---

## Paquete P1 — Arnés de verificación visual y guardia de migración

**1. Objetivo y terminado.**
- Crear (a) el spec Playwright de capturas 390/1440 claro/oscuro con aserciones automáticas y (b) un script guardia que cuenta restos de Vidrio Líquido por carpeta.
- Terminado: `node scripts/check-direction-b.mjs src/components` imprime el conteo por regla y sale con código 1 si hay restos; `npx playwright test specs/visual --grep @p0` genera 4 capturas por ruta del paquete.
- No cambia nada visible del producto.

**2. Prerrequisitos.** Ninguno de código (puede ir en paralelo con P0). Requiere backend de pruebas operativo (`./mvnw` offline).

**3. Checklist.**
1. `frontend/scripts/check-direction-b.mjs` — crear:
```js
import { readdirSync, readFileSync, statSync } from 'node:fs';
import { join } from 'node:path';

const RULES = [
  { id: 'gradientButton', pattern: /variant="gradient"/g },
  { id: 'backdropBlur', pattern: /backdrop-(blur|saturate)/g },
  { id: 'meshBackground', pattern: /MeshBackground/g },
  { id: 'pixelText', pattern: /text-\[[0-9.]+px\]/g },
  { id: 'legacyRounded', pattern: /rounded-(2xl|3xl|xl|lg|md)\b/g },
  { id: 'inlineShadow', pattern: /boxShadow|shadow-\[/g },
  { id: 'cardLift', pattern: /hover:-translate-y/g },
  { id: 'gradientBackground', pattern: /\b(bg-gradient-|from-|via-|to-)[a-z0-9\[\]/-]+/g },
];

function walk(dir) {
  return readdirSync(dir).flatMap((name) => {
    const path = join(dir, name);
    if (statSync(path).isDirectory()) return walk(path);
    return /\.(jsx|js)$/.test(name) && !/\.test\./.test(name) ? [path] : [];
  });
}

const targets = process.argv.slice(2);
const totals = Object.fromEntries(RULES.map((rule) => [rule.id, 0]));
for (const file of targets.flatMap(walk)) {
  const source = readFileSync(file, 'utf8');
  for (const rule of RULES) {
    const hits = source.match(rule.pattern)?.length ?? 0;
    if (hits > 0) {
      totals[rule.id] += hits;
      console.log(`${file}\t${rule.id}\t${hits}`);
    }
  }
}
console.table(totals);
process.exit(Object.values(totals).some((count) => count > 0) ? 1 : 0);
```
2. `frontend/package.json` — modificar: agregar script `"check:direction-b": "node scripts/check-direction-b.mjs"`.
3. `e2e/specs/visual/routes.js` — crear: exporta `VISUAL_ROUTES` como arreglo de `{ packageId, role, path, skipReason? }` con las rutas de cada paquete (secciones 1 y paquetes P2-P11; las rutas con `:id` se resuelven con una función `resolve(request)` que usa `BackendApi.as`). Esqueleto:
```js
export const VISUAL_ROUTES = [
  { packageId: 'p0', role: 'alumno', path: '/alumno/inicio' },
  { packageId: 'p0', role: 'administrativo', path: '/administrativo/facturacion' },
  { packageId: 'p2', role: null, path: '/login' },
];
```
4. `e2e/specs/visual/direction-b.spec.js` — crear:
```js
import { test, expect } from '@playwright/test';
import { ROLES } from '../../fixtures/accounts.js';
import { LoginPage } from '../../pages/LoginPage.js';
import { VISUAL_ROUTES } from './routes.js';

const VIEWPORTS = [
  { name: '390', width: 390, height: 844 },
  { name: '1440', width: 1440, height: 900 },
];
const THEMES = ['light', 'dark'];
const ALLOWED_RADII = new Set(['0px', '8px', '12px', '16px']);

async function setTheme(page, theme) {
  await page.addInitScript((value) => localStorage.setItem('tema', value), theme);
}

async function assertDirectionB(page) {
  const report = await page.evaluate((allowed) => {
    const offenders = { blur: 0, radius: 0 };
    for (const el of document.querySelectorAll('body *')) {
      const style = getComputedStyle(el);
      if (style.backdropFilter && style.backdropFilter !== 'none') offenders.blur += 1;
      const radius = style.borderTopLeftRadius;
      if (!allowed.includes(radius) && parseFloat(radius) < 9000) offenders.radius += 1;
    }
    return {
      ...offenders,
      overflow: document.documentElement.scrollWidth > document.documentElement.clientWidth,
      backgroundImage: getComputedStyle(document.body).backgroundImage,
    };
  }, [...ALLOWED_RADII]);
  expect(report.blur).toBe(0);
  expect(report.overflow).toBe(false);
  expect(report.backgroundImage).toBe('none');
  return report;
}

for (const route of VISUAL_ROUTES.filter((item) => !item.skipReason)) {
  for (const viewport of VIEWPORTS) {
    for (const theme of THEMES) {
      test(`@${route.packageId} directionBRenders ${route.path} ${viewport.name} ${theme}`, async ({ page }) => {
        await page.setViewportSize({ width: viewport.width, height: viewport.height });
        await setTheme(page, theme);
        const loginPage = new LoginPage(page);
        if (route.role) {
          await loginPage.open();
          await loginPage.signInAs(route.role);
          await expect(page).toHaveURL(new RegExp(`${ROLES[route.role].home}$`));
        }
        await page.goto(route.path);
        await page.waitForLoadState('networkidle');
        await assertDirectionB(page);
        await page.screenshot({
          path: `visual-output/${route.packageId}/${route.path.replaceAll('/', '_')}-${viewport.name}-${theme}.png`,
          fullPage: true,
        });
      });
    }
  }
}
```
(el radio fuera de conjunto se reporta pero no falla en P1; se endurece a `expect(report.radius).toBe(0)` en P12.)
5. `e2e/.gitignore` — modificar/crear: agregar `visual-output/`.
6. `e2e/package.json` — modificar: script `"test:visual": "playwright test specs/visual"`.

**4. Tests.** El propio spec es el test. Nombre: `directionBRenders <ruta> <ancho> <tema>`. Arrange: tema en localStorage y viewport; act: login y navegar; assert: sin blur, sin scroll horizontal, sin imagen de fondo. Prueba unitaria de la guardia: `frontend/scripts/check-direction-b.test.mjs`? No, ver Q5; se valida manual: crear archivo temporal con `variant="gradient"` y verificar salida 1.

**5. Comandos.** `cd frontend && node scripts/check-direction-b.mjs src/components; echo $?`; `cd e2e && npx playwright test specs/visual --grep @p0`.

**6. Archivos que toca.** `frontend/scripts/check-direction-b.mjs`, `frontend/package.json`, `e2e/specs/visual/{routes.js,direction-b.spec.js}`, `e2e/package.json`, `e2e/.gitignore`.

**7. Trampas.** `playwright.config.js:13` tiene `testIgnore: '**/demo/**'` y `workers: 2`; el spec visual corre dentro del config base (usa `SystemTestApplication`). `ThemeContext` lee `localStorage.tema` y `data-theme`; hay que inyectar antes de cargar (por eso `addInitScript`). `networkidle` falla con polling/SSE si lo hubiera (campana de notificaciones): si ocurre, esperar `getByRole('main')` visible. La config corre `npm run build` antes del preview (`playwright.config.js` webServer 2): ~1-2 min.

---

## Paquete P2 — Entrada y pantallas públicas

**1. Objetivo y terminado.**
- Login, Registrarse, ForgotPassword, VerificacionEmail, NoAutorizado, CargaInicial en dirección B sin `MeshBackground`.
- Terminado: `node scripts/check-direction-b.mjs src/features/identity/pages src/features/identity/components src/features/identity/steps src/pages/NoAutorizado.jsx src/pages/CargaInicial.jsx` = 0 (sin `MeshBackground`) y capturas de las 6 rutas OK.

**2. Prerrequisitos.** P0, P1.

**3. Checklist.**
1. `frontend/src/features/identity/pages/Login.jsx` — modificar: quitar `MeshBackground`; contenedor `min-h-screen bg-background grid place-items-center px-4`; card central `GlassCard` plana (`max-w-sm`). Respetar R1-R14.
2. Ídem `Registrarse.jsx`, `ForgotPassword.jsx`, `VerificacionEmail.jsx`.
3. `frontend/src/pages/NoAutorizado.jsx`, `frontend/src/pages/CargaInicial.jsx` — ídem.
4. `frontend/src/features/identity/components/*` y `frontend/src/features/identity/steps/*` — aplicar receta (stepper de registro).
5. `frontend/src/features/identity/pages/MiPerfil.jsx` y sus tabs (`identity/pages/tabs/*` si son del perfil) — aplicar receta.
6. `e2e/specs/visual/routes.js` — agregar rutas `p2`: `/login`, `/registrarse`, `/olvide-mi-contrasena`, `/verificar-email`, `/no-autorizado`, `/perfil` (role alumno).

**4. Tests.** Correr los existentes de identity; agregar `loginScreenHasNoMeshBackground` en `Login.test.jsx` si existe (render y assert que no hay `[data-slot="mesh-background"]`; ajustar al selector real de `MeshBackground.jsx`).

**5. Comandos.** `cd frontend && npm run lint && npm run test -- identity && npm run build`; `cd ../e2e && npx playwright test specs/visual --grep @p2`.

**6. Archivos que toca.** `frontend/src/features/identity/{pages,components,steps}/**` (excepto Gestión de personal, Legajo*, Padron, NuevoAlumno -> P10), `frontend/src/pages/{NoAutorizado,CargaInicial}.jsx`.

**7. Trampas.** Estas pantallas usan `PublicLayout`, no `RoleShell`: el fondo lo da el layout, no `RoleShell`. Login tiene mockup móvil aparte (`Login (mobile).md`): verificar 390. Los campos de contraseña usan `ui/password-input.jsx` (de P0). `NoAutorizado` lo cubre `specs/smoke/role-access.spec.js` por texto "No autorizado": no cambiar el texto.

---

## Paquete P3 — Alumno: workspace, cursos, carreras y catálogo

**1. Objetivo y terminado.**
- AlumnoInicio, AlumnoMisCursos, AlumnoMisCarreras, AlumnoMateriaDetalle, Catálogo y detalle, wizards de inscripción, DetalleSolicitud migrados.
- Terminado: guardia en 0 sobre las rutas listadas, capturas OK en 390/1440 claro/oscuro.

**2. Prerrequisitos.** P0, P1.

**3. Checklist.**
1. `frontend/src/features/workspace/pages/AlumnoInicio.jsx`, `AlumnoMisCarreras.jsx`, `AlumnoMateriaDetalle.jsx` (backdrop-blur) — modificar con receta. `BannerCarousel` es de P0.
2. `frontend/src/features/workspace/components/*` — modificar con receta.
3. `frontend/src/features/enrollment/pages/{AlumnoMisCursos,Catalogo,DetalleCarrera,DetalleCurso,DetalleSolicitud,InscripcionCarrera,InscripcionCurso}.jsx` — receta.
4. `frontend/src/features/enrollment/components/*` (incluye `InscripcionWizard.jsx` con backdrop-blur) — receta.
5. NO tocar `DirectorAprobacionesExcepciones.jsx`, `DirectorExcepcionDetalle.jsx` (P11).
6. `e2e/specs/visual/routes.js` — agregar `p3`: `/alumno/inicio`, `/alumno/mis-cursos`, `/alumno/mis-carreras`, `/alumno/mis-carreras/materias/:id`, `/catalogo`, `/catalogo/carreras/:id`, `/catalogo/cursos/:id`, `/catalogo/carreras/:id/inscribirme`, `/mis-solicitudes/:id`.

**4. Tests.** Existentes de workspace y enrollment deben pasar. Si algún test assert-ea clases removidas (`grep -rn "rounded-\|backdrop" src/features/workspace src/features/enrollment --include=*.test.jsx`), reemplazar por assert de rol/texto: nombre `<componente>RendersWithoutLegacyClasses` solo si no existe equivalente.

**5. Comandos.** `cd frontend && npm run lint && npm run test -- workspace enrollment && npm run build`; `cd ../e2e && npx playwright test specs/visual --grep @p3`; smoke relacionado: `npx playwright test specs/flows --grep enrollment` si aplica.

**6. Archivos que toca.** `frontend/src/features/workspace/{pages/Alumno*.jsx,components/**}`, `frontend/src/features/enrollment/{pages,components}/**` (menos 2 de director), `e2e/specs/visual/routes.js`.

**7. Trampas.** `workspace/components` puede compartirse con `DocenteMisComisiones` (P5) y `DirectorAprobaciones` (P11): antes de editar un componente, `grep -rn "<Nombre" src` y si lo usan otros paquetes, solo cambiar lo que sea neutro (R-clases) para evitar conflicto de merge, y avisar. Catálogo es público y alumno: probar con y sin sesión. Page objects de e2e (`e2e/pages/Student*Page.js`) usan roles/texto, no clases: verificar con `grep -n "locator(" e2e/pages`.

---

## Paquete P4 — Alumno: pagos y cuenta corriente

**1. Objetivo y terminado.**
- Pantallas de pago del alumno y componentes de billing del alumno migrados (AlumnoPagos, Estado, Detalle, Selección, Transferencia, Online, notas de crédito, descuentos propios).
- Terminado: guardia en 0 sobre las carpetas listadas; montos sin `font-mono` (estándar existente); capturas OK.

**2. Prerrequisitos.** P0, P1.

**3. Checklist.**
1. `frontend/src/pages/{AlumnoPagos,AlumnoPagoEstado,AlumnoPagoDetalle,AlumnoPagarSeleccion,AlumnoPagarTransferencia,AlumnoPagarOnline}.jsx` — receta.
2. `frontend/src/components/alumno/*`, `frontend/src/components/billing/*`, `frontend/src/components/catalogo/BankAccountDetails.jsx` — receta. (Excepción a la regla "no tocar src/components fuera de P0": estas carpetas son de billing/alumno y se asignan a P4; P0 no las toca.)
3. `frontend/src/features/billing/credit-notes/MyCreditNotesPage.jsx` y `StudentCreditNotesSection.jsx` — receta.
4. `frontend/src/features/billing/discounts/{MyDiscountsTab,MyDiscountCard,StudentDiscountDetail,StudentDiscountsSection}.jsx` — receta.
5. `frontend/src/features/billing/components/AdmissionInvoicePendingCard.jsx` — receta.
6. `e2e/specs/visual/routes.js` — agregar `p4`: `/alumno/pagos`, `/alumno/pagos/estado`, `/alumno/pagos/notas-de-credito`, `/alumno/pagos/curso/:enrollmentId`, `/alumno/pagos/:invoiceId/seleccion`, `/alumno/pagos/:invoiceId/transferencia`, `/alumno/pagos/:invoiceId/online`.

**4. Tests.** Suite de `AlumnoPago*.test.jsx`, `InvoiceDetail.test.jsx`, `InvoiceAmountCell.test.jsx` debe seguir verde sin cambios de aserción; si alguna falla por clase, corregirla a rol/texto.

**5. Comandos.** `cd frontend && npm run lint && npm run test -- AlumnoPag InvoiceDetail InvoiceAmountCell && npm run build`; `cd ../e2e && npx playwright test specs/visual --grep @p4 && npx playwright test specs/flows --grep -i "transfer"`.

**6. Archivos que toca.** `frontend/src/pages/Alumno*.jsx`, `frontend/src/components/{alumno,billing,catalogo}/**`, `frontend/src/features/billing/{components,credit-notes,discounts}` (solo archivos listados).

**7. Trampas.** `components/billing/*` también lo consume el staff (`AdministrativoCargarComprobante`, P6): cambios solo de clases, sin tocar props. El flujo de pago está cubierto por e2e `StudentTransferPage.js`: no cambiar textos ni roles accesibles. Regla de billing: no cambiar lógica de montos (Money/Percentage, decisiones D-xxx); aquí es solo estilo.

---

## Paquete P5 — Docente

**1. Objetivo y terminado.**
- DocenteMisComisiones, DocenteComisionDetalle, AvisoWizard, AvisoEditar, DocenteTomarAsistencia, DocenteConfiguracionEvaluacion migrados.
- Terminado: guardia en 0 sobre esos archivos y sus componentes de `announcements` y `attendance`; capturas OK.

**2. Prerrequisitos.** P0, P1.

**3. Checklist.**
1. `frontend/src/features/workspace/pages/DocenteMisComisiones.jsx` — receta.
2. `frontend/src/features/announcements/{pages,components}/**` — receta.
3. `frontend/src/features/attendance/pages/DocenteTomarAsistencia.jsx` (backdrop-blur) y `frontend/src/features/attendance/components/SeccionAsistencia.jsx` (backdrop-blur) — receta; la barra pegajosa de acciones pasa de blur a `bg-surface border-t`.
4. `frontend/src/features/evaluation/pages/DocenteConfiguracionEvaluacion.jsx` — receta (solo la página).
5. `e2e/specs/visual/routes.js` — agregar `p5`: `/docente/mis-comisiones`, `/docente/mis-comisiones/:sectionId`, `/docente/mis-comisiones/:sectionId/avisos/nuevo`, `/docente/tomar-asistencia`.

**4. Tests.** `announcements`, `attendance` y `evaluation` existentes verdes. Si se toca `SeccionAsistencia`, correr `e2e/specs/flows` de asistencia (`StudentAttendancePage.js` y justificaciones).

**5. Comandos.** `cd frontend && npm run lint && npm run test -- announcements attendance evaluation && npm run build`; `cd ../e2e && npx playwright test specs/visual --grep @p5`.

**6. Archivos que toca.** `frontend/src/features/announcements/**`, `frontend/src/features/attendance/{pages/DocenteTomarAsistencia,components/**}`, `frontend/src/features/workspace/pages/DocenteMisComisiones.jsx`, `frontend/src/features/evaluation/pages/DocenteConfiguracionEvaluacion.jsx`.

**7. Trampas.** `attendance/pages/SolicitudesAsistencia.jsx` NO va acá (P8). `attendance/components` puede usarse desde `SolicitudesAsistencia`: grep antes. Tomar asistencia es uso móvil intensivo: validar objetivos táctiles >= 40 px en 390.

---

## Paquete P6 — Staff: facturación operativa (cobros, comprobantes, notas de crédito, reembolsos, aprobaciones)

**1. Objetivo y terminado.**
- Migrar `AdministrativoFacturacion`, `AdministrativoCargarComprobante`, creditNotes (staff), reembolsos, contracargos/reversos, bandeja de autorizaciones.
- Terminado: guardia en 0 sobre las carpetas listadas; capturas OK para administrativo y director.

**2. Prerrequisitos.** P0, P1, P4 mergeado (comparte `components/billing`, ya migrado; sin él habría conflicto).

**3. Checklist.**
1. `frontend/src/pages/{AdministrativoFacturacion,AdministrativoCargarComprobante}.jsx` — receta.
2. `frontend/src/features/billing/authorization/**` — receta.
3. `frontend/src/features/billing/credit-notes/**` (menos `MyCreditNotesPage` y `StudentCreditNotesSection` de P4) — receta.
4. `frontend/src/features/billing/{refunds,payment-reversals}/**` — receta (`PaymentActionsMenu.jsx` tiene backdrop-blur).
5. `frontend/src/features/billing/components/CashPaymentDialog.jsx` — receta.
6. `e2e/specs/visual/routes.js` — agregar `p6`: `/administrativo/facturacion`, `/administrativo/aprobaciones`, `/administrativo/aprobaciones/:id`, `/director/aprobaciones/facturacion`, `/administrativo/facturacion/cuotas/:invoiceId/nota-de-credito`, `/administrativo/alumnos/:id/reembolsos/nuevo`.

**4. Tests.** Suites de `AdministrativoFacturacion.test.jsx`, `AdministrativoCargarComprobante.test.jsx` y tests de authorization/credit-notes/refunds verdes. Agregar `billingStaffPagesKeepAccessibleNames` solo si se cambia un componente de marcado.

**5. Comandos.** `cd frontend && npm run lint && npm run test -- billing Administrativo && npm run build`; `cd ../e2e && npx playwright test specs/visual --grep @p6 && npx playwright test specs/flows --grep -i "billing|factur"`.

**6. Archivos que toca.** `frontend/src/pages/Administrativo*.jsx`, `frontend/src/features/billing/{authorization,credit-notes,refunds,payment-reversals,components/CashPaymentDialog.jsx}`.

**7. Trampas.** `e2e/pages/AdministrativeBillingPage.js` depende de textos/roles. Los tests de acceso `billingAccess.test.jsx` y `financialAccess.test.jsx` (routes) no dependen de estilo. Billing no se revisa para estilos (memoria `feedback_sin_revision_prs_ci` aplica a CI, no a billing; PR de plata/contrato se revisa): este paquete solo toca clases, declararlo en el PR para acelerar la revisión.

---

## Paquete P7 — Staff: descuentos, corridas, emisión mensual, recordatorios y dashboard financiero

**1. Objetivo y terminado.**
- `DiscountsPage` y formularios/detalles, `BillingRunsPage`, `MonthlyRunPage`, `ReminderSettingsPage`, `SimulatedMailsPage`, `FinancialDashboardPage` y charts.
- Terminado: guardia en 0 sobre `features/billing/{discounts,runs,monthly-run,reminders,dashboard}` (menos archivos de P4); charts sin blur ni sombra.

**2. Prerrequisitos.** P0, P1.

**3. Checklist.**
1. `frontend/src/features/billing/discounts/**` (menos 4 archivos de P4) — receta.
2. `frontend/src/features/billing/{runs,monthly-run,reminders}/**` — receta (`MonthlyRunItemsTable.jsx` con backdrop-blur: tabla con cabecera `bg-surface` sticky opaca).
3. `frontend/src/features/billing/dashboard/**` — receta; `KpiBlocks.jsx` y `MetricPanel.jsx` usar `StatCard` plana.
4. `frontend/src/components/charts/{ChartFrame,ChartDataTable,InfoTip,StackedAreaChart,StackedBarChart,TrendBarChart,TrendLineChart,ComposedTrendChart,chartTheme}.js(x)` — si P0 no los cubrió: tooltips opacos, sin sombras, paleta por tokens.
5. `frontend/src/components/MonthPicker.jsx` — receta si no lo hizo P0.
6. `e2e/specs/visual/routes.js` — agregar `p7`: `/administrativo/descuentos`, `/administrativo/descuentos/:id`, `/administrativo/descuentos/nuevo`, `/administrativo/corridas-de-facturacion`, `/administrativo/emision-mensual`, `/administrativo/recordatorios-de-pago`, `/administrativo/recordatorios-de-pago/mails-simulados`, `/administrativo/financiero`, `/director/financiero`.

**4. Tests.** `charts.test.jsx`, `chartsProps.test.jsx`, `chartsRender.test.jsx`, `MonthPicker.test.jsx` verdes; nuevos solo si se cambia API de un componente.

**5. Comandos.** `cd frontend && npm run lint && npm run test -- billing charts MonthPicker && npm run build`; `cd ../e2e && npx playwright test specs/visual --grep @p7`.

**6. Archivos que toca.** `frontend/src/features/billing/{discounts,runs,monthly-run,reminders,dashboard}/**`, `frontend/src/components/charts/**`, `frontend/src/components/MonthPicker.jsx`.

**7. Trampas.** Todos los gráficos son Recharts con "Ver como tabla" (memoria `feedback_graficos_tanstack`): conservar. `CartesianChart.jsx` tiene backdrop-blur. Colores de series: tokens, nunca literales (modo oscuro). Dashboard director y administrativo comparten componentes: capturar ambos roles.

---

## Paquete P8 — Preceptor: oferta académica, períodos, mesas y asistencia

**1. Objetivo y terminado.**
- Oferta (bandeja de ciclos, detalle de carrera/curso, calendario, nuevo ciclo), períodos, mesa de examen, roster de comisión y solicitudes de asistencia.
- Terminado: guardia en 0 sobre los archivos listados; capturas OK.

**2. Prerrequisitos.** P0, P1.

**3. Checklist.**
1. `frontend/src/features/academic-structure/pages/{PreceptorOfertaAcademica,PreceptorDetalleCarrera,PreceptorDetalleCurso,PreceptorCalendario,PreceptorNuevoCiclo,PreceptorPeriodos,PreceptorPeriodoForm}.jsx` — receta.
2. `frontend/src/features/academic-structure/components/*` usados por esas páginas (incluye `TermRowMenu.jsx` con backdrop-blur) — receta. Antes: `grep -rln` para ver cuáles usa P9 también; los compartidos los hace P8 (P9 espera o los omite).
3. `frontend/src/features/evaluation/pages/PreceptorMesaExamen.jsx` — receta.
4. `frontend/src/features/workspace/pages/StaffSectionRoster.jsx` — receta.
5. `frontend/src/features/attendance/pages/SolicitudesAsistencia.jsx` — receta.
6. `e2e/specs/visual/routes.js` — agregar `p8`: `/preceptor/oferta-academica`, `/preceptor/oferta-academica/carreras/:programaId`, `/preceptor/oferta-academica/cursos/:cursoId`, `/preceptor/oferta-academica/calendario`, `/preceptor/oferta-academica/nuevo-ciclo`, `/preceptor/periodos`, `/preceptor/periodos/nuevo`, `/preceptor/mesas-de-examen`, `/preceptor/solicitudes-de-asistencia`.

**4. Tests.** Existentes de academic-structure, attendance y evaluation verdes; `AttendanceRequestsPage.js` (e2e) por roles.

**5. Comandos.** `cd frontend && npm run lint && npm run test -- academic-structure attendance evaluation && npm run build`; `cd ../e2e && npx playwright test specs/visual --grep @p8`.

**6. Archivos que toca.** `frontend/src/features/academic-structure/{pages (7 listadas),components (compartidos)}`, `evaluation/pages/PreceptorMesaExamen.jsx`, `workspace/pages/StaffSectionRoster.jsx`, `attendance/pages/SolicitudesAsistencia.jsx`.

**6b. Disyunta con P9.** P9 no edita ningún archivo de esta lista.

**7. Trampas.** `PreceptorPeriodos*` también lo usan administrativo y director: capturar los tres roles. El wizard de Alta de ciclo usa `Stepper` (P0). El calendario es vista secundaria con su propio layout de grilla: validar contraste en oscuro.

---

## Paquete P9 — Administrativo: gestión académica (materias, carreras, cursos)

**1. Objetivo y terminado.**
- AdministrativoSubjects, wizard de materia, CarreraWizard/Detalle/Editar, CursoWizard/Detalle/Editar y paneles migrados.
- Terminado: guardia en 0 sobre los archivos listados; capturas OK.

**2. Prerrequisitos.** P0, P1, P8 mergeado (por componentes compartidos de `academic-structure/components`).

**3. Checklist.**
1. `frontend/src/features/academic-structure/pages/{AdministrativoSubjects,AdministrativoSubjectWizard,CarreraWizard,CarreraDetalle,CarreraEditarDatos,CursoWizard,CursoDetalle,CursoEditarDatos,PanelAgregarMateria,PanelCorrelativas,PanelModulo}.jsx` — receta.
2. `frontend/src/features/academic-structure/{components,hooks,lib}` restantes — receta solo en `components`.
3. `e2e/specs/visual/routes.js` — agregar `p9`: `/administrativo/gestion-academica`, `/administrativo/gestion-academica/nueva`, `/administrativo/gestion-academica/carreras/nueva`, `/administrativo/gestion-academica/carreras/:id`, `/administrativo/gestion-academica/carreras/:id/editar`, `/administrativo/gestion-academica/cursos/nueva`, `/administrativo/gestion-academica/cursos/:id`.

**4. Tests.** Tests de `academic-structure` verdes; los wizards tienen tests de pasos: no deben cambiar de aserción.

**5. Comandos.** `cd frontend && npm run lint && npm run test -- academic-structure && npm run build`; `cd ../e2e && npx playwright test specs/visual --grep @p9`.

**6. Archivos que toca.** `frontend/src/features/academic-structure/{pages (11 listadas),components}`.

**7. Trampas.** Es la carpeta más grande (6635 LOC en 33 archivos): si el PR supera los 100k tokens, dividir en P9a (materias y paneles) y P9b (carreras y cursos). Los paneles son `Sheet`/drawer (P0 ya sin blur).

---

## Paquete P10 — Personas: padrón, legajos, personal, alta de alumno

**1. Objetivo y terminado.**
- PadronAlumnos, LegajoAlumno (con tabs), NuevoAlumno, GestionPersonal, LegajoPersonal migrados.
- Terminado: guardia en 0 sobre `features/identity/pages/{PadronAlumnos,LegajoAlumno,NuevoAlumno,GestionPersonal,LegajoPersonal}.jsx`, `identity/pages/tabs/**`.

**2. Prerrequisitos.** P0, P1, P2 mergeado (comparte `features/identity/components`).

**3. Checklist.**
1. `frontend/src/features/identity/pages/{PadronAlumnos,LegajoAlumno,NuevoAlumno,GestionPersonal,LegajoPersonal}.jsx` — receta.
2. `frontend/src/features/identity/pages/tabs/**` — receta.
3. `frontend/src/features/identity/components/*` restantes no tocados por P2 — receta.
4. `e2e/specs/visual/routes.js` — agregar `p10`: `/administrativo/alumnos`, `/administrativo/alumnos/:id`, `/administrativo/alumnos/nuevo`, `/administrativo/personal`, `/administrativo/personal/:id`, `/preceptor/alumnos`, `/director/alumnos`, `/director/personal`.

**4. Tests.** Existentes de identity verdes. Filas clickeables: assert por rol `row` y link, no por clase.

**5. Comandos.** `cd frontend && npm run lint && npm run test -- identity && npm run build`; `cd ../e2e && npx playwright test specs/visual --grep @p10`.

**6. Archivos que toca.** `frontend/src/features/identity/pages/{lista de 5 + tabs}`, `frontend/src/features/identity/components` (residual).

**7. Trampas.** Tablas con `DataTable` + `ColumnFilter` (TanStack v8, filtros tipo Excel): son de P0; no reimplementar. Filas: patrón R11. Legajo del alumno es la pantalla más densa en 390: revisar tabs con overflow (TabsList scroll en `ui/tabs.jsx`).

---

## Paquete P11 — Director: aprobaciones, esquemas, años lectivos, egresos

**1. Objetivo y terminado.**
- `DirectorAprobaciones` y subbandejas, excepciones, egresos, configuración de evaluación, esquemas, revisión de materias, años lectivos.
- Terminado: guardia en 0 sobre archivos listados; capturas OK en rol director.

**2. Prerrequisitos.** P0, P1, P6 y P3 mergeados (comparten `authorization` y componentes de enrollment).

**3. Checklist.**
1. `frontend/src/features/workspace/pages/DirectorAprobaciones.jsx` y `components/director/{BandejaTramites,UnavailableRequestState}.jsx` — receta.
2. `frontend/src/features/enrollment/pages/{DirectorAprobacionesExcepciones,DirectorExcepcionDetalle}.jsx` — receta.
3. `frontend/src/features/graduation/**` — receta.
4. `frontend/src/features/evaluation/{pages/Director*.jsx,components/**}` — receta.
5. `frontend/src/features/academic-structure/pages/{DirectorSubjectReview,DirectorAniosLectivos}.jsx` — receta.
6. `e2e/specs/visual/routes.js` — agregar `p11`: `/director/aprobaciones`, `/director/aprobaciones/excepciones`, `/director/aprobaciones/egresos`, `/director/aprobaciones/configuracion-evaluacion`, `/director/gestion-academica`, `/director/esquemas-evaluacion`, `/director/financiero/anios-lectivos`.

**4. Tests.** Existentes de graduation, evaluation, enrollment y `DirectorLayout.test.jsx` verdes.

**5. Comandos.** `cd frontend && npm run lint && npm run test -- graduation evaluation enrollment Director && npm run build`; `cd ../e2e && npx playwright test specs/visual --grep @p11`.

**6. Archivos que toca.** `frontend/src/features/{graduation,evaluation}/**` (menos la página docente), director pages de `enrollment`, `academic-structure`, `workspace`, `components/director/**`.

**7. Trampas.** `evaluation/components` lo usa también `DocenteConfiguracionEvaluacion` (P5): ya migrada la página; si los componentes cambian de props, romper P5. Solo clases.

---

## Paquete P12 — Cierre: limpieza y endurecimiento

**1. Objetivo y terminado.**
- Borrar alias y restos (`MeshBackground`, `variant="gradient"`, tokens legacy), endurecer guardia y radios, actualizar docs.
- Terminado: `node scripts/check-direction-b.mjs src` sale 0; suite visual completa verde con `expect(report.radius).toBe(0)`.

**2. Prerrequisitos.** P0-P11 mergeados.

**3. Checklist.**
1. `frontend/src/components/MeshBackground.jsx` — borrar; confirmar `grep -rn MeshBackground src` = 0.
2. `frontend/src/components/ui/button.jsx` — quitar variante `gradient`.
3. `frontend/src/theme/tokens.css` y `frontend/src/index.css` — borrar tokens legacy (`--bg1/2/3`, `--dialog-bg`, `--shimmer-hi` viejo) y bloque oscuro duplicado si 26.A no lo hizo.
4. `frontend/package.json` — agregar `"lint:direction-b": "node scripts/check-direction-b.mjs src"` y llamarlo desde el job de CI local (ver `docs/context/workflow.md`).
5. `e2e/specs/visual/direction-b.spec.js` — cambiar `expect(report.radius).toBe(0)`.
6. `docs/context/frontend.md` y `docs/context/components.md` — actualizar protocolo (botón primario `variant="default"`, GlassCard plana, sin Vidrio Líquido 2.0) y marcar el sistema anterior como superado; actualizar Obsidian `Componentes - Vidrio Líquido.md` y `Documento maestro`.
7. Mockups viejos: marcar como "superado por dirección B" en `Diseño UI - Vidrio Líquido/Pantallas` (solo nota de estado, no se rehacen salvo pantallas piloto).

**4. Tests.** `buttonHasNoGradientVariant` en `components/ui/button.test.jsx` (assert que `buttonVariants({ variant: 'gradient' })` no agrega clases de gradiente).

**5. Comandos.** `cd frontend && npm run lint && npm run lint:direction-b && npm run test && npm run build`; `cd ../e2e && npx playwright test specs/visual specs/smoke`.

**6. Archivos que toca.** `frontend/src/components/{MeshBackground.jsx,ui/button.jsx}`, `frontend/src/theme/tokens.css`, `frontend/src/index.css`, `frontend/package.json`, `e2e/specs/visual/direction-b.spec.js`, `docs/context/{frontend,components}.md`.

**7. Trampas.** Borrar tokens sin grep previo rompe estilos en silencio: `grep -rn "var(--bg1\|--dialog-bg\|--shimmer-hi" src`. No hay snapshot visual en CI hoy; la guardia es la red de seguridad. Los PR a develop, aprobación explícita antes de cada commit/push, CI local completo antes de abrir PR.

---

## Preguntas abiertas (con recomendación)

- **Q1.** ¿Se reestiliza `GlassCard`/`Button` en el lugar (alias) o se crean primitivos nuevos y se migra importando? Recomendación: en el lugar (120 archivos importan GlassCard); evita 120 cambios de import y deja el residuo en las 14 reglas R1-R14.
- **Q2.** ¿Qué hacer con pantallas que Épica 28 va a rediseñar? Recomendación: migrarlas igual solo por lo transversal (ya hecho por P0) y omitirlas del paquete si el mockup nuevo está aprobado; lista a confirmar con Gabriel.
- **Q3.** ¿Crear `PageSection`/`MetricRow`/`FormSection`? Recomendación: no hasta que dos paquetes repitan el mismo marcado.
- **Q4.** ¿Baselines de píxeles (`toHaveScreenshot`) o solo aserciones? Recomendación: solo aserciones + capturas para revisión humana ahora (la UI cambia por olas); baselines recién en 26.E.
- **Q5.** ¿La guardia entra a CI? Recomendación: sí, en P12, como paso del CI local; antes solo informativa.
- **Q6.** ¿Pantallas sin datos en la semilla del sistema (Alta de ciclo, mesas, egresos)? Recomendación: verificarlas contra el entorno demo (`demo/seed-data`, Postgres 5433) y registrarlas con `skipReason` en `routes.js`.
- **Q7.** Nombres reales de las clases de radio/color publicadas por 26.A: confirmar y ajustar la tabla R2-R3.
- **Q8.** ¿`ux-advisor` revisa cada paquete? Recomendación: una revisión por ola sobre las capturas (no por PR), ya que no hay diseño nuevo; las pantallas piloto de 26.C sí con mockup.

## Tablero de paquetes

| Paquete | Alcance | Depende de | Tamaño estimado |
|---|---|---|---|
| P0 | chrome, compat, charts base | 26.A/26.B | grande (<=100k) |
| P1 | arnés visual + guardia | — | chico |
| P2 | públicas e identidad de entrada | P0, P1 | chico |
| P3 | alumno workspace/enrollment | P0, P1 | mediano |
| P4 | alumno pagos | P0, P1 | mediano |
| P5 | docente | P0, P1 | mediano |
| P6 | staff billing operativo | P4 | mediano |
| P7 | staff billing descuentos/corridas/dashboard | P0, P1 | grande |
| P8 | preceptor | P0, P1 | mediano |
| P9 | gestión académica | P8 | grande (dividir si >100k) |
| P10 | personas | P2 | mediano |
| P11 | director | P3, P6 | mediano |
| P12 | cierre | todos | chico |
