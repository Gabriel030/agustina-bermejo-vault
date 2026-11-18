---
proyecto: agustina-bermejo-app
tipo: spec técnica
estado: lista para implementar
épica: "[[Épica 9 - Gestión de personas]]"
spec funcional: "[[Spec funcional - Acciones en el legajo]]"
depende de: "[[Fase 9.2 - Padrón de alumnos/Spec técnica - Padrón de alumnos]]"
---

# Spec técnica — Acciones en el legajo

## Contexto verificado

| Artefacto | Archivo | Observación |
|---|---|---|
| `POST /students/{id}/withdraw` | `identity/controller/StudentController.java` | PRECEPTOR o ADMINISTRATIVO. Body: `WithdrawStudentRequest` (reason: WithdrawalReason NotNull, detail: String nullable) |
| `WithdrawStudentService` | `identity/usecase/student/WithdrawStudentService.java` | Setea `person.status = DELETED` (no INACTIVE). Setea `withdrawalReason` y `withdrawalDetail` |
| `WithdrawalReason` | `identity/entity/WithdrawalReason.java` | `ABANDONO`, `CAMBIO_CARRERA`, `OTRO` |
| `POST /students/{id}/reset-password` | `identity/controller/StudentController.java` | PRECEPTOR o ADMINISTRATIVO. Responde 202. Llama `requestPasswordResetUseCase.requestReset(email)` |
| `ResetStudentPasswordService` | `identity/usecase/student/ResetStudentPasswordService.java` | Llama `RequestPasswordResetUseCase` — mismo mecanismo que el reset de contraseña del usuario propio |

## Decisiones tomadas

1. **`status=DELETED` es el estado de baja, no `INACTIVE`**: `WithdrawStudentService` pone `DELETED`, no `INACTIVE`. La [[Fase 9.2 - Padrón de alumnos/Spec técnica - Padrón de alumnos|spec técnica de 9.2]] dice que el tab "Bajas" filtra por `status=INACTIVE` — **esto hay que corregirlo en la implementación de 9.2**: el query del tab Bajas debe usar `status=DELETED`. Si se quiere separar "baja lógica reversible" de "baja definitiva", habría que cambiar el service para usar `INACTIVE`. Por ahora se documenta como está en el código y se usa `DELETED`. Ver sección Deuda técnica.

2. **Sin nuevos endpoints**: todo el backend necesario existe. Esta fase es solo frontend.

3. **Invalidación de sesiones pendiente**: cuando un alumno se da de baja, sus `RefreshToken`s activos no se revocan. Esto significa que el alumno podría seguir usando la app hasta que el token expire. Se documenta como deuda técnica — la solución requiere llamar `RevokeAllSessionsUseCase` (de Fase 9.1) en `WithdrawStudentService`.

4. **Mutaciones con `invalidateQueries`**: al completar cualquiera de las dos acciones, el frontend invalida la query del legajo (`['alumno', studentId]`) y la del listado (`['alumnos', ...]`) para que los datos se recarguen.

## Deuda técnica documentada

- **Estado de baja**: `WithdrawStudentService` usa `DELETED` pero la semántica de la app (y el tab de Bajas del listado) usa `INACTIVE` para "baja lógica reversible". Si la institución necesita reactivar un alumno en el futuro, `DELETED` no lo permite sin una migración de datos. Decisión pendiente: ¿cambiar el service para usar `INACTIVE`? Esto requiere coordinación con el filtro de bajas en el listado.
- **Invalidación de sesiones al dar de baja**: `WithdrawStudentService` no revoca los `RefreshToken`s activos del alumno. Hay que agregar una llamada a `RevokeAllSessionsUseCase` (a definir en 9.1) después de setear el status.

## Diseño técnico — Frontend

Sin nuevos archivos de página. Todo se agrega dentro de `features/gestion-personas/pages/LegajoAlumno.jsx` (o un componente hijo de acciones).

```
features/gestion-personas/
  components/
    DarDeBajaModal.jsx       — modal con select de motivo + textarea detalle
    ResetPasswordModal.jsx   — modal de confirmación simple
  hooks/
    useAccionesLegajo.js     — mutations para withdraw y reset-password
```

**`useAccionesLegajo.js`:**

```js
export const useWithdrawStudent = (studentId) =>
  useMutation({
    mutationFn: ({ reason, detail }) =>
      api.post(`/students/${studentId}/withdraw`, { reason, detail }),
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['alumno', studentId] });
      queryClient.invalidateQueries({ queryKey: ['alumnos'] });
    },
  });

export const useResetStudentPassword = (studentId) =>
  useMutation({
    mutationFn: () => api.post(`/students/${studentId}/reset-password`),
  });
```

**`DarDeBajaModal`:**
- Select con opciones: `{ ABANDONO: 'Abandono', CAMBIO_CARRERA: 'Cambio de carrera', OTRO: 'Otro' }`.
- Botón "Confirmar baja" deshabilitado si no se eligió motivo.
- Botón rojo, estilo destructivo (variante `destructive` de shadcn Button).

**Visibilidad de botones:**
- Ambos botones visibles solo si el rol del usuario autenticado es PRECEPTOR o ADMINISTRATIVO.
- "Dar de baja" oculto además si `student.status === 'DELETED'` (ya dado de baja).

## Tests

### Integración (backend — ya existentes, verificar que pasan)

1. `POST /students/{id}/withdraw` con motivo válido → 204, `person.status = DELETED`, `withdrawalReason` y `withdrawalDetail` guardados.
2. `POST /students/{id}/withdraw` sin motivo → 400.
3. `POST /students/{id}/withdraw` con id inexistente → 404.
4. `POST /students/{id}/withdraw` como DIRECTOR → 403.
5. `POST /students/{id}/reset-password` → 202, email enviado.
6. `POST /students/{id}/reset-password` con id inexistente → 404.

### Frontend (smoke)

- `LegajoAlumno` como PRECEPTOR muestra los botones "Dar de baja" y "Resetear contraseña".
- `LegajoAlumno` como DIRECTOR no muestra ninguno de los botones.
- `LegajoAlumno` de alumno con `status=DELETED` no muestra "Dar de baja".
- Al confirmar la baja, la query `['alumno', id]` se invalida (se recarga el legajo).
- El botón "Confirmar baja" está deshabilitado sin motivo seleccionado.

## Alcance explícito

**Incluido:**
- Modal de baja: select de motivo (ABANDONO/CAMBIO_CARRERA/OTRO) + textarea detalle opcional + confirmación destructiva.
- Modal de reset de contraseña: confirmación simple + toast de confirmación.
- Lógica de visibilidad de botones según rol y estado del alumno.
- `invalidateQueries` de legajo y listado al completar cada acción.

**Excluido:**
- Invalidar sesiones activas al dar de baja (deuda técnica).
- Reactivar un alumno dado de baja.
- Dar de baja al personal (Fase 9.5).

## Verificación

- [ ] Botones de acción visibles para PRECEPTOR, invisibles para DIRECTOR
- [ ] Botón "Dar de baja" invisible cuando `student.status === 'DELETED'`
- [ ] `POST /students/{id}/withdraw` con `reason=ABANDONO` y sin detalle → 204
- [ ] `POST /students/{id}/withdraw` sin reason → 400 (validación @NotNull)
- [ ] `POST /students/{id}/reset-password` → 202
- [ ] Al confirmar baja: el alumno ya no aparece en el tab "Activos" del listado (query invalidada)
- [ ] Al confirmar baja: el legajo muestra el motivo de baja (query invalidada y recargada)
