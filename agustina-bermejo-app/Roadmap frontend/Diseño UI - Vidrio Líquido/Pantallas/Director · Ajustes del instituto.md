---
proyecto: agustina-bermejo-app
tipo: mockup de pantalla
pagina: Ajustes del instituto
rol: Director
archivo original: DirectorAjustesDelInstituto.html
artifact: https://claude.ai/artifact/S4wCXNGgWVgp9sqxmvZufx
diseño: Vidrio Líquido 2.0
estado: mockup aprobado (6-nov, "ok" del usuario; nombre Ajustes del instituto; sin guard de cambios sin guardar)
---

# Director · Ajustes del instituto

Pantalla del Director para `GET/PUT /institution/academic-settings` (spec 28A-1, PRs #636 y #642): plazo para justificar inasistencias (`justificationDeadlineBusinessDays`, 0-60, días hábiles, D-L2-13), plazo para configurar la evaluación (`evaluationConfigDueDays`, 1-120, días corridos desde el inicio del período, D-L2-04) y avisos no urgentes por email (`announcementEmailEnabled`).

## Decisión de nombre y menú

- Título "Ajustes del instituto" (no "Ajustes académicos"): el switch de email es de avisos, no académico (hallazgo ux-advisor). Dos bloques en la misma card: **Académico** y **Avisos**. **A confirmar por Gabriel.**
- Menú Director (`roleMenu.js`, `director`): ítem nuevo `{ slug: 'ajustes-del-instituto', label: 'Ajustes del instituto', icon: SlidersHorizontal }` justo después de `esquemas-evaluacion` (cierra el bloque académico, antes de facturación). Se agrega a `ROLE_MENU.director`, que alimenta `pagesFor` (RUTAS/`roleConfig.js`) y el menú. Los demás roles solo leen por API.

## Flujo

Paso 1 "Cambios" (inputs numéricos con sufijo, Switch, Modificado por fila) con barra sticky "N cambios sin guardar" + Descartar + **Revisar cambios** (gradient). Paso 2 "Confirmar": tabla Hoy / Nuevo / Diferencia (filas sin cambios atenuadas; cards bajo 640px) + Volver + **Confirmar y guardar** (gradient). Toast "Ajustes guardados". Estados: Skeleton y error con Reintentar (selector en la barra de mockup). Validación inline al escribir/blur, sin clamp silencioso; rango visible bajo cada campo.

## Responsive

1440: sidebar fijo 232px + contenido máx. 880px. Bajo 1024px: sidebar oculto, hamburguesa; drawer 288px con fondo atenuado, botón cerrar, nombre del usuario y Cerrar sesión al pie. Bajo 640px: controles bajo la etiqueta, diff en cards, barra de acciones apilada.

## Componentes a usar

`PageContainer` (title), `Sidebar`/`MobileMenu`, `TopHeader`, `GlassCard`, `Input type=number`, `Switch`, `Stepper`, `Button` (gradient/outline/ghost), `InfoTip` (tooltips), `Skeleton`, `LoadErrorState`, `StatusPill`, `sonner` toast.
**Componente nuevo / a extraer:** `DiffTable` genérica (Hoy / Nuevo / Diferencia no monetaria): hoy `AmountDiffTable` solo formatea Money y `ChangesTable` está interno de `ReminderConfirmStep.jsx:51-74`; subirlo a `src/components/` y que lo consuman reminders y esta pantalla. Guardia de navegación con cambios sin guardar (`useBlocker` + Dialog corto): no existe en el repo, decidir si entra.

## Revisión ux-advisor

**Previa, incorporado:** AmountDiffTable no sirve (Money) -> `DiffTable`; renombrar a "Ajustes del instituto" con bloques Académico/Avisos; `Input` numérico con sufijo en vez de −/+ (patrón `SettingsFields.jsx`); barra sticky tipo `ChangesBar` de Recordatorios; paso 2 también para el switch; etiquetas "Plazo para justificar inasistencias" / "Plazo para configurar la evaluación" / "Avisos no urgentes por email" con sufijos días hábiles/corridos; menú después de Esquemas de evaluación.
**Previa, descartado:** RHF + Zod no se refleja en el mockup (es implementación); el guard de navegación queda como pregunta abierta.
**Posterior, incorporado:** tooltip por click/Escape/clic afuera con botón de 28px (en implementación, `InfoTip`); sin clamp silencioso y rango visible; error de validación solo tras escribir/blur; drawer con `role=dialog`, foco, bloqueo de scroll y padding corregido; pill "N cambios" en accent; `aria-live` en la barra; sin hover de fila en tabla no interactiva; sin breadcrumb de un ítem; input 44px; ícono de error sin campana.
**Posterior, descartado/pendiente:** "Actualizado el X por Y" (requiere dato que el contrato no expone; evaluar en backend); trampa de foco completa del drawer (la resuelve `MobileMenu` real); el Stepper que aparece con el primer cambio queda como en Recordatorios, con salto de layout menor aceptado.

## Código fuente

Ver `html/Director · Ajustes del instituto.html` (HTML completo del Artifact).
