---
proyecto: agustina-bermejo-app
tipo: spec funcional + técnica (pantalla)
estado: borrador para revisión de Gabriel (14-nov-2026); no codificar sin mockup aprobado
fecha: 2026-11-14
---

# Spec 5 — Configurar franjas horarias (Mañana / Tarde / Noche)

Parte de [[Specs de implementación (14-nov) - Resumen]].

## 1. Estado verificado
- `GET /shift-ranges` (`isAuthenticated()`) devuelve `ShiftRangeResponse[] {shift: MORNING|AFTERNOON|EVENING, startTime, endTime}`; `PUT /shift-ranges` (solo `DIRECTOR`) recibe `{ranges: ShiftRangeRequest[]}` con máximo 3 elementos, y devuelve la lista (`ShiftRangeController.java:27,33`).
- No hay llamada a `/shift-ranges` en `frontend/src`. Existe `features/academic-structure/lib/shifts.js`, usado por Oferta y Calendario: **verificar si trae horarios fijos en el código** (no se leyó); si es así, hoy el turno de una comisión se deriva de constantes y no de lo que configure el Director.
- No se verificó qué reglas valida el backend (solapes, rango válido, cobertura del día): leer `UpdateShiftRangesService` antes de la pantalla.

## 2. Rol y problema
Director. Cada instituto define cuándo termina la mañana y arranca la tarde/noche. Esas franjas clasifican las comisiones por turno (filtros, sugerencias de horario). Hoy no se pueden cambiar sin tocar código.

## 3. Flujo
Ajustes del instituto (ruta junto a Calendario académico/Años lectivos) > "Turnos": tres filas (Mañana, Tarde, Noche) con hora desde/hasta, editables; vista previa de línea de tiempo 00-24 con las tres franjas; "Guardar" habilitado solo si hay cambios y no hay error. Antes de guardar, si existen comisiones cuyo turno cambiaría, aviso "N comisiones cambian de turno" (ver pregunta 2). Confirmación en 2 pasos Hoy / Nuevo.

## 4. Pantallas y componentes
Una sola página `DirectorTurnos` (features/academic-structure). `GlassCard`, `Input type="time"`, `ChangesTable` (Hoy/Nuevo), `Button gradient loading`, `EmptyState` (sin franjas), `Skeleton`, `toast`; guardia de cambios sin guardar `UnsavedChangesGuard` (ya en la feature). Línea de tiempo: componente nuevo chico dentro de la feature (barra segmentada con tokens, no usar Recharts). Hook `useShiftRanges` / `useUpdateShiftRanges`. Los demás roles solo leen (`GET`) a través de `shifts.js`.

## 5. Vacíos y errores
Sin franjas configuradas: valores por defecto del backend o `EmptyState` con "Definí las franjas" (verificar qué devuelve el GET en un instituto nuevo). Solapes o huecos: validación local con mensaje por fila + error 400 traducido del servidor. `PUT` falla: toast y se mantiene la edición.

## 6. Permisos
Editar: `DIRECTOR`. Leer: cualquier usuario autenticado. Ocultar la acción de editar a los demás roles.

## 7. Pruebas
- Dado director con franjas válidas, cuando guarda, entonces 200 y `shifts.js` usa los nuevos valores.
- Dadas franjas solapadas, entonces no se puede guardar y se marca la fila.
- Dado un rol no director, entonces la pantalla es solo lectura o no aparece.
- Dado más de 3 franjas, imposible por diseño (3 filas fijas).

## 8. Decisiones abiertas
1. ¿Las tres franjas son obligatorias o se puede tener solo 2 (instituto sin noche)? El contrato admite 0-3. Recomendación: permitir desactivar una franja con un `Switch`.
2. ¿Cambiar franjas recalcula el turno de comisiones existentes? Verificar si el turno se guarda o se deriva; recomendación: derivarlo siempre, sin migración.

## 9. Esfuerzo y prioridad
**S** (una pantalla, dos endpoints ya hechos). **Prioridad baja-media**: configuración que se toca una vez al implantar el instituto; conviene antes del primer cierre de oferta real pero no bloquea nada.

## 10. Paso previo
Mockup Artifact + `ux-advisor` + aprobación de Gabriel.
