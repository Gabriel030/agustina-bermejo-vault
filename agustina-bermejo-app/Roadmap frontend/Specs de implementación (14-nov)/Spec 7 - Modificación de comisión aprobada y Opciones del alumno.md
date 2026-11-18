---
proyecto: agustina-bermejo-app
tipo: spec funcional + técnica (dos pantallas)
estado: borrador para revisión de Gabriel (14-nov-2026); no codificar sin mockup aprobado
fecha: 2026-11-14
---

# Spec 7 — Pedir modificación de una comisión aprobada, y Opciones del alumno

Parte de [[Specs de implementación (14-nov) - Resumen]].

## 7A. Pedir (y resolver) la modificación de una comisión ya aprobada

### Estado verificado
- Backend (`AcademicOfferingCycleController.java:145-163`): `POST /subject-sections/{id}/modification-request` (`PRECEPTOR`/`ADMINISTRATIVO`, body `ModifySectionRequest {slots: [{classroomId, dayOfWeek, startTime, endTime}]}`, 204); `.../approve` (`DIRECTOR`, 204); `.../reject` (`DIRECTOR`, body `{reason}`, 204). `PendingModificationInfo {replacesSchedule, requestedAt, slots}` viaja en las comisiones.
- Front: solo se **muestra** "Modificación pendiente" (`PreceptorDetalleCarrera.jsx:55`, `PreceptorDetalleCurso.jsx:112` por `seccion.pendingApproval`). Ninguna llamada a `modification-request` en `frontend/src`: **faltan los tres botones** (pedir, aprobar, rechazar). Confirmado: el inventario tiene razón.
- Qué reemplaza `replacesSchedule` y qué se puede modificar (solo horario/aula) no se verificó más allá del DTO.

### Rol y problema
Preceptor/Administrativo necesita cambiar horario o aula de una comisión de un ciclo **ya aprobado** (aula rota, docente que cambia de turno) sin rehacer el ciclo; Director aprueba o rechaza con motivo.

### Flujo
1. Preceptor, en el detalle de la comisión (ciclo aprobado): botón "Pedir modificación" -> Sheet con los horarios actuales y editor de franjas (día, desde, hasta, aula) reutilizando `ClassroomModuleSelector` y `classroomModules.js` del wizard de ciclo. Paso 2: tabla Hoy / Nuevo y conflictos (usar `GET /academic-offering-cycles/{id}/conflicts` ya existente si aplica). Enviar.
2. La comisión muestra la pastilla "Modificación pendiente de aprobación" ya existente más un detalle: lo pedido (`PendingModificationInfo`) y fecha.
3. Director, en Aprobaciones (`DirectorAprobaciones`): nueva pestaña/tarjeta "Modificaciones de comisión" con Hoy / Propuesto; "Aprobar" o "Rechazar" (`ModalMotivo` con motivo obligatorio). Al resolver se invalida la oferta.
4. Preceptor ve el resultado (aprobada/rechazada con motivo) en la comisión y en notificaciones (verificar si el backend emite evento; no verificado).

### Pantallas y componentes
`Sheet` + `Stepper` + `ChangesTable` + `ClassroomModuleSelector` (reuso), `ModalMotivo` [director] para el rechazo, `StatusPill`, `EmptyState`, `toast`. Hook `useSectionModificationRequest` en `features/academic-structure/hooks/`. La bandeja del director sigue el patrón de la bandeja de ciclos existente (`DirectorAprobaciones`). Un solo pedido abierto por comisión: deshabilitar el botón si `pendingApproval` (tooltip "Ya hay un pedido pendiente").

### Vacíos y errores
Pedido sin cambios reales: validar en cliente. Conflicto de aula/horario: mostrar conflictos antes de enviar y el 409 traducido. Otro pedido pendiente: 409. Comisión con clases ya dadas o alumnos inscriptos: pregunta 1.

### Permisos
Pedir: `PRECEPTOR`, `ADMINISTRATIVO`. Resolver: `DIRECTOR`. Docentes y alumnos solo ven el estado final.

### Pruebas
- Dado ciclo aprobado sin pedido, cuando el preceptor envía un horario válido, entonces 204 y aparece "Modificación pendiente".
- Dado pedido pendiente, el botón de pedir está deshabilitado.
- Dado el director aprueba, entonces la comisión muestra el horario nuevo y desaparece la pastilla.
- Dado el director rechaza sin motivo, entonces no se envía; con motivo, 204 y el preceptor ve el motivo.
- Dado conflicto de aula, entonces se advierte antes de enviar.

### Decisiones abiertas
1. ¿Qué pasa con las clases futuras y la asistencia ya tomada al aprobar? Recomendación: verificar el use case `ApproveSectionModification` y documentar antes del mockup.
2. ¿Se permite pedir cambios de docente o cupo, o solo horario/aula? El contrato solo acepta `slots`; recomendación: no ampliar.

### Esfuerzo y prioridad
**M**. **Prioridad media-alta**: sin los botones, `pendingApproval` es código muerto y una comisión aprobada es inmodificable en la práctica; es un hueco que el instituto notará en el primer cuatrimestre.

## 7B. Opciones del alumno (`/alumno/opciones`)

### Estado verificado
- El menú del alumno tiene "Opciones" (`routes/roleMenu.js:35`) sin pantalla: `menuAccess.test.jsx:18` fija `hasRealScreen('alumno','opciones') === false` y `roleMenu.test.jsx:7` lo lista como pantalla pendiente (cae en `Placeholder`). El Índice ya lo marca pendiente (Épica 28).
- **No hay backend específico de "opciones".** Lo que sí existe y hoy está disperso: Mi perfil con matriz de notificaciones (`NotificationMatrix`, identity), cambio de contraseña, `ThemeToggle`, y a nivel institución `GET /me/payment-methods`. No se verificó qué más se imaginaba en esta pantalla.

### Problema y propuesta
Un ítem de menú sin destino confunde. Propuesta mínima y **sin endpoints nuevos**: "Opciones" = página con secciones que **enlazan o incrustan** lo que ya existe: Apariencia (tema claro/oscuro, `ThemeToggle`), Notificaciones (`NotificationMatrix`), Seguridad (cambiar contraseña), Cerrar sesión. Componentes: `PageContainer`, `GlassCard`, `Tabs variant="segmented"` o secciones apiladas, `Switch`, `Button`.

### Decisiones abiertas
1. **¿Se construye una pantalla nueva o se quita el ítem del menú y se deja Mi perfil como único lugar?** Recomendación: quitar "Opciones" y sumar "Apariencia" a Mi perfil; evita una "segunda forma de hacer lo mismo" (criterio de diseño del proyecto) y cuesta casi nada.
2. Si se mantiene: ¿qué otras opciones se esperan (idioma, accesibilidad, privacidad/baja de cuenta)? Preguntar a Gabriel; no inventarlas.

### Pruebas
Dado el menú del alumno, no existen ítems que lleven a `Placeholder` (ajustar `roleMenu.test.jsx`); si se mantiene la página: cambiar tema persiste, la matriz guarda, cambiar contraseña valida.

### Esfuerzo y prioridad
**S** (quitar el ítem: XS). **Prioridad baja**: higiene de navegación, sin impacto funcional.

### Paso previo (7A y 7B)
Mockup Artifact + `ux-advisor` + aprobación de Gabriel antes de codificar.
