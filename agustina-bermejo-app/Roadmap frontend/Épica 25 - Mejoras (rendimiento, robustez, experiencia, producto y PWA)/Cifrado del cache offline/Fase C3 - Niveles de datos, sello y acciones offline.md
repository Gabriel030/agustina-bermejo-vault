---
proyecto: agustina-bermejo-app
tipo: fase (spec técnica+funcional)
estado: borrador 7-nov-2026
tamaño: ~75k tokens, recurso Vitest
---

# Fase C3 - Niveles de datos, sello y acciones offline

Plan: [[Plan de implementación - Cifrado del cache offline]] (tabla de niveles y reglas de datos desactualizados).

## 1. Depende de
C1 (cifrado en producción) y C2 (endpoint). Mockup liviano con `ux-advisor` del sello "Actualizado hace X" en todos los bloques (el aprobado "PWA · Piezas visibles" lo tiene solo en Notificaciones). Sin resolver al terminar: N3/N4 (C4).

## 2. Flujos y criterios
1. Dado alumno sin red, cuando abre Inicio, entonces ve sus comisiones con horario y el sello "Actualizado hace 3 h".
2. Dado el regreso de la red, cuando se refresca, entonces el sello pasa por "Actualizando..." y luego al nuevo tiempo.
3. Dado sin red, cuando intenta justificar una inasistencia o inscribirse, entonces el botón está deshabilitado con motivo visible.
4. Dado un dato mayor a 24 h, entonces no se muestra.
5. Dada Cuenta corriente sin red, entonces dice que necesita conexión y no muestra montos.
6. Asistencia (N2): porcentaje, riesgo y estado por fecha, sin motivos de justificación.

## 3. Patrón
**Template Method liviano** en un helper `offlineQuery(level, options)` que fija `meta: { offline: true, offlineLevel }` y `staleTime`, para que ningún hook marque offline a mano. **Adapter** en `queryFn` para N2 (recorta campos antes de que lleguen al cache). Reutiliza el Decorator de C1.

## 4. Diseño
- `features/schedule/hooks/useMySchedule.js` (`['me','schedule']`, N1) sobre el endpoint de C2.
- `features/attendance/hooks/useMyAttendanceSummary.js` (N2) con recorte por whitelist de campos en `queryFn`.
- `components/offline/StaleStamp.jsx` (reutiliza `Badge`/token existente según `docs/context/components.md`, a confirmar): props `dataUpdatedAt`, `isFetching`; usa `useOnlineStatus` de `src/pwa`.
- Botones de mutación: wrapper `OfflineAwareButton` o prop `disabled` con `useOnlineStatus`.
- Guard test: pasa de lista cerrada de 2 archivos a lista cerrada de los hooks N0-N2 más prohibición dura de `billing|evaluation|graduation` y de persistir `/me/section-enrollments`.
- Confirmar con test que `dataUpdatedAt` se conserva al hidratar (no verificado).

## 5. Backend / migración
Ninguno.

## 6. Tests
`staleStampShowsRelativeAgeAndFetchingState`, `offlineHookMarksLevelAndIsWhitelisted`, `attendanceSummaryDropsJustificationReason`, `scheduleQueryNeverIncludesFinalScore`, `mutationButtonsAreDisabledOffline`, `expiredCacheIsNotRendered`, `billingScreenShowsNeedsConnectionOffline`, guard `billingAndGradesQueriesAreNeverMarkedOffline` (se mantiene), `onlyWhitelistedHooksAreMarkedOffline` (actualizado).

## 7. Verificación
`cd frontend && npm run lint && npm run test && npm run build`; prueba manual con modo avión en 390 px; revisar IndexedDB: tras login de alumno no hay claves de facturación en el blob (descifrar en consola de test, no en producción).
