---
estado: mockup en revisión
gate: G1 (paquete P5, spec 26-A)
artifact: https://claude.ai/artifact/N32FizFk23qrRRaXBSQPpc
html: html/Shell dirección B.html
---

# Shell dirección B

Mockup del shell (sidebar, header, campana, tema, drawer móvil) en Dirección B. Tokens literales de `tokens-b.css` (origin/develop). Aprobación pendiente de Gabriel.

## Qué muestra
- Sidebar plano de alto completo con borde derecho, nav con scroll propio y pie fijo (Opciones solo Alumno, Cerrar sesión).
- Header barra plana full-width con borde inferior, interior limitado a 1200px.
- Ítem activo: fondo `--nav-indicator-bg`, texto `--nav-active-fg`, peso 700 y barra izquierda de 3px.
- Campana con badge (9+), popover con avisos, vacío y error con Reintentar.
- Cambio de tema claro/oscuro; en móvil el switch pasa al pie del drawer.
- Móvil 390px: hamburguesa 44px, título de página, avatar, campana; drawer con overlay, Esc, foco atrapado y devolución de foco.
- Herramientas de revisión (fuera del chrome): rol Director/Alumno, tema, ancho, menú agrupado/plano, estado de campana.

## Componentes a usar
`RoleShell`, `Sidebar`, `TopHeader`, `MobileMenu`, `NotificationBell`, `ThemeToggle`, `SkipToContent`, `InstitutionBrand`. Variante Tailwind `design-b:` solo en lo estructural (padding de `main`, header full-width).

## Decisiones pendientes de Gabriel
1. Menú del Director: agrupado con encabezados (propuesto) o plano como hoy.
2. Avatar a `/perfil` y "Opciones" (Alumno) conviven: ¿se queda uno o se renombra a "Mi cuenta"?
3. Título de página en el header móvil (nuevo; hoy muestra el rol).
4. Tema al pie del drawer en móvil (hoy está en el header).
5. Sacar el pulso permanente del badge en B.
6. Faltan variantes Administrativo/Docente/Preceptor y facturación OFF.

## Revisión ux-advisor
**Previa (alto):** 19 ítems planos superan Miller/Hick, agrupar con encabezados estáticos (incorporado); móvil mostraba el rol y no la página (incorporado); dos caminos a perfil/Opciones (pendiente, decisión 2); contraste del activo solo con color, sumar barra 3px (incorporado). Medio: quitar `badge-pulse`, header alineado a 1200px, mover tema al drawer, targets 44px (incorporados). Bajo: aria del drawer y foco (incorporado), herramientas de revisión rotuladas (incorporado).

**Terminado:** corregido scroll del drawer (nav visible), foco atrapado y devuelto, skip link, badge con dimensiones únicas, ellipsis en nombre largo, `<span>` en vez de `<p>` dentro de botón, breadcrumb quitado en primer nivel, código muerto. Sin corregir y a considerar en el código real: `ul/li` con `aria-labelledby` para los grupos, `--on-danger`, toast/live region en "Marcar todas como leídas", drawer del Director largo (8 de 18 ítems visibles en un frame de 600px; evaluar grupos colapsables o buscador), "Plano (hoy)" sin efecto en Alumno, variantes de rol faltantes.
Nota: el segundo revisor leyó una worktree con `roleMenu.js` desactualizado (13 ítems, sin `tokens-b.css`); el mockup usa `origin/develop` (Director 18 visibles, `corridas-de-facturacion` oculto).
