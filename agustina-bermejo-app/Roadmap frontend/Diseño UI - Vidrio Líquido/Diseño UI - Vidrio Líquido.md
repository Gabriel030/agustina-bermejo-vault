---
proyecto: agustina-bermejo-app
tipo: índice de diseño
estado: mockups aprobados, sin implementar
---

# Diseño UI — Vidrio Líquido

Documentación del sistema de diseño elegido para el frontend, y de las 27 pantallas mockeadas hasta ahora. Varias ya están implementadas en `frontend/src/` — para el detalle de componentes reales (no solo el mockup estático), ver [[Componentes - Vidrio Líquido]]. El resto sigue siendo **diseño únicamente**. La spec de implementación (fases, especificaciones técnicas y criterios de aceptación) está en **[[Indice]]**.

Canvas interactivo (fuente de verdad visual, con las 26 pantallas navegables y comentarios): [Gestión educativa · direcciones](https://claude.ai/code/artifact/07025c15-f92a-4dd4-89ae-2d2cf5cf23a3).

Cada nota de pantalla (carpeta `Pantallas/`) ahora tiene una sección **Preview** con un `<iframe>` que renderiza el mockup real (achicado al 50%) directo en la nota — no hace falta abrir el canvas para ver cómo se ve. Si el iframe no carga en tu Obsidian (puede depender de la config de seguridad de "Files & Links"), el HTML standalone que referencia está en `Pantallas/html/` y se puede abrir directo en el navegador.

## Por qué esta dirección

Se evaluaron 3 direcciones visuales — ver [[Dirección A · Vidrio Líquido]], [[Dirección B · Claridad Operativa]], [[Dirección C · Aula Cálida]]. Se eligió **A**, glassmorphism evolucionado: tarjetas traslúcidas con blur sobre fondo con gradiente mesh, transiciones con spring easing. Se validó contra el caso más denso (grilla financiera de Facturación) y contra el caso más largo (flujo de Alumno de punta a punta) antes de darla por buena.

## Sistema de diseño — tokens

Paleta en OKLCH, definida como variables CSS dentro de `.liquid-root` en cada pantalla (hoy repetida por archivo — la Fase 1 de implementación la centraliza en un solo tema de Tailwind, ver spec):

```css
--bg1: oklch(96% 0.015 240); --bg2: oklch(92% 0.03 255); --bg3: oklch(94% 0.03 200);
--surface: oklch(99% 0.004 240 / 0.62); --border: oklch(92% 0.015 240 / 0.7);
--ink: oklch(26% 0.035 260); --ink-soft: oklch(46% 0.025 260); --ink-faint: oklch(62% 0.02 260);
--accent: oklch(62% 0.135 225); --accent-2: oklch(64% 0.13 292); --accent-soft: oklch(93% 0.045 225);
--success: oklch(64% 0.12 155); --success-bg: oklch(94% 0.05 155);
--warning: oklch(72% 0.14 78); --warning-bg: oklch(95% 0.06 78);
--danger: oklch(62% 0.16 25); --danger-bg: oklch(94% 0.06 25);
--neutral-bg: oklch(93% 0.008 260); --neutral-ink: oklch(45% 0.008 260);
```

- **Tipografía**: [Sora](https://fonts.google.com/specimen/Sora) (600/700, display — títulos, nav activo) + [Manrope](https://fonts.google.com/specimen/Manrope) (400–700, texto general). Ambas de Google Fonts.
- **Superficie base** (`.card`): `background: var(--surface)`, `backdrop-filter: blur(22px) saturate(160%)`, borde 1px `var(--border)`, `border-radius: 22px`, sombra doble (contacto sutil + elevación difusa).
- **Fondo**: gradiente mesh de 3 tonos (`--bg1`→`--bg2`→`--bg3`) más dos manchas radiales grandes desenfocadas (`filter: blur(10px)`) posicionadas en las esquinas — nunca se repite igual en dos pantallas, se reposicionan según el contenido.
- **Movimiento**: `cubic-bezier(0.22,1,0.36,1)` (spring-like) en casi todas las transiciones, 250–350ms. Botones primarios: `translateY(-2px) scale(1.02)` en hover. Filas de lista: `translateX(3px)` en ítems de navegación, revelado de chevron en hover en filas clickeables.
- **Sin modales**: decisión de diseño explícita y no negociable — toda pantalla de detalle/edición es página completa con link "Volver a X", nunca un diálogo superpuesto. Se corrigió dos veces durante el proceso de mockup por volver a caer en el patrón de modal por hábito.
- **Semántica de color separada del acento**: éxito/advertencia/peligro (`--success`/`--warning`/`--danger` + sus `-bg`) son independientes de `--accent`/`--accent-2` — nunca se usa el acento para comunicar estado.

## Stack técnico recomendado

React + Vite (ya es la base del `frontend/` existente) + Tailwind CSS (portar los tokens de arriba a `tailwind.config`) + shadcn/ui (primitivas accesibles sobre las que aplicar el estilo Vidrio Líquido) + Motion/Framer Motion (las transiciones spring de arriba) + Capacitor (empaquetado a iOS/Android reusando el mismo código web, sin duplicar lógica de negocio en Swift/Kotlin).

## Pantallas por rol

### Direcciones (exploración, no producción)
- [[Dirección A · Vidrio Líquido]] — elegida
- [[Dirección B · Claridad Operativa]]
- [[Dirección C · Aula Cálida]]

### Común
- [[Login]]
- [[Registrarse]] — propuesta, Épica 7 (registro independiente), pendiente de aprobación final
- [[Aceptación legal]] — términos y privacidad (registro, páginas públicas borrador, aviso de versión nueva), dirección B, en revisión
- [[Catálogo]] — propuesta, Épica 7, pendiente de aprobación final

### Mockups de referencia (no son pantallas de producto nuevas)
- [[Login (mobile)]] — fija el patrón responsive "card centrada" en 390×844, ver Documento maestro § Responsive

### Alumno — flujo completo
- [[Alumno · Inicio]]
- [[Alumno · Mis cursos]]
- [[Alumno · Detalle de curso]] (Dirección B, en revisión)
- [[Alumno · Mis pagos con facturación apagada]] (Dirección B, en revisión)
- [[Alumno · Mi carrera]]
- [[Alumno · Detalle de materia]]
- [[Alumno · Inscribirme a materias]]
- [[Alumno · Asistencia]]
- [[Alumno · Notas (historial completo)]]
- [[Alumno · Mesas de examen]]
- [[Alumno · Opciones]]
- [[Alumno · Cuenta corriente]] — Motor de facturación v2, fase V2-14, aprobado
- [[Gestión · Cobranza y corridas]] — Motor de facturación v2, fase V2-15 (administrativo y director), en revisión
- [[Gestión · Emisión mensual]] — Corrida mensual de facturación, fase 11b-F1 (director y administrativo), en revisión
- [[Director · Autorizaciones y Reembolsos]] — Motor de facturación v2, fase 04c2 (bandeja de autorizaciones del director, 'Autorizaciones' del administrativo y reembolsos en la ficha del alumno), en revisión
- [[Gestión · Configuración y descuentos]] — Motor de facturación v2, fase V2-16 (director y administrativo), en revisión
- [[Gestión · Avisos de cobranza — Configuración]] — Motor de facturación v2, V2-18g1: configuración de avisos en 2 pasos (administrativo y director), en revisión
- [[Gestión · Avisos de cobranza — Para contactar y mails simulados]] — V2-18g1/g2: lista Para contactar y buzón de mails simulados (administrativo y director), en revisión
- [[Alumno · Avisos de cobranza]] — V2-18g1: preferencia de mails de cobranza en Mi perfil y mails que recibe el alumno, en revisión
- [[Alumno · Pago por transferencia]] — V2-04b1c: subir comprobante con facturas en orden, seguimiento por cuota y pago de la inscripción a un curso, en revisión
- [[Administrativo · Carga de comprobante por el alumno]] — V2-04 / D-270: secretaría carga el comprobante de transferencia en nombre del alumno desde Estado de cuenta, en revisión
- [[Alumno y staff · Pago anual a demanda]] — V2-08f / D-155, D-236, D-302: el alumno pide y paga el año completo; el staff ve el pedido y cobra en efectivo, en revisión
- [[Alumno y staff · Matrícula anticipada]] — V2-20c / D-523, D-526: el alumno paga desde septiembre la matrícula del año siguiente; el staff la ve por adelantado, en revisión
- [[Director · Matrícula anticipada (precio y apertura)]] — V2-20d / D-528, D-532: apertura y precio de la matrícula anticipada en Años lectivos y Precios; el staff la genera, cobra y anula; en revisión
- [[Alumno y staff · Términos del pago anual]] — V2-08f / D-236 (7-nov): casilla con enlace a los términos versionados, página de términos, aceptación en la ficha y administración del texto por el Director (mockup en revisión)
- [[Gestión · Descuentos y promociones]] — Motor de facturación v2, V2-07/V2-16: catálogo de descuentos, promociones de cohorte, beneficios perdidos y descuentos en el legajo (administrativo y director), en revisión
- [[Alumno · Mis descuentos]] — Motor de facturación v2, V2-07/V2-14: pestaña Mis descuentos en Pagos del alumno, en revisión
- [[Gestión · Precios]] — Motor de facturación v2, fase V2-06b2 (backoffice de precios versionados, director y administrativo), en revisión
- [[Administrativo · Cancelar cuota y notas de crédito]] — Motor de facturación v2, cancelación de facturas y notas de crédito (administrativo, director y alumno), en revisión

### Docente
- [[Docente · Tomar asistencia]]
- [[Docente · Detalle de comisión y tomar asistencia]] (mockup en revisión)
- [[Docente · Mis pedidos de asistencia]] (mockup en revisión, estado de pedidos y motivo de rechazo)
- [[Docente · Avisos]]
- [[PWA · Piezas visibles]] — 25-B PKG-04/07 (mockup en revisión)
- [[Avisos con acuse de lectura]] — AV-02 / V-15 / AV-07 (mockup en revisión)
- [[Docente · Nuevo aviso]]
- [[Docente · AvisoDialog]] ← Fase 5.5 (dialog alta/edición, en revisión)

### Preceptor
- [[Preceptor · Mesa de examen]]
- [[Mesas de examen (pantalla única por rol)]] (mockup en revisión, 28A-6 y 28A-7)
- [[Preceptor · Oferta académica (bandeja de ciclos)]]
- [[Preceptor · Detalle de carrera (materias)]]
- [[Preceptor · Detalle de curso]]
- [[Preceptor · Calendario (vista secundaria)]]
- [[Preceptor · Nueva comisión (conflicto)]]
- [[Preceptor-Director · Formulario de comisión con máximo de ausentismo]]
- [[Preceptor · Editar comisión]]
- [[Preceptor · Disponibilidad de aula y horario]] (mockup en revisión)
- [[Mi perfil · Cambio de email y documento seguro]]
- [[Alta de ciclo · Paso 1 — Materias]]
- [[Alta de ciclo · Paso 2 — Profesores]]
- [[Alta de ciclo · Paso 3 — Aula y horario]]
- [[Alta de ciclo · Pendiente de aprobación]]

### Administrativo
- [[Administrativo · Facturación]]
- [[Administrativo · Facturación — Contracargo y revocación de pagos]] — V2-04c2: card de pagos con contracargo, reversión y revocación de aprobación, bloqueo por reembolsos pendientes (mockup en revisión)
- [[Administrativo · Feriados]] — calendario mensual con lista del año, alta y edición en panel lateral / bottom sheet, alerta del año siguiente (D-L3-15, mockup en revisión)
- [[Administrativo · Gestión académica — Dashboard]] — resumen ejecutivo del módulo: stats, próximos eventos, acciones frecuentes, carreras recientes (Épica 10)
- [[Administrativo · Gestión académica — Carreras]] — listado de Pregrado/Grado/Posgrado con columna Nivel filtrable (Excel-style, sin tabs), cohorte activa C1/C2 (Épica 10)
- [[Administrativo · Gestión académica — Cursos y Diplomaturas]] — extensión y formación continua: cursos, talleres, seminarios, certificaciones y diplomaturas con ediciones propias (Épica 10)
- [[Administrativo · Gestión académica — Detalle de carrera]] — plan de estudios con nav lateral, Hs totales + Hs/sem, subtotales por cuatrimestre y año (Épica 10 Fase 10.3)

### Director
- [[Director · Aprobaciones]]
- [[Director · Oferta por aprobar]] (mockup en revisión)
- [[Director · Dashboard financiero]] — Fase 6.11 (Facturación y cobranzas), en vivo + exportables + análisis exploratorio, reemplaza el dashboard descripto en la Épica 8 (obsoleta)
- [[Administrativo · Financiero — Selector de mes]] — tablero Financiero, nuevo MonthPicker (reemplaza el select de mes), en revisión

## Próximos pasos

Ver **[[Indice]]** para el desglose en épicas y fases ejecutables, con especificaciones técnicas y criterios de aceptación por fase.


## Ola A · gestión educativa (31-oct, en revisión)
- [[Alumno · Egreso]]
- [[Staff · Solicitudes de asistencia y justificaciones]]
- [[Preceptor-Administrativo · Justificar falta directo]] (AT-4c, mockup en revisión)
- [[Preceptor · Períodos lectivos]]
- [[Alumno · Mis cursos (cursadas)]]

## Pantallas faltantes de la prueba #465 (2-nov, en revisión)
- [[Docente · Carga de notas]]
- [[Docente · Publicar notas]] (mockup en revisión, NT-01)
- [[Director · Corrección de nota]] (mockup en revisión)
- [[Preceptor · Inscriptos de una comisión]]
- [[Preceptor-Director · Quién lo leyó]] (mockup en revisión)
- [[Legajo del alumno · Académico y Evaluación]]
- [[Staff · Bajas de materia, curso y carrera y cambio de comisión]] (Épica 29, mockup en revisión)
- [[Plataforma · Primer Director]]
- [[Plataforma · Módulos]]

## Épica 28 · tanda de mockups (5-nov, en revisión)
- [[Staff · Padrón de alumnos]] — padrón con paginación y señales, reactivar alumno, editar datos y motivo de baja (PAD-01, PAD-03, P2, P3, P5)
- [[Staff · Alta de alumno]] — alta por staff con menores, tutor y contacto de emergencia, atajo «Inscribir ahora» e inscripción por staff desde el legajo (P4a, P4b, P5, S3) · mockup en revisión

- [[Director · Ajustes del instituto]] — mockup en revisión (Épica 28, 28A-1)

- [[Director · Medios de pago (M3)]] — E19-09, mockup en revisión
- [[Público · Verificar certificado (P4)]] — Certificados P4, mockup en revisión

## Hallazgo B1 (8-nov)
- [[Preceptor y Administrativo · Solicitudes de ingreso]] — bandeja de solicitudes de inscripción a carrera (B1) · mockup en revisión (dirección B)
- [[Alumno y staff · Nombres de regular e inasistencias]] — nombres de los cuatro «regular» y los tres conteos de inasistencias, con spec de implementación (E-11) · mockup aprobado 13-nov (dirección B)

- [[Alumno y staff · Constancia de alumno regular única]] (Dirección B, mockup aprobado 13-nov)
- [[Selector de rol]] — elegir y cambiar de rol para personas con más de uno (Épica 29, dirección B) · mockup en revisión
- [[Director · Importación inicial de datos]] — asistente de importación inicial del instituto (Épica 29, dirección B) · mockup en revisión
