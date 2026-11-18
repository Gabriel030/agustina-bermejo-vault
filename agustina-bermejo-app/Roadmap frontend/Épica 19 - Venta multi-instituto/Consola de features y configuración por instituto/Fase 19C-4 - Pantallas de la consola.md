---
proyecto: agustina-bermejo-app
tipo: fase
estado: diseñada (requiere mockups M1, M2, M3, M7 aprobados antes de codificar)
---

# Fase 19C-4 — Pantallas de la consola

Plan: [[Plan de implementación - Consola de features]]. Flujo de diseño: `docs/context/frontend.md` §Flujo de diseño; todo pasa por `ux-advisor`; mockups como Artifact con `vidrio-liquido-mockup`; tablas con TanStack v8, montos sin `font-mono`, poco texto.

## Depende de
19C-1 (API `/platform`, `/me/modules`), 19C-2 (`/institute-settings`, `/me/payment-methods`), 19C-3 (modos). El asistente de paso a completo (M2) llega con 19C-5c. Queda abierto: la consola central futura reutilizará los mismos hooks apuntando a otra base URL.

## Flujos y criterios
- Dado `PLATFORM_ADMIN`, cuando entra, entonces ve "Plataforma" en el menú con: features del instituto (modo de facturación, plugins), auditoría. Dado cualquier otro rol, entonces la ruta no existe (redirige) y el backend responde 403.
- Dado un cambio de modo o de plugin, cuando confirma, entonces la pantalla muestra la tabla **Hoy / Nuevo / Diferencia** y exige motivo antes de aplicar (regla de pantallas de cambio); un 409 de preflight lista los bloqueos con link a cada uno.
- Dado `PLATFORM_ADMIN`, cuando entra a "Plataforma", entonces es el único que ve controles para prender o apagar módulos (facturación en modo, avisos de facturación, importación externa). Ningún otro rol ve esos controles, y el director no tiene ningún switch de activación de módulos.
- Dado el director, cuando abre "Medios de pago y avisos", entonces ve la configuración interna del módulo ya habilitado (no es activación): un switch por medio, deshabilitado con tooltip "No incluido en tu plan" si la plataforma no lo habilita, y el switch de notificaciones de facturación. Confirmado por Gabriel 31-oct-2026: el director configura dentro del módulo habilitado; solo PLATFORM_ADMIN prende/apaga módulos.
- Dado cualquier rol, cuando carga la app, entonces los menús y rutas de un módulo apagado se ocultan según `GET /me/modules` (efectivo, ya combinado); el front no decide la activación, solo la refleja.
- Dado `billing.mode=OFF`, entonces desaparecen "Pagos", facturación, estado de cobranza, tablero financiero y analytics-financiero del menú y de las rutas; dado `MIRROR`, "Pagos" del alumno muestra la vista espejo (19C-5b).
- Dado un medio apagado, el paso de pago no lo ofrece y muestra "No disponible" (M7); si igual se fuerza la llamada, el error 409 se muestra legible.

## Paquetes
**C4a (~70k): consola de plataforma (única pantalla que activa módulos, solo `PLATFORM_ADMIN`) + hook `useModules` + ocultamiento de menús y rutas** (rutas protegidas por flags, invalidación al volver a la pestaña). **C4b (~60k, ajustar tamaño: el alcance del director cambió): sección del director solo para configuración interna de un módulo ya habilitado y estados "no disponible" en los pasos de pago.** Confirmado por Gabriel 31-oct-2026: el director configura dentro del módulo habilitado; solo PLATFORM_ADMIN prende/apaga módulos. Componentes: reutilizar `Switch`, `Card`/StatCard, tabla de cambio Hoy/Nuevo/Diferencia de V2-14a-2 (#328), `Dialog` de confirmación; componente nuevo solo si `docs/context/components.md` no cubre el tab segmentado de modos (se justifica en el mockup).

## Patrón de diseño usado
Hook de contexto (`ModulesProvider`) como única fuente de verdad del front; guardia declarativa `<RequireModule>` en el ruteo; reutiliza el patrón de pantalla de cambio en dos pasos.

## Tests
Vitest + Testing Library: `hidesBillingMenuWhenModeIsOff`, `showsMirrorViewForStudentWhenModeIsMirror`, `redirectsNonPlatformAdminFromPlatformRoutes`, `disablesDirectorSwitchWhenPlatformDisablesMethod`, `showsDiffTableBeforeApplyingModeChange`, `listsBlockersOnPreflightConflict`, `hidesPaymentMethodButtonWhenUnavailable`. E2E selectivo (Playwright si el repo lo usa en el flujo): director apaga transferencia y el alumno ya no la ve.

## Verificación
`npm run lint`, tests del front, recorrido manual con los usuarios demo de cada rol y los tres modos.

Actualizado 31-oct-2026: solo PLATFORM_ADMIN activa módulos (decisión de Gabriel)
