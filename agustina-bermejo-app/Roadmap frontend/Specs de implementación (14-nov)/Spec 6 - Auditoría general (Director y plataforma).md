---
proyecto: agustina-bermejo-app
tipo: spec funcional + técnica (pantalla)
estado: borrador para revisión de Gabriel (14-nov-2026); no codificar sin mockup aprobado
fecha: 2026-11-14
---

# Spec 6 — Pantalla de auditoría general

Parte de [[Specs de implementación (14-nov) - Resumen]].

## 1. Estado verificado
- `GET /audit-log` (solo `DIRECTOR`, `AuditLogController.java:25`) y `GET /platform/audit-log` (`PlatformAuditLogController.java:21`; **no se vio `@PreAuthorize` en el controller**: verificar cómo se restringe al dueño de plataforma, probablemente en la configuración de seguridad por prefijo `/platform`). Ambos con filtros `action`, `entityType`, `entityId`, `page`, `size` y respuesta `PageResponseAuditLogView {items, page, size, totalElements}`.
- `AuditLogView`: `id, action, actorPersonId, actorRole, entityType, entityId, beforeValue, afterValue, reason, occurredAt` (sin nombre del actor: hay que resolver la persona).
- `action` hoy es un enum de 16 valores: alta/baja/reactivación de personal y alumnos, reset y cambio de contraseña, baja o cambio de comisión por personal, y ciclo de la importación de datos (`DATA_IMPORT_*`). Es un enum extensible: el front debe tolerar valores desconocidos.
- En el front solo existe la auditoría de medios de pago (`/institute-settings/audit`) y la de correcciones de notas (`/grade-items/{id}/audit`); ninguna llama a estos dos endpoints.

## 2. Rol y problema
Director: saber quién hizo qué sobre personas e inscripciones (bajas, cambios de comisión, reset de claves, importaciones). Dueño de plataforma: lo mismo para operaciones de plataforma (alta de instituto, módulos, primer director) — qué acciones registra `/platform/audit-log` no se verificó.

## 3. Flujo
Director: Configuración > Auditoría. Tabla paginada (más reciente primero) con filtros: acción (multi-select con etiquetas en castellano), entidad (tipo + id), fecha (si el backend lo soporta; hoy **no hay filtro de fechas ni de actor** en el contrato). Clic en fila abre panel lateral con Antes / Después (JSON formateado de `beforeValue`/`afterValue`) y motivo. Dueño: misma pantalla bajo el layout de plataforma, apuntando al otro endpoint.

## 4. Pantallas y componentes
Un componente compartido `AuditLogPage` (lo usan dos roles -> `components/` o feature `audit`) parametrizado por endpoint. `DataTable` (paginación servidor: hoy el componente pagina en cliente; ver pregunta 2), `ColumnFilter`, `Paginador`, `Sheet` para el detalle, `StatusPill` para rol del actor, `EmptyState`, `Skeleton`. Etiquetas de `action` en un mapa nuevo `lib/auditLabels.js` con fallback al código crudo. Hooks `useAuditLog(params)` con `apiFetch` y `keepPreviousData`.

## 5. Vacíos y errores
Sin eventos: "Todavía no hay actividad registrada". Filtro sin resultados: "Ningún evento coincide" + limpiar filtros. 403: pantalla de acceso denegado estándar. JSON de before/after inválido: mostrar texto plano. Tabla en móvil: `mobileLayout="cards"`.

## 6. Permisos
Director solo ve la de su instituto (el servidor la acota); dueño de plataforma ve la de plataforma. Menú: agregar ítem solo a esos roles.

## 7. Pruebas
- Dado director con eventos, entonces ve la primera página ordenada por fecha desc y puede paginar.
- Dado filtro por acción `STUDENT_WITHDRAWN`, entonces la petición lleva `action=` y la lista se acota.
- Dada acción desconocida en el enum, entonces se muestra el código sin romper.
- Dado rol no autorizado, entonces 403 manejado.
- Datos sensibles: verificar que before/after no expongan contraseñas ni tokens (revisión de seguridad del `AuditTrail`, no verificada).

## 8. Decisiones abiertas
1. ¿Agregar al backend filtros por actor y rango de fechas? Recomendación: sí (S), es lo primero que pide un director para investigar.
2. ¿`DataTable` con paginación de servidor? Recomendación: usar `Paginador` externo y pasar solo la página actual (patrón de Morosos, E29 F).
3. ¿Se resuelve el nombre del actor en el backend (`actorName`)? Recomendación: sí, evita N requests.

## 9. Esfuerzo y prioridad
**M** (dos roles, etiquetas y detalle). **Prioridad media**: es de seguridad/operación (trazabilidad ante un reclamo) y respalda la importación inicial (E29), que ya audita `DATA_IMPORT_*` sin lugar donde verlo.

## 10. Paso previo
Mockup Artifact + `ux-advisor` + aprobación de Gabriel.
