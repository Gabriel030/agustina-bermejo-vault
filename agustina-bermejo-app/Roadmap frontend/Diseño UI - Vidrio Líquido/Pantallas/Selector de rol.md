---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Shell y login (todos los roles)
rol: —
archivo original: SelectorDeRol.html
artifact: https://claude.ai/artifact/BzQM41h6w7p3MBpxLmCS2u
diseño: Dirección B · Claridad Operativa
estado: mockup en revisión
---

# Selector de rol

Épica 29. Resuelve el hueco de una persona con dos o más roles (docente y preceptor, por ejemplo): hoy entra por el primero de la lista, que no tiene orden, y no puede cambiar sin cerrar sesión.

## Cómo decide hoy el rol activo (verificado)

- No existe rol activo. `AuthContext.jsx` solo guarda `usuario` con `roles`; no hay `switchRole`, `RoleSwitcher` ni `activeRole` en `frontend/src`.
- El rol de entrada es `roles[0]`: `Login.jsx:61`, `Registrarse.jsx:39`, `AppRouter.jsx:136` (ruta `/`), `AppRouter.jsx:30` (layout de `/perfil` y `/catalogo`), `AppRouter.jsx:52` (shell offline) y `useStartupPrefetch.js:13`. Además 8 pantallas arman links con `rolBase = usuario.roles[0]` (PadronAlumnos:168, LegajoAlumno:57, NuevoAlumno:104, GestionPersonal:111, InscribirAlumno:213, RequestRefundPage:61, ReversalDialog:89, authorizationRequests.js:50).
- El orden de `roles[0]` no está definido: `PersonResponse.java:37` arma `/me` sin ordenar (es un Set); solo el token va ordenado alfabéticamente (`JwtService.java:49`).
- `ProtectedRoute.jsx` compara `roles.includes(rol)`: cualquier rol que la persona tenga abre sus rutas, por eso un enlace directo a `/docente/x` ya funciona hoy.
- Cada rol tiene su layout (`PreceptorLayout` etc. sobre `RoleShell`) y su menú (`ROLE_MENU` en `roleMenu.js`).

## Cómo autoriza el backend (CLAVE)

Por la **unión de los roles**, nunca por un rol activo. El token lleva todos los roles (`JwtService.java:49-55`), `AccessTokenVerifier.java:25,34` los lee y `JwtAuthenticationFilter.java:52-56` los convierte en autoridades `ROLE_*`. Los `@PreAuthorize` miran esas autoridades. Conclusión: cambiar de rol en el front no escala privilegios (la persona ya tiene todos) ni se rompe por falta de rol en el token. El selector es solo de navegación y menú.

Riesgo a tener presente: como no cambia la autorización, tampoco cambia los datos. Algunos endpoints se comportan según la unión: `AttendanceController.java:321-324` y `AnnouncementController.java:158-160` filtran a "lo mío" si la persona tiene DOCENTE, aunque esté mirando como Preceptor. Hay que decidir si eso es aceptable.

## Qué muestra el mockup

1. Pantalla `/elegir-rol` tras el login, solo si hay más de un rol y no hay rol recordado. Tarjetas de selección (radio), un único botón "Entrar como X", casilla de recuerdo (por defecto desmarcada) y salida "cerrar sesión".
2. Selector permanente: en el sidebar, el rol activo bajo el nombre es un botón con menú de enlaces (tilde en el activo). En móvil, sección dentro del drawer (abierta por defecto), sin menú flotante dentro del drawer.
3. Rol activo visible: una sola vez por superficie (sidebar en escritorio; etiqueta sobre el título en móvil). Se quitó la línea de rol del bloque de usuario del header.
4. Al cambiar: va al inicio del rol nuevo, carga con skeleton, aviso "Ahora estás como X" (toast) y el foco pasa al h1. Con cambios sin guardar aparece el diálogo de confirmación (único modal).
5. La URL manda: abrir un enlace `/preceptor/...` estando como Docente pasa a Preceptor solo, con aviso. `/perfil` y `/catalogo` conservan el rol activo.
6. Un solo rol: no se muestra pantalla, menú ni chevron; el sidebar solo muestra el nombre.
7. "Preguntarme el rol al entrar" vive en Mi perfil.

Herramientas del mockup: cantidad de roles, vista, tema, ancho 390, cambios sin guardar, enlace de otro rol.

## Componentes a usar

- `GlassCard`/superficie, `Sidebar`, `MobileMenu`, `TopHeader`, `NavGroups` (patrón de sección colapsable), `DropdownMenu` (`ui`), `ConfirmActionDialog`, `sonner` (toast), `Skeleton`, `Button`, `InstitutionBrand`/`MeshBackground` para la pantalla de elección, hook `useUnsavedChangesGuard`.
- Reusar la tarjeta seleccionable (`ReasonCards` u `OptionCard`); `components.md` ya la marca pendiente de subir a `components/`.
- **Componentes nuevos:** `RolePicker` (página `/elegir-rol`, ruta autenticada sin layout de rol, con `replace`) y `RoleSwitcher` (menú del sidebar + sección del drawer). Hook nuevo `useActiveRole()`.
- Precedencia propuesta de `useActiveRole()`: segmento de la URL si es un rol que la persona tiene, luego último rol usado, luego orden fijo (Director, Administrativo, Preceptor, Docente, Alumno). Reemplaza los `roles[0]` listados arriba.
- Ítems de rol como `Link` reales (clic medio y nueva pestaña; el guard de cambios sin guardar intercepta enlaces). Precargar el layout del rol destino al abrir el menú.
- Validar la preferencia guardada contra los roles actuales (rol revocado) y contemplar el rol ganado en sesión (`refrescarPerfil` puede otorgar ALUMNO).

## Revisión ux-advisor

Previa, incorporado: `roles[0]` como problema crítico (hook con precedencia); un solo control de recuerdo en vez de tres; quitar el rol duplicado del header; sección inline en el drawer en vez de popover dentro de dialog; toast en vez de aria-live; ítems como enlaces para que funcione el guard; ruta propia `/elegir-rol`; ancho de sidebar 256 px; botón solo en la línea de rol.
Descartado por ahora: conservar la pantalla equivalente al cambiar (mejora posterior; en v1 siempre al inicio); sessionStorage por pestaña (pregunta abierta).

Posterior, incorporado: foco al diálogo y trampa de Tab; `aria-current="true"` en roles (no `page`); foco del acordeón del drawer; recuerdo redactado igual en picker y perfil ("último rol usado") y desmarcado por defecto; salida en el picker; caso de un rol coherente en escritorio y móvil; sección de roles abierta por defecto en móvil.
Pendiente de implementación: el chequeo de cambios sin guardar debe cubrir también el cambio por enlace directo; definir si la campana muestra avisos del rol activo o de la persona; limpiar CSS heredado del mockup del shell.

## Preguntas abiertas para Gabriel

Ver el mensaje de entrega (PLATFORM_ADMIN, fricción, pantalla equivalente, pestaña vs dispositivo, datos por rol, rol revocado, nombres, aviso de cambios).

## Código fuente

```html
<title>Selector de rol</title>
<meta name="claude:viewport-fit-sides" content="cover">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Manrope:wght@400;500;600;700&family=Sora:wght@600;700&display=swap">
<style>
:root{
--bg1:oklch(97.3% 0.003 265);--bg2:var(--bg1);--bg3:var(--bg1);--surface:oklch(100% 0 0);--table-head:oklch(96% 0.005 258);--border:oklch(92.1% 0.009 265);
--ink:oklch(23.3% 0.024 274);--ink-soft:oklch(44.8% 0.034 270);--ink-faint:oklch(51.5% 0.033 270);
--accent:oklch(50.2% 0.092 226);--accent-2:var(--accent);--accent-soft:oklch(94.8% 0.018 218);--on-accent:oklch(100% 0 0);
--success:oklch(51.8% 0.110 158);--success-bg:oklch(95.2% 0.022 160);--success-ink:oklch(40.8% 0.082 160);
--warning:oklch(56.5% 0.126 65);--warning-bg:oklch(95.8% 0.038 85);--warning-ink:oklch(45.4% 0.100 68);
--danger:oklch(54.3% 0.174 30);--danger-bg:oklch(93.9% 0.025 27);--danger-ink:oklch(49.0% 0.160 30);
--neutral-bg:oklch(94.2% 0.007 261);--neutral-ink:oklch(43.3% 0.032 271);--dialog-bg:var(--surface);
--sh-overlay:0 8px 24px -8px oklch(23% 0.024 274 / 0.18);--row-hover:oklch(96.5% 0.006 258);--overlay-bg:oklch(23.3% 0.024 274 / 0.45);
--r-sm:0.375rem;--r-control:0.5rem;--r-card:0.75rem;--r-dialog:1rem;--nav-indicator-bg:var(--accent-soft);--nav-active-fg:var(--accent);
--font-h:'Sora','Manrope',system-ui,sans-serif;--font-b:'Manrope',system-ui,sans-serif;
color-scheme:light}
@media (prefers-color-scheme:dark){:root:not([data-theme='light']){
--bg1:oklch(19.2% 0.015 272);--surface:oklch(23.2% 0.020 272);--table-head:oklch(27.0% 0.023 270);--border:oklch(32.6% 0.026 270);
--ink:oklch(94.9% 0.008 271);--ink-soft:oklch(78.7% 0.023 272);--ink-faint:oklch(67.1% 0.029 272);
--accent:oklch(76.9% 0.104 218);--accent-soft:oklch(30.0% 0.037 222);--on-accent:oklch(19.2% 0.015 272);
--success:oklch(76.1% 0.135 157);--success-bg:oklch(28.3% 0.045 154);--success-ink:var(--success);
--warning:oklch(79.4% 0.134 81);--warning-bg:oklch(29.1% 0.041 85);--warning-ink:var(--warning);
--danger:oklch(74.0% 0.126 28);--danger-bg:oklch(27.0% 0.046 27);--danger-ink:var(--danger);
--neutral-bg:oklch(28.6% 0.023 271);--neutral-ink:oklch(78.7% 0.023 272);--dialog-bg:oklch(26.0% 0.021 272);
--sh-overlay:0 8px 24px -8px rgb(0 0 0 / 0.5);--row-hover:oklch(26.0% 0.021 271);--overlay-bg:oklch(0% 0 0 / 0.6);color-scheme:dark}}
:root[data-theme='dark']{
--bg1:oklch(19.2% 0.015 272);--surface:oklch(23.2% 0.020 272);--table-head:oklch(27.0% 0.023 270);--border:oklch(32.6% 0.026 270);
--ink:oklch(94.9% 0.008 271);--ink-soft:oklch(78.7% 0.023 272);--ink-faint:oklch(67.1% 0.029 272);
--accent:oklch(76.9% 0.104 218);--accent-soft:oklch(30.0% 0.037 222);--on-accent:oklch(19.2% 0.015 272);
--success:oklch(76.1% 0.135 157);--success-bg:oklch(28.3% 0.045 154);--success-ink:var(--success);
--warning:oklch(79.4% 0.134 81);--warning-bg:oklch(29.1% 0.041 85);--warning-ink:var(--warning);
--danger:oklch(74.0% 0.126 28);--danger-bg:oklch(27.0% 0.046 27);--danger-ink:var(--danger);
--neutral-bg:oklch(28.6% 0.023 271);--neutral-ink:oklch(78.7% 0.023 272);--dialog-bg:oklch(26.0% 0.021 272);
--sh-overlay:0 8px 24px -8px rgb(0 0 0 / 0.5);--row-hover:oklch(26.0% 0.021 271);--overlay-bg:oklch(0% 0 0 / 0.6);color-scheme:dark}

*{box-sizing:border-box}
body{margin:0;background:var(--bg1);color:var(--ink);font-family:var(--font-b);font-size:14px;line-height:1.45;padding-block:12px;padding-left:max(16px,env(safe-area-inset-left,0px));padding-right:max(16px,env(safe-area-inset-right,0px))}
button{font:inherit;color:inherit;cursor:pointer}
:focus-visible{outline:2px solid var(--accent);outline-offset:2px}
svg.i{width:18px;height:18px;flex:none;fill:none;stroke:currentColor;stroke-width:1.8;stroke-linecap:round;stroke-linejoin:round}

.tools{display:flex;flex-wrap:wrap;gap:8px 20px;align-items:center;max-width:1440px;margin:0 auto 10px;padding:10px 14px;border:1px dashed var(--border);border-radius:var(--r-card);color:var(--ink-faint);font-size:12px}
.tools b{text-transform:uppercase;letter-spacing:.08em;font-size:11px;color:var(--ink-soft)}
.tg{display:flex;align-items:center;gap:6px;flex-wrap:wrap}
.tg>span{color:var(--ink-faint)}
.tg button{border:1px solid var(--border);background:var(--surface);border-radius:var(--r-control);padding:0 12px;min-height:36px;font-size:12.5px;font-weight:600;color:var(--ink-soft)}
.tg button[aria-pressed=true]{background:var(--accent);border-color:var(--accent);color:var(--on-accent)}

.frame{container-type:inline-size;container-name:app;position:relative;margin:0 auto;width:var(--w,100%);max-width:min(100%,1440px);height:clamp(600px,calc(100svh - 150px),880px);border:1px solid var(--border);border-radius:var(--r-card);overflow:clip;background:var(--bg1);transition:width .25s}
.shell{display:flex;height:100%}

.side{display:none;flex-direction:column;width:256px;flex:none;background:var(--surface);border-right:1px solid var(--border);min-height:0}
@container app (min-width:1024px){.side{display:flex}}
.sb-top{padding:16px 16px 12px;flex:none}
.brand{display:flex;align-items:center;gap:10px}
.logo{width:36px;height:36px;border-radius:var(--r-control);background:var(--accent);color:var(--on-accent);display:grid;place-items:center;font-family:var(--font-h);font-weight:700;font-size:14px;flex:none}
.brand b{font-family:var(--font-h);font-size:14px;line-height:1.2;display:block}
.brand small{color:var(--ink-faint);font-size:12px;display:block}
.nav{flex:1;min-height:0;overflow-y:auto;overflow-x:hidden;padding:4px 10px 10px;display:flex;flex-direction:column;gap:2px}
.grp{font-size:11px;font-weight:700;letter-spacing:.08em;text-transform:uppercase;color:var(--ink-faint);padding:14px 12px 4px}
.grp:first-child{padding-top:4px}
.it{position:relative;display:flex;align-items:center;gap:10px;width:100%;min-height:40px;padding:0 12px;border:0;border-radius:var(--r-control);background:transparent;color:var(--ink-soft);font-weight:500;font-size:13.5px;text-align:left;text-decoration:none}
.it span{min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
.it:hover{background:var(--row-hover);color:var(--ink)}
.it[aria-current=page]{background:var(--nav-indicator-bg);color:var(--nav-active-fg);font-weight:700}
.it[aria-current=page]::before{content:"";position:absolute;left:0;top:8px;bottom:8px;width:3px;border-radius:0 3px 3px 0;background:var(--accent)}
.sb-foot{flex:none;border-top:1px solid var(--border);padding:8px 10px;display:flex;flex-direction:column;gap:2px}
.it.out:hover{color:var(--danger-ink)}
.drawer-theme{display:flex}

.col{flex:1;min-width:0;display:flex;flex-direction:column;min-height:0}
.hd{flex:none;background:var(--surface);border-bottom:1px solid var(--border);padding-inline:12px}
.hd-in{max-width:1200px;margin:0 auto;height:64px;display:flex;align-items:center;justify-content:space-between;gap:10px}
.hd-l{display:flex;align-items:center;gap:10px;min-width:0}
.pt{font-family:var(--font-h);font-weight:700;font-size:15px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.hd-r{display:flex;align-items:center;gap:8px;flex:0 1 auto;min-width:0}
.ib{position:relative;width:44px;height:44px;border:1px solid var(--border);background:var(--surface);border-radius:var(--r-control);display:grid;place-items:center;color:var(--ink)}
.ib:hover{background:var(--row-hover)}
.burger{display:grid}
@container app (min-width:1024px){.burger,.pt{display:none}.hd{padding-inline:32px}}
.badge{position:absolute;top:-6px;right:-6px;min-width:16px;height:16px;padding:0 3px;border-radius:999px;border:2px solid var(--surface);background:var(--danger);color:var(--on-accent);font-size:11px;font-weight:700;display:grid;place-items:center;box-sizing:content-box}
.warn-dot{position:absolute;top:-3px;right:-3px;width:12px;height:12px;border-radius:50%;background:var(--warning);border:2px solid var(--surface)}
.me{display:flex;align-items:center;gap:10px;min-height:44px;border:0;background:none;border-radius:var(--r-control);padding:0 4px;text-align:left}
.me:hover{background:var(--row-hover)}
.av{width:40px;height:40px;border-radius:var(--r-control);background:var(--accent-soft);color:var(--accent);display:grid;place-items:center;font-family:var(--font-h);font-weight:700;font-size:13px;flex:none}
.me-t{display:none;min-width:0;max-width:11rem}
.me-t b{display:block;font-size:13px;line-height:1.2;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.me-t small{display:block;font-size:11.5px;color:var(--ink-faint);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.hd-theme{display:none}
@container app (min-width:640px){.me-t{display:block}}
@container app (min-width:1024px){.hd-theme{display:grid}.drawer-theme{display:none}}
.bellwrap{position:relative}
.pop{position:absolute;right:0;top:52px;z-index:30;width:22rem;max-width:calc(100cqw - 24px);max-height:26rem;display:flex;flex-direction:column;overflow:hidden;background:var(--dialog-bg);border:1px solid var(--border);border-radius:var(--r-card);box-shadow:var(--sh-overlay)}
.pop-h{display:flex;align-items:center;justify-content:space-between;gap:8px;padding:10px 16px;border-bottom:1px solid var(--border);font-family:var(--font-h);font-size:13px;font-weight:600}
.pop-h button{border:0;background:none;color:var(--accent);font-weight:600;font-size:12px;min-height:32px;padding:0 4px}
.pop-b{overflow-y:auto}
.nt{display:flex;flex-direction:column;gap:2px;width:100%;border:0;border-bottom:1px solid var(--border);border-left:4px solid var(--c,var(--accent));background:transparent;text-align:left;padding:10px 14px}
.nt:last-child{border-bottom:0}
.nt:hover{background:var(--row-hover)}
.nt.unread{background:var(--accent-soft)}
.nt .k{display:flex;align-items:center;gap:8px;font-size:12px;font-weight:700;color:var(--ci,var(--accent))}
.nt .dot{width:6px;height:6px;border-radius:50%;background:var(--accent)}
.nt .m{display:block;margin:0;font-size:12.5px;color:var(--ink-soft)}
.nt small{display:block;font-size:12px;color:var(--ink-faint)}
.st{display:flex;flex-direction:column;align-items:center;gap:8px;padding:24px 16px;text-align:center;color:var(--ink-soft);font-size:13px}
.st button{border:1px solid var(--border);background:var(--surface);border-radius:var(--r-control);padding:0 14px;min-height:36px;font-weight:600}

main{flex:1;min-height:0;overflow-y:auto;padding:20px 16px}
@container app (min-width:640px){main{padding:24px 32px}}
.page{max-width:1200px;margin:0 auto;display:flex;flex-direction:column;gap:16px}
.crumb{display:flex;flex-wrap:wrap;gap:4px 6px;font-size:12.5px;color:var(--ink-faint)}
.crumb a{color:var(--ink-soft);text-decoration:none}.crumb a:hover{color:var(--accent)}
h1{font-family:var(--font-h);font-size:22px;line-height:1.25;margin:0;text-wrap:balance}
.sub{color:var(--ink-soft);margin:4px 0 0;max-width:65ch}
.cards{display:grid;gap:12px;grid-template-columns:repeat(auto-fit,minmax(min(100%,230px),1fr))}
.card{background:var(--surface);border:1px solid var(--border);border-radius:var(--r-card);padding:16px 18px;display:flex;flex-direction:column;gap:6px;min-width:0}
.card .l{font-size:12px;letter-spacing:.05em;text-transform:uppercase;color:var(--ink-faint);font-weight:600}
.card .n{font-family:var(--font-h);font-size:28px;font-weight:700}
.card .d{font-size:12.5px;color:var(--ink-soft)}
.pill{display:inline-flex;align-self:flex-start;border-radius:999px;padding:2px 10px;font-size:12px;font-weight:600}
.p-w{background:var(--warning-bg);color:var(--warning-ink)}.p-s{background:var(--success-bg);color:var(--success-ink)}.p-d{background:var(--danger-bg);color:var(--danger-ink)}.p-n{background:var(--neutral-bg);color:var(--neutral-ink)}
.note{border:1px dashed var(--border);border-radius:var(--r-card);padding:12px 16px;color:var(--ink-faint);font-size:12.5px}
.rows{list-style:none;margin:0;padding:0}
.rows li{display:flex;justify-content:space-between;gap:12px;align-items:center;padding:12px 0;border-top:1px solid var(--border);flex-wrap:wrap}
.rows li:first-child{border-top:0}

.skip{position:absolute;left:8px;top:-60px;z-index:60;background:var(--accent);color:var(--on-accent);padding:10px 14px;border-radius:var(--r-control);font-weight:700;text-decoration:none}.skip:focus{top:8px}
.scrim{position:absolute;inset:0;z-index:40;background:var(--overlay-bg)}
.drawer{position:absolute;z-index:41;top:0;bottom:0;left:0;width:18rem;max-width:80%;display:flex;flex-direction:column;background:var(--surface);border-right:1px solid var(--border);box-shadow:var(--sh-overlay);animation:slide .2s ease-out}
@keyframes slide{from{transform:translateX(-100%)}}
.drawer .sb-top{display:flex;justify-content:space-between;align-items:flex-start;gap:8px}
.drawer .it{min-height:44px}
.drawer .x{width:44px;height:44px;border:0;background:none;border-radius:var(--r-control);display:grid;place-items:center;color:var(--ink-faint);flex:none}
.drawer .x:hover{color:var(--ink);background:var(--row-hover)}
.who{margin-top:12px;font-size:12px;color:var(--ink-faint)}.who b{display:block;color:var(--ink);font-size:14px;font-family:var(--font-h)}
@media (prefers-reduced-motion:reduce){*{animation:none!important;transition:none!important}}
@container app (max-width:1023px){.ptw{display:flex;flex-direction:column;line-height:1.15;min-width:0}.rl{font-size:11px}}
@container app (min-width:1024px){.ptw .rl,.ptw .pt{display:none}.pt-w{display:none}}
.rolebtn{display:flex;align-items:center;gap:6px;min-height:36px;margin:8px 0 0 -8px;padding:0 8px;border:1px solid transparent;background:none;border-radius:var(--r-control);font-weight:700;font-size:13px;color:var(--accent)}
.rolebtn:hover{background:var(--accent-soft);border-color:var(--border)}
.rolebtn svg{width:16px;height:16px}
.who-n{display:block;color:var(--ink);font-size:14px;font-family:var(--font-h);font-weight:700;margin-top:2px}
.side .sb-top{position:relative}
.menu{position:absolute;left:16px;top:100%;z-index:35;width:15rem;max-width:calc(100% - 32px);background:var(--dialog-bg);border:1px solid var(--border);border-radius:var(--r-card);box-shadow:var(--sh-overlay);padding:6px}
.menu-h{padding:8px 10px 4px;font-size:11px;font-weight:700;letter-spacing:.08em;text-transform:uppercase;color:var(--ink-faint)}
.mi{display:flex;align-items:center;justify-content:space-between;gap:8px;min-height:44px;padding:0 10px;border-radius:var(--r-control);color:var(--ink);text-decoration:none;font-weight:500}
.mi:hover,.mi:focus-visible{background:var(--row-hover)}
.mi[aria-current=true]{font-weight:700;color:var(--accent)}
.mi svg{color:var(--accent)}
.rl{display:block;font-size:11px;font-weight:700;letter-spacing:.06em;text-transform:uppercase;color:var(--accent);line-height:1.1}
.ptw{min-width:0}
.rolegrp{display:flex;flex-direction:column;gap:2px;margin:4px 0 8px}
.rtog{display:flex;align-items:center;justify-content:space-between;width:100%;min-height:44px;padding:0 12px;border:1px solid var(--border);background:transparent;border-radius:var(--r-control);font-weight:700;font-size:13px;color:var(--accent);text-align:left}
.rtog svg.chev{transition:transform .15s}.rtog[aria-expanded=true] svg.chev{transform:rotate(180deg)}
.rlist{display:flex;flex-direction:column;gap:2px;padding:4px 0 0}
.pickwrap{min-height:100%;display:grid;place-items:center;padding:24px 16px;background:var(--bg1)}
.pickcard{width:100%;max-width:30rem;background:var(--surface);border:1px solid var(--border);border-radius:var(--r-card);padding:24px 20px;display:flex;flex-direction:column;gap:16px}
.pickcard h1{font-size:20px}
.opts{display:flex;flex-direction:column;gap:10px;border:0;margin:0;padding:0}
.opts legend{padding:0;position:absolute;left:-9999px}
.opt{position:relative;display:flex;gap:12px;align-items:center;min-height:64px;padding:12px 14px;border:1px solid var(--border);border-radius:var(--r-card);background:var(--surface);cursor:pointer}
.opt:hover{background:var(--row-hover)}
.opt input{position:absolute;opacity:0;inset:0;margin:0;cursor:pointer}
.opt:has(input:checked){border-color:var(--accent);background:var(--accent-soft);box-shadow:inset 0 0 0 1px var(--accent)}
.opt:has(input:focus-visible){outline:2px solid var(--accent);outline-offset:2px}
.opt .ri{width:40px;height:40px;border-radius:var(--r-control);background:var(--accent-soft);color:var(--accent);display:grid;place-items:center;flex:none}
.opt:has(input:checked) .ri{background:var(--accent);color:var(--on-accent)}
.opt b{display:block;font-family:var(--font-h);font-size:14.5px}
.opt small{display:block;color:var(--ink-soft);font-size:12.5px}
.chk{display:flex;align-items:center;gap:10px;min-height:44px;font-size:13.5px;color:var(--ink-soft)}
.chk input{width:20px;height:20px;accent-color:var(--accent)}
.btn{display:inline-flex;align-items:center;justify-content:center;min-height:44px;padding:0 20px;border-radius:var(--r-control);border:1px solid var(--border);background:var(--surface);font-weight:700;color:var(--ink)}
.btn.pri{background:var(--accent);border-color:var(--accent);color:var(--on-accent)}
.btn.pri:hover{filter:brightness(1.08)}
.btn.dng{background:var(--danger);border-color:var(--danger);color:var(--on-accent)}
.toast{position:absolute;z-index:70;left:50%;bottom:20px;transform:translateX(-50%);max-width:calc(100% - 32px);background:var(--dialog-bg);border:1px solid var(--border);border-left:4px solid var(--success);border-radius:var(--r-card);box-shadow:var(--sh-overlay);padding:12px 16px;font-weight:600;font-size:13.5px;animation:slide2 .2s ease-out}
@keyframes slide2{from{opacity:0;transform:translate(-50%,8px)}}
.dlg{position:absolute;z-index:80;left:50%;top:50%;transform:translate(-50%,-50%);width:min(26rem,calc(100% - 32px));background:var(--dialog-bg);border:1px solid var(--border);border-radius:var(--r-dialog);box-shadow:var(--sh-overlay);padding:20px;display:flex;flex-direction:column;gap:12px}
.dlg h2{margin:0;font-family:var(--font-h);font-size:16px}.dlg p{margin:0;color:var(--ink-soft)}
.dlg .acts{display:flex;gap:8px;justify-content:flex-end;flex-wrap:wrap}
.sk{display:block;height:14px;border-radius:var(--r-sm);background:var(--neutral-bg)}
.dirty{border:1px solid var(--warning);background:var(--warning-bg);color:var(--warning-ink);border-radius:var(--r-card);padding:10px 14px;font-size:13px;font-weight:600}
.sw{display:flex;align-items:center;justify-content:space-between;gap:12px;min-height:44px}
.sw input{width:20px;height:20px;accent-color:var(--accent)}
.url{font-family:ui-monospace,monospace;font-size:12px;color:var(--ink-soft)}
</style>
<div class="tools" role="group" aria-label="Herramientas de revisión">
  <b>Herramientas de revisión</b>
  <div class="tg" role="group" aria-label="Persona"><span>Roles de la persona</span><button type="button" data-n="1">Uno (Docente)</button><button type="button" data-n="2">Dos (Docente y Preceptor)</button><button type="button" data-n="3">Tres (+ Alumno)</button></div>
  <div class="tg" role="group" aria-label="Vista"><span>Vista</span><button type="button" data-view="pick">Elegir rol (login)</button><button type="button" data-view="app">Ya dentro</button></div>
  <div class="tg" role="group" aria-label="Tema"><span>Tema</span><button type="button" data-theme-set="light">Claro</button><button type="button" data-theme-set="dark">Oscuro</button></div>
  <div class="tg" role="group" aria-label="Ancho"><span>Ancho</span><button type="button" data-w="100%">Escritorio</button><button type="button" data-w="390px">Móvil 390</button></div>
  <div class="tg" role="group" aria-label="Casos"><span>Casos</span><button type="button" data-dirty>Cambios sin guardar</button><button type="button" data-deeplink>Abrir enlace de otro rol</button></div>
  <div class="tg"><span>Ruta:</span><span class="url" id="url"></span></div>
</div>
<div class="frame" id="frame"></div>
<script>
const P={home:'M3 11l9-8 9 8M5 9.5V20h5v-6h4v6h5V9.5',users:'M9 11a3 3 0 1 0 0-6 3 3 0 0 0 0 6M3 20c0-3.5 3-5.5 6-5.5s6 2 6 5.5M16 5.5a3 3 0 0 1 0 5.5M18 14.8c2 .6 3 2.2 3 5.2',book:'M4 5a2 2 0 0 1 2-2h13v16H6a2 2 0 0 0-2 2zM4 21V5M9 7h6',cap:'M2 9l10-5 10 5-10 5zM6 11.5V16c0 1.5 3 3 6 3s6-1.5 6-3v-4.5',card:'M3 6h18v12H3zM3 10h18M7 15h4',bell:'M6 16V11a6 6 0 0 1 12 0v5l2 2H4zM10 21h4',chk:'M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18M8 12l3 3 5-6',user:'M12 12a4 4 0 1 0 0-8 4 4 0 0 0 0 8M4 21c0-4 4-6 8-6s8 2 8 6',grid:'M4 4h7v7H4zM13 4h7v7h-7zM4 13h7v7h-7zM13 13h7v7h-7z',gear:'M4 7h10M18 7h2M4 17h2M10 17h10M16 4v6M8 14v6',cal:'M4 6h16v14H4zM4 10h16M8 3v4M16 3v4',doc:'M6 3h9l4 4v14H6zM14 3v5h5M9 13h6M9 17h6',clip:'M9 4h6v3H9zM6 5h3M15 5h3v16H6V5M9 13l2 2 4-4',ok:'M5 12l5 5 9-10',x:'M6 6l12 12M18 6L6 18',moon:'M20 14A8 8 0 0 1 10 4a8 8 0 1 0 10 10z',sun:'M12 16a4 4 0 1 0 0-8 4 4 0 0 0 0 8M12 2v2M12 20v2M2 12h2M20 12h2M5 5l1.5 1.5M17.5 17.5L19 19M19 5l-1.5 1.5M6.5 17.5L5 19',out:'M14 4h5v16h-5M10 8l-4 4 4 4M6 12h10',menu:'M4 7h16M4 12h16M4 17h16',chev:'M7 10l5 5 5-5',list:'M8 6h12M8 12h12M8 18h12M4 6h.01M4 12h.01M4 18h.01'};
const ic=(n,c='')=>`<svg class="i ${c}" viewBox="0 0 24 24" aria-hidden="true"><path d="${P[n]}"/></svg>`;
const ROLES={
 docente:{n:'Docente',slug:'docente',i:'clip',d:'Tomás asistencia, cargás notas y seguís tus comisiones.',menu:[['Inicio','home'],['Mis comisiones','list'],['Tomar asistencia','chk'],['Mesas de examen','doc']]},
 preceptor:{n:'Preceptor',slug:'preceptor',i:'users',d:'Gestionás alumnos, solicitudes de ingreso y mesas de examen.',menu:[['Inicio','home'],['Alumnos','users'],['Solicitudes de ingreso','user'],['Oferta académica','book'],['Mesas de examen','doc'],['Solicitudes de asistencia','chk'],['Períodos','cal']]},
 alumno:{n:'Alumno',slug:'alumno',i:'cap',d:'Ves tus cursos, pagos y trámites de la carrera.',menu:[['Inicio','home'],['Mis cursos','book'],['Mis carreras','cap'],['Pagos','card'],['Catálogo','grid'],['Opciones','gear']]}};
const ORDER=['preceptor','docente','alumno'];
const NAME='Marcela Ríos',INI='MR';
const S={view:'pick',n:2,role:null,page:'Inicio',sel:'preceptor',remember:false,theme:null,w:'100%',dirty:false,menu:false,roleOpen:true,drawer:false,toast:null,confirm:null,loading:false};
const $=s=>document.querySelector(s);
const roles=()=>ORDER.filter(r=>S.n===3||(S.n===2&&r!=='alumno')||(S.n===1&&r==='docente'));
const multi=()=>roles().length>1;
const dark=()=>S.theme?S.theme==='dark':matchMedia('(prefers-color-scheme: dark)').matches;
const slug=t=>t.toLowerCase().normalize('NFD').replace(/[̀-ͯ]/g,'').replace(/ /g,'-');
function pickHTML(){
 const rs=roles();
 if(rs.length<2)return `<div class="pickwrap"><div class="pickcard"><h1>Entrás directo</h1><p class="sub">Con un solo rol no se muestra esta pantalla ni ningún selector: la persona va derecho a su inicio como ${ROLES[rs[0]].n}.</p><button type="button" class="btn pri" data-enter="${rs[0]}">Ver el inicio</button></div></div>`;
 if(!rs.includes(S.sel))S.sel=rs[0];
 return `<div class="pickwrap"><div class="pickcard"><div class="brand"><span class="logo" aria-hidden="true">IA</span><span><b>Instituto Agustina</b><small>Hola, ${NAME}</small></span></div>
 <div><h1 id="ph" tabindex="-1">¿Con qué rol querés entrar?</h1><p class="sub">Tenés más de un rol. Después podés cambiarlo cuando quieras desde el menú, sin cerrar sesión.</p></div>
 <fieldset class="opts"><legend>Rol con el que entrar</legend>${rs.map(r=>`<label class="opt"><input type="radio" name="rol" value="${r}" ${S.sel===r?'checked':''}><span class="ri">${ic(ROLES[r].i)}</span><span><b>${ROLES[r].n}</b><small>${ROLES[r].d}</small></span></label>`).join('')}</fieldset>
 <label class="chk"><input type="checkbox" data-remember ${S.remember?'checked':''}>Entrar directo con el último rol que use la próxima vez</label>
 <button type="button" class="btn pri" data-enter="${S.sel}">Entrar como ${ROLES[S.sel].n}</button><button type="button" class="btn" data-noop>No soy ${NAME}: cerrar sesión</button></div></div>`;
}
function menuLinks(r,cls){return roles().map(x=>`<a href="#" class="mi" data-switch="${x}" role="menuitem"${x===r?' aria-current="true"':''}><span>${ROLES[x].n}</span>${x===r?ic('ok'):''}</a>`).join('')}
function roleControl(r,drawer){
 if(!multi())return `<div class="who"><span class="who-n" style="margin:0">${NAME}</span></div>`;
 if(drawer)return `<div class="who"><span class="who-n">${NAME}</span></div><div class="rolegrp"><button type="button" class="rtog" data-roletoggle aria-expanded="${S.roleOpen}" aria-controls="rl"><span>Rol activo: ${ROLES[r].n}</span>${ic('chev','chev')}</button>${S.roleOpen?`<div class="rlist" id="rl" role="group" aria-label="Cambiar de rol">${roles().map(x=>`<a href="#" class="it" style="min-height:44px" data-switch="${x}"${x===r?' aria-current="true"':''}><span>${ROLES[x].n}</span>${x===r?ic('ok'):''}</a>`).join('')}</div>`:''}</div>`;
 return `<div class="who"><span class="who-n" style="margin:0">${NAME}</span><button type="button" class="rolebtn" data-menu aria-haspopup="menu" aria-expanded="${S.menu}" aria-label="Rol activo: ${ROLES[r].n}. Cambiar de rol"><span>${ROLES[r].n}</span>${ic('chev')}</button></div>${S.menu?`<div class="menu" role="menu" aria-label="Cambiar de rol"><div class="menu-h" aria-hidden="true">Cambiar de rol</div>${menuLinks(r)}</div>`:''}`;
}
function navHTML(r){return ROLES[r].menu.map(([l,i])=>`<a href="#" class="it" data-go="${l}"${S.page===l?' aria-current="page"':''}>${ic(i)}<span>${l}</span></a>`).join('')}
function pageHTML(r){
 const t=S.page;let body='';
 if(S.loading)return `<div class="page" aria-busy="true"><span class="sk" style="width:40%;height:26px"></span><div class="cards"><span class="sk" style="height:96px"></span><span class="sk" style="height:96px"></span><span class="sk" style="height:96px"></span></div></div>`;
 if(t==='Mi perfil')body=`<div class="card"><span class="l">Preferencias de ingreso</span><label class="sw"><span><b>Preguntarme el rol al entrar</b><br><small style="color:var(--ink-soft)">Si lo apagás, entrás directo con el último rol que usaste. Si lo dejás prendido, te preguntamos en cada ingreso.</small></span><input type="checkbox" data-ask ${S.remember?'':'checked'} aria-label="Preguntarme el rol al entrar"></label></div><div class="note">Esta pantalla es la misma con cualquier rol: no cambia de menú ni de rol al abrirla.</div>`;
 else if(t==='Inicio'&&r==='docente')body=`<div class="cards"><div class="card"><span class="l">Próxima clase</span><span class="n" style="font-size:20px">Contabilidad II</span><span class="d">Hoy, 19:00 · Aula 4</span></div><div class="card"><span class="l">Asistencia por tomar</span><span class="n">2</span><span class="d">Comisiones de hoy.</span><span class="pill p-w">Pendiente</span></div><div class="card"><span class="l">Notas por cargar</span><span class="n">14</span><span class="d">Parcial de Derecho Laboral B.</span></div></div>`;
 else if(t==='Inicio'&&r==='preceptor')body=`<div class="cards"><div class="card"><span class="l">Solicitudes de ingreso</span><span class="n">6</span><span class="d">Esperan revisión.</span><span class="pill p-w">Requiere acción</span></div><div class="card"><span class="l">Alumnos activos</span><span class="n">412</span><span class="d">18 altas en 30 días.</span></div><div class="card"><span class="l">Mesas de examen</span><span class="n">3</span><span class="d">Próximos 15 días.</span></div></div>`;
 else if(t==='Inicio')body=`<div class="cards"><div class="card"><span class="l">Cuota 5</span><span class="n">$48.500</span><span class="d">Vence el 10/12.</span><span class="pill p-w">Por vencer</span></div><div class="card"><span class="l">Asistencia</span><span class="n">92%</span><span class="pill p-s">Al día</span></div></div>`;
 else body=`<div class="note">Contenido de ${t}: fuera del alcance de este mockup.</div>`;
 return `<div class="page"><div><h1 id="h1" tabindex="-1">${t}</h1></div>${S.dirty?`<div class="dirty" role="status">Tenés cambios sin guardar en esta pantalla (simulado).</div>`:''}${body}</div>`;
}
function path(){if(S.view==='pick')return '/elegir-rol';return S.page==='Mi perfil'?'/perfil':`/${S.role}/${S.page==='Inicio'?'inicio':slug(S.page)}`}
function appHTML(){
 const r=S.role;
 const brand=`<div class="brand"><span class="logo" aria-hidden="true">IA</span><span><b>Instituto Agustina</b><small>Panel de gestión</small></span></div>`;
 const out=`<button type="button" class="it out" data-noop>${ic('out')}<span>Cerrar sesión</span></button>`;
 const th=`<button type="button" class="it drawer-theme" data-theme-toggle>${ic(dark()?'sun':'moon')}<span>${dark()?'Tema claro':'Tema oscuro'}</span></button>`;
 const thI=`<button type="button" class="ib hd-theme" data-theme-toggle aria-label="${dark()?'Cambiar a tema claro':'Cambiar a tema oscuro'}">${ic(dark()?'sun':'moon')}</button>`;
 return `<a class="skip" href="#main" data-skip>Saltar al contenido</a><div class="shell">
 <aside class="side" aria-label="Navegación principal"><div class="sb-top">${brand}${roleControl(r,false)}</div><nav class="nav" aria-label="Menú lateral">${navHTML(r)}</nav><div class="sb-foot">${out}</div></aside>
 <div class="col"><header class="hd"><div class="hd-in"><div class="hd-l"><button type="button" class="ib burger" data-burger aria-label="Abrir menú" aria-expanded="${S.drawer}">${ic('menu')}</button><span class="ptw pt-w">${multi()?`<span class="rl burger-only">${ROLES[r].n}</span>`:''}<span class="pt">${S.page}</span></span></div><div class="hd-r"><button type="button" class="me" data-profile aria-label="Mi cuenta, ${NAME}"><span class="av">${INI}</span><span class="me-t"><b>${NAME}</b><small>Mi cuenta</small></span></button>${thI}<button type="button" class="ib" aria-label="Notificaciones">${ic('bell')}</button></div></div></header>
 <main id="main" tabindex="-1">${pageHTML(r)}</main></div></div>
 ${S.drawer?`<div class="scrim" data-close></div><aside class="drawer" id="drawer" role="dialog" aria-modal="true" aria-label="Menú"><div class="sb-top"><div>${brand}${roleControl(r,true)}</div><button type="button" class="x" data-close aria-label="Cerrar menú">${ic('x')}</button></div><nav class="nav" aria-label="Menú móvil">${navHTML(r)}</nav><div class="sb-foot">${th}${out}</div></aside>`:''}`;
}
function render(){
 const keep=$('main')?.scrollTop||0;
 $('#frame').innerHTML=(S.view==='pick'?pickHTML():appHTML())+(S.toast?`<div class="toast" role="status">${S.toast}</div>`:'')+(S.confirm?`<div class="scrim" style="z-index:79"></div><div class="dlg" role="alertdialog" aria-modal="true" aria-labelledby="dg"><h2 id="dg">Tenés cambios sin guardar</h2><p>Si cambiás a ${ROLES[S.confirm].n} salís de esta pantalla y se pierden. ¿Querés cambiar igual?</p><div class="acts"><button type="button" class="btn" data-stay>Quedarme acá</button><button type="button" class="btn dng" data-force>Cambiar sin guardar</button></div></div>`:'');
 if(S.theme)document.documentElement.setAttribute('data-theme',S.theme);
 $('#frame').style.setProperty('--w',S.w);
 const m=$('main');if(m)m.scrollTop=keep;
 $('#url').textContent=path();
 document.querySelectorAll('[data-n]').forEach(b=>b.setAttribute('aria-pressed',+b.dataset.n===S.n));
 document.querySelectorAll('[data-view]').forEach(b=>b.setAttribute('aria-pressed',b.dataset.view===S.view));
 document.querySelectorAll('[data-theme-set]').forEach(b=>b.setAttribute('aria-pressed',(dark()?'dark':'light')===b.dataset.themeSet));
 document.querySelectorAll('[data-w]').forEach(b=>b.setAttribute('aria-pressed',b.dataset.w===S.w));
 document.querySelectorAll('[data-dirty]').forEach(b=>b.setAttribute('aria-pressed',S.dirty));
}
let tt;function toast(m){S.toast=m;clearTimeout(tt);tt=setTimeout(()=>{S.toast=null;render()},3500)}
function doSwitch(r){
 S.role=r;S.page='Inicio';S.menu=false;S.roleOpen=false;S.drawer=false;S.dirty=false;S.confirm=null;S.loading=true;
 toast(`Ahora estás como ${ROLES[r].n}`);render();
 setTimeout(()=>{S.loading=false;render();$('#h1')?.focus()},450);
}
function tryEnter(r){S.role=r;S.view='app';S.page='Inicio';S.dirty=false;render();$('#h1')?.focus()}
document.addEventListener('click',e=>{
 const t=e.target.closest('[data-n],[data-view],[data-theme-set],[data-w],[data-dirty],[data-deeplink],[data-enter],[data-switch],[data-menu],[data-roletoggle],[data-go],[data-burger],[data-close],[data-theme-toggle],[data-profile],[data-stay],[data-force],[data-noop],[data-skip]');
 if(!t){if(S.menu&&!e.target.closest('.menu')){S.menu=false;render()}return}
 const d=t.dataset;if(t.tagName!=='INPUT')e.preventDefault();
 if(d.n){S.n=+d.n;if(!roles().includes(S.role))S.role=roles()[0]}
 else if(d.view){S.view=d.view;if(d.view==='app'&&!S.role)S.role=roles().includes('docente')?'docente':roles()[0];S.menu=false}
 else if(d.themeSet)S.theme=d.themeSet;
 else if(d.themeToggle!==undefined)S.theme=dark()?'light':'dark';
 else if(d.w){S.w=d.w;S.drawer=false}
 else if(d.dirty!==undefined){S.dirty=!S.dirty}
 else if(d.deeplink!==undefined){if(multi()&&S.view==='app'){const o=roles().find(x=>x!==S.role&&x!=='alumno')||roles().find(x=>x!==S.role);S.role=o;S.page=o==='preceptor'?'Alumnos':'Mis comisiones';S.menu=false;toast(`Entraste como ${ROLES[o].n} para abrir ese enlace`)}}
 else if(d.enter){tryEnter(d.enter);return}
 else if(d.switch){if(d.switch===S.role){S.menu=false;S.roleOpen=false}else if(S.dirty){S.confirm=d.switch;S.menu=false}else{doSwitch(d.switch);return}}
 else if(d.force!==undefined){doSwitch(S.confirm);return}
 else if(d.stay!==undefined){S.confirm=null}
 else if(d.menu!==undefined){S.menu=!S.menu}
 else if(d.roletoggle!==undefined){S.roleOpen=!S.roleOpen}
 else if(d.go){S.page=d.go;S.drawer=false;S.menu=false}
 else if(d.profile!==undefined){S.page='Mi perfil'}
 else if(d.burger!==undefined){S.drawer=true}
 else if(d.close!==undefined){S.drawer=false}
 else if(d.skip!==undefined){setTimeout(()=>$('#main').focus(),0);return}
 render();
 if(d.menu!==undefined&&S.menu)document.querySelector('.menu .mi')?.focus();
 if(d.burger!==undefined)$('.drawer .x')?.focus();
 if(d.go||d.profile!==undefined)$('#h1')?.focus();
 if(S.confirm)$('[data-stay]')?.focus();
 if(d.stay!==undefined)(document.querySelector('[data-menu]')?.offsetParent?document.querySelector('[data-menu]'):document.querySelector('[data-burger]'))?.focus();
 if(d.roletoggle!==undefined)$('[data-roletoggle]')?.focus();
});
document.addEventListener('change',e=>{
 if(e.target.name==='rol'){S.sel=e.target.value;render();document.querySelector(`input[value="${S.sel}"]`).focus()}
 if(e.target.matches('[data-remember]'))S.remember=e.target.checked;
 if(e.target.matches('[data-ask]')){S.remember=!e.target.checked;render()}
});
document.addEventListener('keydown',e=>{
 if(e.key==='Escape'){if(S.confirm){S.confirm=null;render();return}if(S.menu){S.menu=false;render();document.querySelector('[data-menu]')?.focus()}else if(S.drawer){S.drawer=false;render();document.querySelector('[data-burger]')?.focus()}}
 const mi=[...document.querySelectorAll('.menu .mi')];
 if(S.menu&&mi.length&&(e.key==='ArrowDown'||e.key==='ArrowUp')){e.preventDefault();const i=mi.indexOf(document.activeElement);mi[(i+(e.key==='ArrowDown'?1:-1)+mi.length)%mi.length].focus()}
 if(e.key==='Tab'&&S.confirm){const f=[...document.querySelectorAll('.dlg button')];const i=f.indexOf(document.activeElement);if(e.shiftKey&&i<=0){e.preventDefault();f[f.length-1].focus()}else if(!e.shiftKey&&i===f.length-1){e.preventDefault();f[0].focus()}}
 if(e.key==='Tab'&&S.drawer&&!S.confirm){const f=[...document.querySelectorAll('.drawer button,.drawer a')];if(!f.length)return;const i=f.indexOf(document.activeElement);if(e.shiftKey&&i<=0){e.preventDefault();f[f.length-1].focus()}else if(!e.shiftKey&&i===f.length-1){e.preventDefault();f[0].focus()}}
});
render();
</script>
```
