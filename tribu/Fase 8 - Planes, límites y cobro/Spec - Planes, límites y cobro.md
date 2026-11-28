---
proyecto: tribu
tipo: spec técnica
estado: diseño
rama base: develop
---

# Spec — Planes, límites y cobro (Fase 8)

Plan: [[Plan de implementación - Tribu MVP]] · Arquitectura: [[Arquitectura - Monolito modular hexagonal]] · Índice: [[Indice]] · Investigación: [[Investigación - Motor de facturación]]

**Actualización 27-nov (motor de facturación).** Esta spec aplica P-29, P-30 y P-49 a P-56: motor híbrido en TypeScript detrás de `BillingEngine`; USD con **Paddle** como *merchant of record* (reemplaza a Stripe); ARS con motor propio, **Mercado Pago** como primera pasarela y **Mobbex** como segunda, más transferencia Net-30; comprobante fiscal de ARCA detrás de `InvoiceIssuer` con integración directa. Los cambios están en [[#Modelo de cobro]], en los criterios F8-62 a F8-118 y en schema, endpoints, observabilidad, tests y verificación.

**Actualización 27-nov (precios versionados).** Aplica P-72 a P-75 y P-66: `planPrice` se reemplaza por `price` (identidad) + `priceVersion` (monto con máquina de estados) + `priceVersionStatusChange` (auditoría) + `priceAdjustmentRule` (ajuste ARS por IPC). Detalle en [[#Precios versionados (P-72 a P-75)]], decisiones D-025 a D-033 y criterios F8-119 a F8-135.

**Actualización 27-nov (planes maestros, iteraciones 2 a 4).** Aplica las secciones 12 de las iteraciones 2, 3 y 4 que no quedaron obsoletas: Net-30 solo por beneficio de organización (P-78), módulo `pricing` (D39), reglas de IPC con `mode` y trimestres calendario (P-76, D59), primer ajuste después de 3 meses pagos (P-85, D58), aviso de precio con baja sin cargo, precio con y sin impuestos nacionales (D48), compra y lista de espera por moneda (D45), cuentas internas (D52), retenciones en transferencias (D50), precio fundador como 50 % del precio vigente (P-84, D56, D57), sombra en entorno aparte (D51), alcance de B2 (H3-11) y decisiones D-020 a D-024 y D-034 a D-042. Criterios F8-141 a F8-163. No hay `subscription.mode` ni `SHADOW_ENDED` (D44 quedó reemplazada por D51).

**Actualización 27-nov (planes maestros, iteraciones 4 a 6 y revisión crítica de la iteración 6).** Aplica la preventa (P-83, P-84, P-87 a P-92, P-94, P-98; D53, D54, D62 a D67, D69, D72, D73, D77 a D79) en [[#Preventa y migración al motor]], con los criterios PV-xx de los planes convertidos en F8-164 a F8-203 y las decisiones D-039 y D-043 a D-050. Aplica también la regla 400/409 de `planCode` (D74), el ajuste por IPC solo trimestral (D75), `price:publish` con el método de dominio (D70), la lista de precios congelada entre D-LA y D-AC (D71), la sombra con la preventa adentro (D68, D76, H6-08) y Mobbex fuera del MVP (P-100). Donde las iteraciones se contradicen, gana la más nueva.

## Depende de

[[Spec - Grilla de planes, promociones y beneficios]] (Fase 8.1): catálogo de features, grilla versionada, promociones y `EntitlementPolicy`. Esta fase agrega precios, checkout y suscripciones sobre esa base.

[[Spec - Resultados, historial y exportación]]: la vista de resultados es lo que se limita en Free y la exportación es una función paga. Usa el `OutboxDispatcher` de la Fase 7 para los webhooks de pago.

**Completa** lo que dejaron abiertas otras fases:
- la moderación de Q&A de la Fase 6 pasa a ser paga;
- el color libre y el logo de la Fase 2 pasan a ser pagos;
- el rol "editar" de la Fase 9 queda atado al plan Pro (si la Fase 9 llega antes, el rol queda deshabilitado hasta esta fase).

## Decisión de producto aplicada

**P-4: el plan Free tiene participantes ilimitados y resultados limitados después de la sesión.** La sesión en vivo nunca se corta: todos participan y todos ven los resultados en vivo. Lo que se paga es ver todos los resultados después, exportar, la marca propia y la colaboración. Es el modelo actual de la referencia para cuentas nuevas.

## Flujos de usuario

**F8.1 — Página de planes (SSR, con SEO).** Ruta `/planes`.
- Selector "Empresas y personas" / "Docentes y estudiantes".
- Una tarjeta por plan a la venta en la versión vigente de la grilla (P-62): al lanzamiento, **Gratis** y **Completo** (destacado), más la tarjeta **Instituciones** (a medida, con "Hablar con ventas"). Free, Básico y Pro de los criterios de abajo son ejemplos de códigos de plan cargados como datos.
- Precio por presentador por mes, con un selector "Mensual / Anual (ahorras ~20 %)", la leyenda de impuestos y el CTA correspondiente; la moneda depende del país detectado (ARS en Argentina, USD en el resto).
  - **ARS**: mientras Tribu sea monotributista (P-49) el precio es final y la leyenda dice "Precio final". Al pasar a responsable inscripto, la leyenda la define `sellerFiscalProfile.pricesIncludeTax` ("Precio final" o "Más IVA").
  - **USD**: "Impuestos según tu país" (los calcula y cobra Paddle como vendedor legal).
  - **Precio con y sin impuestos nacionales** (P-76, D48, Res. SIC 4/2025): en ARS cada tarjeta muestra el precio final y, debajo, el precio sin impuestos nacionales. Los calcula `PriceDisplayPolicy` según el `sellerFiscalProfile` vigente; el criterio en monotributo depende de C-08 (*pendiente del contador*).
  - **Compra por moneda** (D45, P-79, P-80): el CTA lo decide `PlanPurchasability` para la moneda del visitante. Si el motor de esa moneda no está habilitado (ARS antes de D-AC, USD antes de R5b), el botón es "Avisarme cuando pueda comprar" y guarda el email con país y moneda (D47).
  - El precio anual que se muestra es la versión vigente (`EFFECTIVE`) de su propio `price` con período `YEAR` (no se deriva del mensual; ver [[#Precios versionados (P-72 a P-75)]]).
- Debajo, la **tabla comparativa** completa con tooltip "?" en cada fila, y preguntas frecuentes.
- El botón del plan actual dice "Tu plan" y está deshabilitado.

**F8.2 — Elegir plan en el onboarding.** El paso 2 de 3 del onboarding (Fase 10) es "Elige un plan": las tarjetas de los planes a la venta (al lanzamiento, "Seguir con Gratis" y Completo, cuyo botón lo decide `PlanPurchasability`: "Avisarme cuando pueda comprar" antes de D-AC, P-79; "Comprar Completo" después), más "Comparar planes ↗".

**F8.3 — Paywalls dentro de la app.**
- Toda función paga lleva una **estrella** junto al control.
- Al usarla se abre un modal con el badge del plan necesario, una frase de valor y "Ver planes".
- **Resultados limitados en Free**:
  - las sesiones fuera del límite muestran el Resumen, pero las vistas Preguntas y Participantes aparecen desenfocadas con "Desbloquea todos los resultados con {plan}" (el plan mínimo de la grilla; Completo al lanzamiento);
  - la exportación pide el plan mínimo de la grilla.
- El menú de la cuenta muestra el badge del plan y una tarjeta de upgrade.

**F8.4 — Checkout.** Ruta `/app/checkout/{checkoutId}`, localizada.
- "¿Cuántas licencias necesitas?", de 1 hasta `MAX_SELF_SERVE_SEATS` (1.000 por defecto, D61). Cada licencia adicional tiene descuento ("Compra más, ahorra más"); arriba del máximo se ofrece "Hablar con ventas" (F8-138).
- "Comprar como empresa u organización": razón social, CUIT/ID fiscal y dirección.
- **Datos fiscales en Argentina** (obligatorios para el comprobante de ARCA): condición frente al IVA ("Consumidor final", "Monotributista", "Responsable inscripto", "Exento") y documento (CUIT para las tres últimas; DNI o CUIT para consumidor final). Se guardan en el `billingProfile` de la organización y se congelan en cada factura.
- Código de descuento (cupón de precio; no confundir con los códigos de promociones de features de la Fase 8.1, ver [[#Cupones de precio vs. promociones de features]]).
- Medio de pago, que depende del motor:
  - ARS: tarjeta por la pasarela configurada (Mercado Pago o Mobbex) o, si la organización tiene el beneficio `billing.bank_transfer` vigente (P-78), "Pagar por transferencia" (Net-30);
  - USD: checkout de Paddle (tarjeta, PayPal y los medios que Paddle habilite en el país).
- Resumen: "USD 11 × 1 licencia × 12 meses", impuestos según el país, total a pagar hoy y el texto de renovación con fecha y monto exactos: "Tu suscripción se renueva el 27/11/2027 por USD 132, salvo que desactives la renovación automática".
- En ARS, el resumen muestra el total final y el monto sin impuestos nacionales (D48), con el mismo cálculo que `/planes`.
- Botón "Pagar y suscribirme".

**F8.5 — Facturación** (`/app/settings/billing`).
- Plan actual, licencias y asignación de licencias a miembros.
- Próxima renovación, medio de pago, facturas descargables y "Desactivar renovación automática".
  - Cada fila de factura muestra número (`TRB-AAAA-NNNNNN`), período, total, estado ("Pagada", "Pendiente", "Vencida", "Anulada") y dos descargas: la **factura comercial** y el **comprobante fiscal** (C, E o, en responsable inscripto, A o B, con CAE). Mientras ARCA no autoriza, el comprobante dice "Comprobante en proceso".
  - Las notas de crédito aparecen debajo de la factura que compensan.
  - "Comprar más licencias" abre el selector con el **prorrateo** de hoy ("Hoy pagas $ X por los 21 días que quedan del período").
  - Saldo a favor, si hay ("Tienes $ X a favor; se descuenta de tu próxima factura").
- Al desactivar se muestra **qué se pierde**: lista de funciones del plan (por ejemplo, "Acceso a todos los resultados después de cada sesión"), con confirmación en dos pasos.

**F8.6 — Reembolso.** Reembolso total si se pide dentro de los 14 días y **no se usó en una sesión en vivo**. Si no se cumple, el botón no aparece y se explica por qué. Un reembolso nunca edita la factura: emite una **nota de crédito comercial**, devuelve el dinero por el `PaymentGateway` y, cuando la pasarela confirma la devolución, emite la **nota de crédito fiscal** del mismo tipo que el comprobante original (NC C, NC A, NC B o NC E).

### Pantallas en detalle

Relevamiento del 27-nov sobre la referencia, traducido a Tribu (P-4, P-62, P-65, P-77, P-79, P-86, P-144 a P-147). Solo las pantallas que ve el cliente: `/planes`, el patrón de función paga, el plan en la barra superior y Facturación. El checkout, el motor, la preventa y los precios no se detallan acá. Medidas como proporciones para un escritorio de 1440 px; estilos con tokens del [[Sistema de diseño y biblioteca de componentes]].

**Sin contador de uso global** (P-145): la referencia tiene una franja permanente con un contador de participantes del mes; en Tribu no existe ni se reemplaza por otro contador (sesiones, colaboradores), porque los participantes son ilimitados en todos los planes (P-4). El único límite que Gratis siente seguido, el detalle de las últimas 3 sesiones por presentación (P-8), se avisa **en Resultados**, donde se nota: ver [[#Aviso del límite de Gratis en Resultados]].

**Sin funciones Enterprise inexistentes** (P-144): ninguna pantalla de esta fase muestra funciones que Tribu no tiene (SSO, SCIM, dominios, grupos, registro de auditoría), ni con badge "Enterprise" ni con "Contactar ventas". Eso vale para la tabla comparativa de `/planes`, las tarjetas, el patrón de función paga y la configuración del workspace.

#### Página de planes (`/planes`)

**Mapa de zonas** (dentro del layout de marketing de la Fase 10.1):
0. **Encabezado del sitio** (P-146): el mismo de la Fase 10.1 (logo a la izquierda, navegación del sitio al centro, acciones a la derecha), fijo arriba. Sin sesión, a la derecha: "Iniciar sesión" y "Empezar gratis". Con sesión: un solo botón "Ir a la app", que lleva al último workspace abierto. La sesión se lee en el SSR; si no se puede leer, se muestra la variante sin sesión.
1. **Hero** centrado: título propio en `font-display` 48 px y una línea de subtítulo.
2. **Selectores**, centrados en una fila: línea ("Empresas y personas" / "Docentes y estudiantes") y período ("Mensual" / "Anual · ahorras {X} %"). Por defecto: la línea que corresponde al perfil (`preferredLine`, F10-43) o Empresas sin sesión, y período **Anual** (P-147), con o sin sesión. Los dos se reflejan en `?line=` y `?period=`; un parámetro válido en la URL gana sobre el valor por defecto.
3. **Tarjetas** en una fila de hasta 3 columnas de igual alto (`radius-lg`, borde `border`; la destacada con borde 2 px `primary` y fondo `primary` suave): nombre del plan, frase de una línea, precio por licencia por mes en `font-display` 40 px con la leyenda de impuestos debajo, CTA a todo el ancho y la lista de 4–6 diferenciales con ✓.
4. **Tabla comparativa** a todo el ancho: encabezado con los nombres de los planes que queda fijo al hacer scroll; filas agrupadas por categoría de feature; celdas con ✓, "—" o el valor ("3 colaboradores", "Ilimitadas") y "Próximamente" para features futuras visibles (Fase 8.1). Las features *futuro* reservadas para planes que no están a la venta (SSO, SCIM, grupos, auditoría) se cargan con `publicVisible = false` y no aparecen (P-144).
5. **Preguntas frecuentes** en secciones plegables.
- **Responsive**: < 1024 px las tarjetas se apilan en 1 columna (la destacada primero); la tabla comparativa se desplaza horizontalmente con la primera columna fija; los selectores ocupan todo el ancho.

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| "Ir a la app" | Zona 0, derecha (solo con sesión) | `Button` primary sm | normal, hover, focus | Clic | Va a la app, al último workspace abierto | — |
| "Iniciar sesión" / "Empezar gratis" | Zona 0, derecha (sin sesión) | `Button` ghost sm / `Button` primary sm | normal, hover, focus | Clic | Inicio de sesión / registro, los dos con `continue=/planes` y los parámetros actuales | — |
| Selector de línea | Zona 2 | `SegmentedTabs` | normal, hover, focus, seleccionado | Clic | Cambia los precios a la línea elegida y actualiza `?line=`; en Educación aparece la nota "Requiere verificación" (F8-03) | ←/→ |
| Selector de período | Zona 2 | `SegmentedTabs` con chip de ahorro | normal, hover, focus, seleccionado | Clic | Los precios cambian con `OdometerNumber` (F8-43) y actualiza `?period=` | ←/→ |
| CTA de Gratis | Tarjeta Gratis | `Button` secondary lg | normal, hover, focus, disabled ("Tu plan" si ya es su plan) | Clic | Sin sesión: "Empezar gratis" → registro; con sesión en otro plan: "Incluido en tu plan" deshabilitado | — |
| CTA de Completo | Tarjeta Completo | `Button` primary lg | normal, hover, focus, cargando, disabled ("Tu plan") | Clic | Según `PlanPurchasability` para la moneda del visitante: `WAITLIST` → "Avisarme cuando pueda comprar" (abre el diálogo de lista de espera); `SELF_SERVE` → "Comprar Completo" (sin sesión, pasa por el registro con `continue` al checkout) | — |
| Chip de prueba | Tarjeta Completo, arriba | `Badge` | visible solo durante la prueba | — | "Estás probando Completo · quedan {N} días" | — |
| CTA de Instituciones | Tercera tarjeta | `Button` secondary lg | normal, hover, focus | Clic | Abre el formulario "Hablar con ventas" (F8-59). La tarjeta solo lista lo que existe (licencias por volumen, factura, transferencia con Net-30); nunca SSO, SCIM ni otras funciones que no están construidas (P-144) | — |
| "?" de una fila | Tabla, al lado del nombre de la feature | `Tooltip` sobre `IconButton` ghost 16 px | normal, hover, focus | Hover o foco | Explicación de la feature (F8-60) | Esc cierra |
| Pregunta frecuente | Zona 5 | componente nuevo: `Accordion` | cerrada, abierta, hover, focus | Clic | Despliega la respuesta con altura `base`; varias pueden quedar abiertas | Enter o Space |

**Estados de la pantalla**:
- Cargando: la página es SSR, así que no hay estado de carga inicial; al cambiar de línea o período sin JS, recarga con los parámetros.
- Error al cotizar en el cliente → se mantienen los precios del SSR y un `Toast` "No pudimos actualizar los precios. Recarga la página".
- Sin precio vigente para una combinación (grilla sin `pt-BR`, línea sin precio) → la tarjeta muestra "Consultar" y el CTA "Hablar con ventas".
- Sin permiso: no aplica (página pública).
- Límite del plan: no aplica.

#### Diálogo "Avisarme cuando pueda comprar"

**Mapa de zonas**: `Dialog` de 480 px. Título "Te avisamos cuando abra la compra", una línea "Completo todavía no se puede comprar en {moneda}. Déjanos tu email y te escribimos ese día.", `Input` de email (precargado y de solo lectura si hay sesión) y, al pie, "Cancelar" y "Avisarme".

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Email | Cuerpo | `Input` | normal, focus, error ("Ingresa un email válido"), readonly (con sesión) | Escribir | Valida el formato al salir del campo y al enviar | — |
| "Avisarme" | Pie, derecha | `Button` primary | normal, hover, focus, cargando, disabled (email vacío) | Clic | Guarda la entrada con país y moneda (D47) y el cuerpo pasa a "Listo. Te escribimos a {email} cuando puedas comprar." con "Cerrar"; si ya estaba anotado, el mismo mensaje | Enter |
| "Cancelar" | Pie | `Button` ghost | normal, hover, focus | Clic | Cierra | Esc |

**Estados**: error del servidor → mensaje bajo el botón "No pudimos guardar tu email. Intenta de nuevo"; con sesión y ya anotado, el CTA de la tarjeta pasa a "Te avisaremos" deshabilitado.

#### Patrón de función paga

Un solo patrón para toda la app, con cinco piezas. La referencia usa en algunos lugares un popover oscuro; en Tribu siempre es el `UpgradeDialog` (F8.3).

| Pieza | Cuándo se usa | Componente del DS | Comportamiento |
|---|---|---|---|
| 1. Estrella junto al control | Toda acción paga suelta (exportar, crear tema, logo, plantillas del equipo) | `PaidFeatureBadge` | El control **no** se deshabilita (sigue descubrible); `Tooltip` "Función de {plan}"; al usarlo abre el `UpgradeDialog` |
| 2. Sección atenuada con badge | Bloques de configuración pagos (Ajustes del workspace, Fase 9) | `Badge` (plan) en el título + contenido con opacidad de disabled | Los campos no se pueden editar; un link "Ver planes" al lado del badge. El badge solo nombra un plan `ON_SALE` (`requiredPlan`); una sección sin plan a la venta que la incluya no se muestra (P-144) |
| 3. `UpgradeDialog` | Al usar una función paga o al recibir un 402 (F8-10) | `UpgradeDialog` | Ver abajo |
| 4. Página de upsell | Cuando toda una sección es paga (Plantillas del equipo, pestaña "Del equipo") | `UpsellContent` montado como `page` (P-177) | Ilustración propia + badge con estrella + título + 3 beneficios con ícono + "Ver planes" |
| 5. Plan en la barra superior y `PlanBanner` | Siempre el chip; la franja solo cuando hay algo que avisar | `Badge` + componente nuevo: `PlanBanner` | Ver [[#Plan en la barra superior y franja de plan]] |
| 6. Aviso del límite en contexto | El límite de sesiones con detalle de Gratis, en Resultados (P-145) | `Banner` inline (variante `info`) | Ver [[#Aviso del límite de Gratis en Resultados]] |

**`UpgradeDialog`** (`Dialog` de 520 px): ilustración chica arriba, `Badge` con la estrella y el plan mínimo (de `requiredPlan`), título "{Función} es parte de {plan}", una frase de valor (de la grilla, localizada; P-48) y, al pie, "Ahora no" (ghost) y "Ver planes" (primary, va a `/planes` con la línea del usuario). Si `requiredPlan` es nulo (F8-140): título "No disponible en tu plan", sin "Ver planes", con un solo botón "Entendido".

**`LockedContent`** en Resultados (F8-45): el contenido queda desenfocado e `inert`; en el centro, una tarjeta `surface` con `shadow-pop`, la estrella, "Desbloquea todos los resultados con {plan}", una línea "Ves el detalle de las últimas 3 sesiones de cada presentación. Las anteriores muestran solo el resumen." (P-8) y "Ver planes".

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Control pago con estrella | Donde esté la función | `PaidFeatureBadge` junto al control | normal, hover (`Tooltip` a los 400 ms), focus | Clic en el control | Abre el `UpgradeDialog`; la acción no se ejecuta | Enter |
| "Ver planes" | Pie del `UpgradeDialog`, `LockedContent` y `UpsellContent` | `Button` primary | normal, hover, focus | Clic | Va a `/planes`; desde el `UpgradeDialog` lleva `?from={featureKey}` para medir conversión | — |
| "Ahora no" / "Entendido" | Pie del `UpgradeDialog` | `Button` ghost | normal, hover, focus | Clic | Cierra y devuelve el foco al control | Esc |

#### Aviso del límite de Gratis en Resultados

P-145 reemplaza el contador global por un aviso donde el límite se siente. Lo lee `results.history_sessions` de la organización (3 en Gratis, P-8); con un valor ilimitado no aparece nunca.

**Mapa de zonas**: en la pestaña Resultados de una presentación (Fase 7), un `Banner` inline de una línea entre el encabezado y la lista de sesiones, a todo el ancho del contenido, con ícono de información, el texto y "Ver planes" a la derecha. En móvil, el botón baja debajo del texto.

| Situación | Texto | Acción |
|---|---|---|
| La presentación tiene 1 o 2 sesiones | Sin aviso | — |
| Tiene exactamente 3 sesiones | "Con Gratis ves el detalle de las últimas 3 sesiones. Cuando hagas otra, la más antigua queda solo con el resumen." | "Ver planes" |
| Tiene más de 3 sesiones | "{N} sesiones anteriores muestran solo el resumen. Con Completo ves el detalle de todas." | "Ver planes"; las sesiones bloqueadas llevan `LockedContent` al abrirlas |

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| "Ver planes" | Derecha del aviso | `Button` secondary sm | normal, hover, focus | Clic | Va a `/planes?from=results.history_sessions` con la línea del usuario | — |

**Estados**: el aviso no se puede cerrar (es información del plan, no una promoción); mientras carga la lista de sesiones no se muestra; con error de carga, solo el error de la Fase 7. Ningún otro lugar de la app (barra superior, menú del avatar, home) muestra el uso de sesiones.

#### Plan en la barra superior y franja de plan

**Chip del plan** (barra superior de la app, Fase 10): `Badge` con el nombre del plan y, a su derecha, un `Button` secondary sm.

| Situación | Chip | Botón |
|---|---|---|
| Gratis | "Gratis" | "Mejorar plan" → `/planes` |
| Prueba de Completo (P-77, P-86) | "Completo · prueba: {N} días" (el contador visible de P-86) | Antes de D-AC: "Avisarme cuando pueda comprar"; después: "Comprar Completo" |
| Completo pago | "Completo" | Sin botón |
| Beneficio o preventa | "Completo" + `Tooltip` con el origen y la fecha de fin | Sin botón |

**`PlanBanner`**: franja de 48 px a todo el ancho, arriba de la barra lateral y del contenido, con ícono, un texto de una línea y una acción a la derecha. Entra con altura `base` y no se puede cerrar mientras dure la situación. Hay una sola franja a la vez, con esta prioridad:

| Prioridad | Situación | Texto | Acción | Quién ve la acción |
|---|---|---|---|---|
| 1 | `PAST_DUE` (F8-29) | "No pudimos cobrar tu plan. Actualiza el medio de pago antes del {fecha} para no perder Completo." | "Actualizar medio de pago" → Facturación | Admin; un Miembro ve "Avísale a quien administra el workspace" sin botón |
| 2 | Beneficio o prueba que vence mañana (aviso único de P-86 y GD-3) | "Tu acceso a Completo termina mañana. Lo que creaste se conserva." | La misma del chip del plan | Admin |
| 3 | Beneficio de más de 7 días que vence en 7 días (`Banner` (preset `PlanBanner`) de la Fase 8.1) | "Tu acceso a {función} termina el {fecha}." | "Ver planes" | Admin |

**Tarjeta de upgrade del menú del avatar** (F8-61): bloque con fondo `primary` suave, "Mejora tu plan" (o "Te quedan {N} días de prueba") y un `Button` sm con el mismo CTA del chip. No aparece en el plan más alto a la venta.

#### Facturación (`/app/settings/billing`)

**Mapa de zonas** (layout de configuración de la Fase 10, contenido de hasta 880 px):
1. **Tarjeta "Tu plan"**: nombre del plan, línea y período; a la derecha, la acción principal según el estado. Debajo, licencias "{asignadas} de {total} en uso" con "Comprar más licencias" y "Asignar licencias".
2. **Tarjeta "Próximo cobro"**: "Se renueva el {fecha} por {monto}" (o "Tu plan termina el {fecha}" si la renovación está desactivada) y el medio de pago "{marca} terminada en {últimos 4}" con "Cambiar".
3. **Saldo a favor**, si hay.
4. **Facturas**: `DataTable` con Número, Período, Total, Estado (`Badge` con texto e ícono: Pagada, Pendiente, Vencida, Anulada), y dos descargas (Factura y Comprobante); las notas de crédito, indentadas debajo de su factura.
5. **Pie**: "Desactivar renovación automática" (link `danger`) y, si corresponde, "Pedir reembolso" o el texto de por qué no está (F8-34, F8-36).
- **Responsive**: < 768 px las tarjetas se apilan y la tabla de facturas pasa a una lista de tarjetas con las dos descargas como botones.

| Control | Ubicación | Componente del DS | Estados | Acción | Resultado esperado | Atajo |
|---|---|---|---|---|---|---|
| Acción principal del plan | Zona 1, derecha | `Button` primary | normal, hover, focus | Clic | Gratis: "Mejorar plan" → `/planes`; prueba antes de D-AC: "Avisarme cuando pueda comprar"; renovación desactivada: "Reactivar renovación" | — |
| "Comprar más licencias" | Zona 1 | `Button` secondary + `BuySeatsDialog` | normal, hover, focus, disabled (sin suscripción paga) | Clic | Abre el diálogo con la cantidad (`NumberInput` con `steppers`, P-177) y la vista previa del prorrateo con `OdometerNumber` (F8-46); "Pagar {monto}" deshabilitado mientras cotiza | — |
| "Cambiar" medio de pago | Zona 2 | `Button` ghost sm | normal, hover, focus, cargando | Clic | Abre el flujo de la pasarela para reemplazar el medio | — |
| Descarga de factura o comprobante | Zona 4 | `IconButton` con `Tooltip` "Descargar factura" / "Descargar comprobante" | normal, hover, focus, cargando, disabled ("Comprobante en proceso" mientras ARCA no autoriza) | Clic | Descarga el PDF | — |
| "Desactivar renovación automática" | Zona 5 | `Button` ghost destructive + `ConfirmDialog` | normal, hover, focus | Clic | Paso 1: lo que se pierde (de la grilla); paso 2: confirmación (F8-28); al terminar, `Toast` "La renovación quedó desactivada" | — |
| "Pedir reembolso" | Zona 5 | `Button` secondary + `ConfirmDialog` | visible solo si es elegible (F8-33) | Clic | Confirma el monto a devolver y el pase a Gratis | — |

**Estados de la pantalla**:
- Cargando → `Skeleton` de las dos tarjetas y 3 filas de facturas.
- Gratis sin historial (F8-58) → solo la tarjeta "Tu plan" y, en Facturas, `EmptyState` "Cuando compres un plan, tus facturas van a aparecer acá".
- Prueba o beneficio → la tarjeta "Tu plan" dice "Completo · prueba hasta el {fecha}" (o el origen del beneficio) y no hay "Próximo cobro".
- Error → "No pudimos cargar tu facturación" + "Reintentar".
- Sin permiso (Miembro, F8-51) → `EmptyState` "Solo quien administra el workspace puede ver la facturación" sin acciones.
- Límite del plan: no aplica.

#### Componentes nuevos pedidos al DS

- `PlanCard`: tarjeta de plan con variante destacada, chip opcional, precio con `OdometerNumber` y lista de diferenciales; la usan `/planes` y el onboarding.
- `UpsellContent`: página de upsell de dos columnas; `EmptyState` no tiene badge de plan ni lista de beneficios.
- `PlanBanner`: franja superior con prioridad única entre situaciones; absorbe el `Banner` (preset `PlanBanner`) de la Fase 8.1 como una de sus variantes.
- `Accordion`: también lo pide la Fase 10 para "Mi cuenta".
- `NumberInput` con `steppers`: número con − y +, mínimo y máximo, y entrada directa; para licencias.

### Reglas de negocio

- **Precios**: por presentador (licencia) por mes, facturados mensual o anualmente (P-11), en ARS para Argentina y USD para el resto (P-10). Hay dos líneas, Business y Education. Cada combinación plan × línea × moneda × período es un `price` con su historial de `priceVersion` ([[#Precios versionados (P-72 a P-75)]]). Los montos se modelan con el VO `Money`. El descuento por volumen (`perExtraSeatDiscount`) es parte de cada versión de precio.
- **Qué incluye cada plan**: se define en la grilla editable de la [[Spec - Grilla de planes, promociones y beneficios]] (Fase 8.1), con capas de promociones y beneficios por organización. Esta fase no define features: solo consulta `EntitlementPolicy`.
- **Nunca se corta una sesión en vivo** por un cambio de plan o un vencimiento: los límites aplican después de la sesión o al iniciar una nueva.
- **Ciclo de la suscripción**: `INCOMPLETE` (checkout iniciado, primer pago pendiente; P-55) `→ ACTIVE → PAST_DUE` (pago fallido, 7 días de gracia con reintentos los días 1, 3, 5 y 7; P-53) `→ EXPIRED` (vuelve a Free). Si se cancela, sigue `ACTIVE` hasta el fin del período con `cancelAtPeriodEnd = true`. Transiciones válidas: `INCOMPLETE → ACTIVE` (primer pago aprobado), `INCOMPLETE → INCOMPLETE_EXPIRED` (pago rechazado sin reintento en 24 h, checkout vencido o checkout nuevo que lo reemplaza), `ACTIVE → PAST_DUE`, `PAST_DUE → ACTIVE` (cobro recuperado), `PAST_DUE → EXPIRED`, `ACTIVE → EXPIRED` (fin de período sin renovar), `ACTIVE → REFUNDED`. Después de EXPIRED, REFUNDED o INCOMPLETE_EXPIRED se puede volver a comprar (suscripción nueva). Una suscripción `INCOMPLETE` **no da features**: `EntitlementPolicy` la ignora.
- **Cambio de plan (P-23)**: subir es inmediato y se cobra prorrateado por los días que faltan; bajar se programa y aplica al renovar. Pasar de mensual a anual cuenta como subida; de anual a mensual, como bajada.
- **Licencias extra a mitad de período (P-55)**: comprar más licencias es inmediato y se cobra prorrateado por día; reducir licencias se programa para la renovación y exige que las asignadas no superen la cantidad nueva (409 `SEATS_IN_USE`).
- **Transferencia bancaria Net-30 (P-26, P-69, P-78)**: solo para organizaciones con el **beneficio por organización** `billing.bank_transfer` vigente, que otorga Finanzas desde la consola con vigencia y auditoría (D49, D-034); no depende del código del plan. Entra en R5, junto con la compra de varias licencias (P-69). Se emite una factura con vencimiento a 30 días y la suscripción queda ACTIVE; si la factura no se paga al vencer, pasa a PAST_DUE con el mismo ciclo de gracia (avisos los días 1, 3, 5 y 7, sin cobro automático). El pago lo registra un `PLATFORM_ADMIN` con la referencia bancaria (conciliación manual); el comprobante fiscal se emite **al facturar** (P-52), porque la empresa lo necesita para pagar.
- **Retenciones del pagador en Net-30** (D50, *pendiente de C-12*): una institución agente de retención paga el neto y entrega el certificado. `manualPayment` guarda el monto recibido, el monto retenido, el tipo de retención y el certificado; la factura queda `PAID` cuando pago neto + retenciones = total.
- **Compra por moneda y lista de espera** (D45, D47, P-79, P-80, D-036): `PlanPurchasability` responde `WAITLIST` para una moneda cuyo motor no está habilitado, aunque el plan sea `SELF_SERVE`. Un checkout en esa moneda responde 409 `PLAN_NOT_AVAILABLE` y la interfaz ofrece "Avisarme cuando pueda comprar". La lista guarda país y moneda: al abrir el checkout en pesos (`checkout:open-ars`, D-AC) solo se avisa (`plan.purchase_available`) a quienes esperan ARS; a los de USD, en R5b.
- **Cuentas internas** (D52, D-042): `organization.accountKind` (`CUSTOMER` \| `INTERNAL`). Una cuenta interna con el beneficio `billing.checkout_early_access` puede comprar aunque el plan esté en `WAITLIST`; una externa no. Las internas no entran en MRR, conversión ni "suscripciones pagas" de la consola: aparecen aparte como "Internas".

### Modelo de cobro

Detalle y fundamentos en [[Investigación - Motor de facturación]]. Cada regla de esta sección tiene su decisión `D-xxx` en el registro de decisiones de cobro del repo ([[#Registro de decisiones de cobro]]).

#### Motores y puertos (P-29, P-30, P-56)

| Moneda | Motor (`BillingEngine`) | Cobro (`PaymentGateway`) | Comprobante (`InvoiceIssuer`) |
|---|---|---|---|
| ARS (país de facturación AR) | `InHouseBillingEngine`: calcula, factura, renueva, reintenta y reembolsa con `Clock` inyectable | `MercadoPagoPaymentGateway` (primera, acreditación a 18 días), `MobbexPaymentGateway` (segunda), `BankTransferGateway` (Net-30) | `ArcaInvoiceIssuer` (WSAA + `wsfev1`): factura C en monotributo; A o B en responsable inscripto |
| USD (resto del mundo) | `PaddleBillingEngine`: Paddle es el vendedor legal y su motor manda (prorrateo, impuestos del cliente, dunning). Tribu mantiene una **proyección local** de la suscripción actualizada por webhook | `PaddlePaymentGateway` (checkout, webhooks, reembolsos; no dispara cobros: `providerManagedRenewal = true`) | `ArcaInvoiceIssuer` (`wsfexv1`): una **factura E a Paddle** por cada liquidación (*payout*) que Paddle le paga a Tribu, no al cliente final |

- El resto del sistema solo ve la proyección local `subscription` (estado, plan, licencias, `gridVersionId`, fin de período). `EntitlementPolicy` no sabe qué motor hay detrás.
- **Mercado Pago tiene dos modos** detrás del mismo adapter (P-50, P-56), elegidos por configuración `billing.ars.mercadoPagoMode`:
  - `AUTOMATIC_PAYMENTS` (objetivo, requiere aprobación comercial de "Pagos automáticos"): tarjeta guardada y cobro disparado por el motor con `stored_credential.payment_initiator = merchant`, sin reintentos del proveedor. Un solo reloj: el nuestro.
  - `PREAPPROVAL` (mientras no aprueben lo anterior): *preapproval* sin plan; el motor finaliza la factura de renovación 2 días antes del fin de período y actualiza el monto (`PUT /preapproval/{id}`); Mercado Pago cobra en su fecha y reintenta con su propio esquema. Los prorrateos y la compra de licencias se cobran como pago suelto con el cliente presente. La diferencia de dunning queda registrada como decisión aceptada.
- **Mobbex** usa suscripción de tipo manual con `POST …/execution` (monto variable y referencia única) y `no_retry`, para que los reintentos los decida el motor.
- El adapter de cada medio de pago guarda `gatewayId` en la suscripción: los tokens de tarjeta **no se migran** entre pasarelas. Cambiar la pasarela por defecto (`billing.ars.defaultGateway`) solo afecta a suscripciones nuevas.
- La comisión real y las retenciones (IIBB por SIRTAC/SIRCUPA) se leen de la liquidación o del webhook de cada pasarela, nunca de una tabla hardcodeada; se guardan en `paymentAttempt.feeCents` y `netCents`.
- La moneda de una suscripción **no cambia nunca**: cambiar de país de facturación es una suscripción nueva.
- **Alcance (H3-11)**: la fila USD (`PaddleBillingEngine`, `PaddlePaymentGateway`, la factura E a Paddle y `paddlePayout`) es de **R5b** (P-80). `MobbexPaymentGateway` y el cambio de pasarela por defecto (F8-116) son **post-MVP** (P-100, que supera a P-56: se reabre solo si Mercado Pago no aprueba "Pagos automáticos"): en el MVP la pasarela ARS es Mercado Pago.
- **`FakeApprovingPaymentGateway`** (entorno `shadow`, D51): aprueba los cobros y simula la liquidación a 18 días con comisión y retención configurables; rechaza los cobros de las organizaciones marcadas, para ensayar el dunning. Se elige con `TRIBU_PAYMENT_GATEWAY_PROVIDER=fake-approving` (D76), nunca en producción.

#### Factura comercial

- **Origen de la factura** (`invoice.origin`, D54): `ENGINE` (las del motor) o `PREPAID_IMPORT` (las crea `presale:import` a partir de una venta de preventa ya facturada a mano, ver [[#Preventa y migración al motor]]). Las importadas llevan número `PRE-{pv}-{número}` (punto de venta y número de la factura C manual), no consumen `invoiceNumberSequence`, nacen `PAID` y su `fiscalDocument` nace `AUTHORIZED` con el CAE de la factura manual, sin consumir `fiscalSequence`. También pasan por `InvoiceComposer` (`composeImported`), así el punto único de emisión (D-007) no cambia.
- **Dos documentos distintos**: la factura comercial del motor (`invoice`, numerada por Tribu como `TRB-AAAA-NNNNNN`, correlativa por año, asignada al finalizar) y el comprobante fiscal de ARCA (`fiscalDocument`, con CAE, numerado por ARCA por punto de venta y tipo).
- **Un único punto de emisión**: `InvoiceComposer` es el único que crea una `Invoice` (alta, renovación, prorrateo de plan, prorrateo de licencias, Net-30). Un test de arquitectura (dependency-cruiser) falla si otro archivo la instancia.
- **Estados**: `DRAFT` (se arma y se puede recalcular; sin número) `→ OPEN` (finalizada: numerada e **inmutable**) `→ PAID` (pagos imputados por el total, o total cero) · `OPEN → VOID` (anulada antes de cobrar) · `OPEN → UNCOLLECTIBLE` (fin del dunning sin cobro) · `UNCOLLECTIBLE → PAID` (pago tardío registrado). Un `DRAFT` se puede descartar. Ninguna otra transición es válida (409 `INVALID_INVOICE_TRANSITION`).
- **Lo emitido no se edita**: se anula (`VOID`, solo sin pagos imputados) o se compensa con una **nota de crédito** (`creditNote`) total o parcial. Si la factura ya tiene comprobante fiscal autorizado (caso Net-30), anularla emite además una nota de crédito fiscal por el total.
- **Líneas** (`invoiceLine`): `RECURRING` (licencias del período), `VOLUME_DISCOUNT`, `COUPON` (una por descuento aplicado), `PRORATION_CREDIT`, `PRORATION_DEBIT`, `SEAT_PRORATION`, `ONE_OFF`. Cada línea guarda período cubierto, cantidad, precio unitario, monto y, si es prorrateo, numerador y denominador en días ("21 de 31 días").
- **Impuestos por alícuota** (`invoiceTax`): una fila por alícuota con base y monto. En monotributo no hay filas de IVA (factura C).
- **Copia congelada** de los datos fiscales del cliente (`billingSnapshot`) y del perfil fiscal de Tribu vigente (`sellerFiscalProfileId`) al finalizar. Cambiar el `billingProfile` después no altera facturas emitidas.
- **Clave natural única** `chargeKey` = `subscriptionId:periodStart:motivo` (`RENEWAL`, `ACTIVATION`, `PLAN_CHANGE:{changeId}`, `SEATS:{changeId}`, `BANK_TRANSFER`), con índice único sobre facturas no anuladas: es la última barrera contra el doble cobro (job y acción del usuario a la vez, webhook repetido).
- **Saldo a favor** (`customerBalance`, por organización y moneda): se genera por sobrepago de una transferencia o por un crédito de prorrateo mayor que el débito; se descuenta del **total a cobrar** de la próxima factura, nunca de la base imponible.
- **Invariante** (lo chequea el `BillingInvariantChecker` por SQL): total de cada factura no anulada = pendiente + pagos imputados netos de devoluciones + notas de crédito. Ninguna deuda desaparece sin documento.

#### Orden de cálculo de una factura

1. **Precio de lista** del período: la `priceVersion` que corresponde según [[#Resolución del precio en cada factura]] (alta: la vigente; renovación: D-027), por cantidad de licencias. La línea guarda su `priceVersionId` (D-031). El **precio anual es un `price` propio** con período `YEAR` (no se deriva del mensual con un porcentaje); la consola puede sugerirlo con `annualDiscountPercent`, pero lo que se guarda y se cobra es su versión.
2. **Descuento por volumen**: `perExtraSeatDiscount × (licencias − 1)`, línea `VOLUME_DISCOUNT`.
3. **Cupones**, sobre el subtotal ya descontado por volumen, **en el orden en que se aplicaron** (`discount.position`). Un cupón de monto fijo nunca deja la base por debajo de cero.
4. **Prorrateos** (cambio de plan o de licencias): crédito y débito sobre el precio unitario **ya descontado** (volumen y cupones vigentes); no reciben descuentos adicionales.
5. **Base imponible** = suma de las líneas netas.
6. **Impuestos** según el perfil fiscal de Tribu vigente al finalizar: monotributo, ninguno (factura C); responsable inscripto, IVA 21 % para A y B; factura E, 0 %. Con `pricesIncludeTax = true` (solo RI), la base se obtiene como `total / 1,21` redondeada HALF_UP y el IVA es `total − base`, para que el total publicado no cambie.
7. **Saldo a favor** se descuenta del total a cobrar (`amountDue`), no de la base.
8. **Redondeo HALF_UP a centavos por línea** al materializarla (sobre el valor absoluto, conservando el signo); el total es la suma de las líneas redondeadas (P-53). Toda división pasa por `Money.divideRounded(numerator, denominator)` con `bigint`; nunca `number`.

**Ejemplo 1 — alta anual en ARS** (montos de ejemplo). Pro Business, 3 licencias, anual. `priceVersion` vigente del `price` anual = ARS 115.200,00 por licencia; `perExtraSeatDiscount` anual = ARS 9.600,00; código `LANZAMIENTO15` = cupón 15 % `ONCE`.

| Línea | Cálculo en centavos | Monotributo (factura C) | Responsable inscripto, precios sin IVA (factura A) |
|---|---|---|---|
| `RECURRING` Licencias Pro × 3 | 3 × 11.520.000 = 34.560.000 | 345.600,00 | 345.600,00 |
| `VOLUME_DISCOUNT` | −2 × 960.000 = −1.920.000 | −19.200,00 | −19.200,00 |
| `COUPON` `LANZAMIENTO15` (15 %) | 32.640.000 × 15 / 100 = −4.896.000 | −48.960,00 | −48.960,00 |
| Base imponible | 27.744.000 | 277.440,00 | 277.440,00 |
| `invoiceTax` IVA 21 % | 27.744.000 × 21 / 100 = 5.826.240 | — | 58.262,40 |
| **Total** | | **ARS 277.440,00** | **ARS 335.702,40** |

La renovación del año siguiente no lleva el 15 % (`ONCE`) y usa la versión que le corresponde según D-027 (F8-32).

#### Prorrateo (P-23, P-53, P-55)

- **Granularidad por día**, con los días contados en `America/Argentina/Buenos_Aires` para ARS: `díasRestantes` = días desde la fecha del cambio (inclusive) hasta el fin del período (exclusive); `díasDelPeríodo` = días del período actual. Un cambio a las 23:30 del 10-dic (02:30 UTC del 11-dic) cuenta como 10-dic.
- **Subida de plan**: `PRORATION_CREDIT` = −precio neto anterior × días restantes / días del período; `PRORATION_DEBIT` = precio neto nuevo × días restantes / días del período. Cada línea se redondea por separado.
- **Licencias extra**: `SEAT_PRORATION` = precio neto por licencia adicional × licencias agregadas × días restantes / días del período. El precio neto por licencia adicional es `unitAmount − perExtraSeatDiscount`. Las licencias quedan disponibles al aprobarse el pago.
- **Vista previa = cobro**: la vista previa (`/plan-change/preview`, `/seats/preview`) devuelve un `prorationDate`; el cambio confirmado con ese mismo `prorationDate` (válido 30 minutos) cobra exactamente lo mostrado.
- En USD el prorrateo lo hace Paddle; las diferencias con el motor propio se documentan en el registro.

**Ejemplo 2 — subida de plan.** Básico mensual a ARS 6.000,00 por licencia, 3 licencias, sin descuento por volumen, período 1-dic → 1-ene (31 días). El 11-dic sube a Pro a ARS 12.000,00. Quedan 21 de 31 días.

| Línea | Cálculo exacto | HALF_UP |
|---|---|---|
| `PRORATION_CREDIT` Básico no usado | −1.800.000 × 21 / 31 = −1.219.354,84 | −12.193,55 |
| `PRORATION_DEBIT` Pro restante | 3.600.000 × 21 / 31 = 2.438.709,68 | 24.387,10 |
| Base | | 12.193,55 |
| IVA 21 % (solo RI) | 1.219.355 × 21 / 100 = 256.064,55 | 2.560,65 |
| **Total hoy** | | Monotributo **ARS 12.193,55** · RI **ARS 14.754,20** |

**Ejemplo 3 — licencias extra.** Pro mensual a ARS 12.000,00 con `perExtraSeatDiscount` = ARS 1.000,00, 3 licencias, período 1-dic → 1-ene. El 11-dic pasa a 5 licencias: 2 × 1.100.000 × 21 / 31 = 1.490.322,58 → **ARS 14.903,23** (monotributo). La renovación del 1-ene cobra 5 × 12.000,00 − 4 × 1.000,00 = **ARS 56.000,00**.

#### Dunning y reintentos (P-53)

- El día 0 es la fecha del cobro de renovación fallido (o el día siguiente al vencimiento de una factura Net-30). La suscripción pasa a `PAST_DUE` y guarda `pastDueSince`.
- **Reintentos los días 1, 3, 5 y 7** a las 10:00 hora argentina, cada uno con su `paymentAttempt` y clave de idempotencia `{invoiceId}:{attemptNumber}`. Aviso por email en cada fallo y banner en la app.
- Si un reintento se aprueba: `ACTIVE`, se quita el banner, **el período y el ancla no se corren** y el comprobante fiscal sale con la fecha del cobro.
- Si fallan todos: el día 8 a las 00:00 hora argentina la suscripción pasa a `EXPIRED` (vuelve a Free) y la factura a `UNCOLLECTIBLE`.
- En Net-30 no hay cobro automático: los días 1, 3, 5 y 7 son avisos.
- En Paddle y en Mercado Pago modo `PREAPPROVAL` reintenta el proveedor; la proyección local sigue sus webhooks.

#### Calendario

- **Ancla de facturación**: se guarda el día original (`billingAnchorDay`, y el mes en el anual). Si el mes no tiene ese día, se usa el último (31-ene → 28-feb → 31-mar; 29-feb-2028 en bisiesto).
- **Precio que cambia el mismo día de la renovación**: una versión con `effectiveFrom` = inicio del nuevo período ya cuenta (`effectiveFrom ≤ inicio`), siempre que además se cumpla el plazo de aviso de D-027.
- **Aviso de renovación**: 7 días antes del fin del período se envía "Tu suscripción se renueva el {fecha} por {monto}" con el monto calculado por la vista previa. Ese monto queda **congelado** en `renewalNotice` para esa renovación: si después se carga un precio nuevo con vigencia anterior a la renovación, esa renovación cobra lo avisado.
- **Jobs por `DueWorkRunner`**: renovación (`subscription.renew`), reintentos del dunning, vencimiento de `INCOMPLETE`, activación y vencimiento de versiones de precio y `price.index-adjust` los dispara el `DueWorkRunner` con el `Clock` inyectado (C6, C7), nunca un horario fijo de pg-boss ni `now()` de Postgres; así el `FakeClock` y el `OffsetClock` gobiernan todo el ciclo.
- Todos los cortes de período y los jobs usan `America/Argentina/Buenos_Aires` explícita; la suite temporal corre también con `TZ=UTC`.

#### Precios versionados (P-72 a P-75)

Reemplaza a `planPrice`. Sale del modelo probado en agustina-bermejo-app (`billing/pricing`, migraciones V94 y V105), adaptado a TypeScript y Drizzle; las lecciones que se trasladan están en [[#Lecciones trasladadas de agustina-bermejo-app]].

**Módulo (D39).** El modelo de precios (`price`, `priceVersion`, `priceVersionStatusChange`, `priceAdjustmentRule`, `priceAdjustmentEvaluation`, `priceIndexValue` y `priceChangeNotice`) vive en el módulo **`pricing`**, no en `billing`. Dependencias: `pricing → entitlements` y `billing → pricing`; `billing` lo consume para cotizar, facturar y renovar, y `entitlements` nunca carga montos.

**Modelo.**
- **`Price` (identidad)**: plan × línea × moneda × período (`MONTH` | `YEAR`). Es estable: suscripciones, catálogo y reglas de ajuste apuntan al `price`, no a un monto. El plan Gratis no tiene `price` (R82.13 de la Fase 8.2).
- **`PriceVersion` (valor)**: `unitAmount` por licencia, `perExtraSeatDiscount` (≤ `unitAmount`), `effectiveFrom` (fecha; rige desde las 00:00 hora argentina), motivo (10 a 1.000 caracteres), origen (`INITIAL`, `MANUAL` o `INDEX_ADJUSTMENT`), quién propuso, quién decidió y cuándo. **Inmutable**: cambiar un precio es crear una versión nueva (trigger en la base, `PRICE_IMMUTABLE`).
- **`PriceVersionStatusChange`**: una fila append-only por transición (de, a, evento, actor persona **o** proceso, fecha y motivo). Es el historial que muestra la consola.
- **`PriceAdjustmentRule`**: ajuste por índice de un `price` en ARS (ver abajo).

**Máquina de estados** (tabla de transiciones como dato, `PriceVersionStateMachine`; cualquier otro par estado × evento lanza 409 `INVALID_PRICE_VERSION_TRANSITION`):

| Desde | Evento | Hacia | Quién |
|---|---|---|---|
| — | `PROPOSE` | `PROPOSED` | Staff (`MAKER_CHECKER`) o el job de ajuste por índice |
| — | `PUBLISH_FOR_FUTURE` / `PUBLISH_FOR_TODAY` | `SCHEDULED` / `EFFECTIVE` | Staff en modo `SINGLE_STEP` (propone y aprueba en un paso, `directPublication = true`) |
| `PROPOSED` | `APPROVE_FOR_FUTURE` / `APPROVE_FOR_TODAY` | `SCHEDULED` / `EFFECTIVE` | Aprobador (`effectiveFrom` > hoy o = hoy) |
| `PROPOSED` | `REJECT` | `REJECTED` | Aprobador, con motivo obligatorio |
| `PROPOSED` | `WITHDRAW` | `WITHDRAWN` | Quien la propuso, o el job de ajuste al reemplazar su propia propuesta |
| `PROPOSED` | `EXPIRE` | `EXPIRED` | Job, si llega `effectiveFrom` sin decisión |
| `SCHEDULED` | `REACH_START` | `EFFECTIVE` | Job de activación (00:05 hora argentina) |
| `SCHEDULED` | `CANCEL` | `CANCELLED` | Staff, con motivo, solo si `effectiveFrom` > hoy |
| `EFFECTIVE` | `SUPERSEDE` | `SUPERSEDED` | Al pasar a `EFFECTIVE` la siguiente |

- **Una sola propuesta abierta por precio** (`SingleOpenPriceProposalPolicy` + índice único parcial `where status = 'PROPOSED'`): la segunda da 409 `PRICE_PROPOSAL_ALREADY_OPEN`.
- **`price:publish`** (CLI de operación, desde K2; D70): crea la versión con el mismo método de dominio de transición que usa la consola (`Price.publish`, eventos `PUBLISH_FOR_TODAY` o `PUBLISH_FOR_FUTURE`) y su fila de `priceVersionStatusChange`; nunca escribe filas a mano. El test de las 88 combinaciones de `PriceVersionStateMachine` incluye ese camino y acepta las filas ya existentes.
- **Lista congelada entre D-LA y D-AC** (D71): desde que `launch:open` registra D-LA hasta que `checkout:open-ars` registra `checkoutOpenedAt`, `PricePublicationPolicy` rechaza proponer, publicar o aprobar una versión de cualquier `price` (409 `PRICE_LIST_FROZEN`). El último ajuste manual antes de D-AC es la lista revisada de R4a, que es también el precio de la ola 2. Las reglas de IPC siguen en `DRY_RUN` y no crean versiones. La vista previa de una publicación anterior a D-LA avisa si su `effectiveFrom` cae después de la D-LA prevista.
- **Sin retroactivos**: `effectiveFrom` ≥ hoy (hora argentina) al proponer o publicar (409 `PRICE_RETROACTIVE`). Aprobar una propuesta cuyo `effectiveFrom` ya pasó la vence y responde 409 `PRICE_PROPOSAL_NOT_OPEN`.
- No hay dos versiones `SCHEDULED`/`EFFECTIVE` con el mismo `effectiveFrom` en un precio (índice único parcial).
- Activación: un job por precio en su propia transacción con `SELECT … FOR UPDATE` sobre `price`; si había más de una `SCHEDULED` vencida (job caído), activa en orden y deja las intermedias `SUPERSEDED`, con todas sus filas de historial. La falla de un precio no frena a los demás.
- **Aprobación configurable (P-75)** por `TRIBU_PRICE_APPROVAL_MODE`: `SINGLE_STEP` (al inicio: quien tiene `prices.propose` y `prices.approve` publica directo) o `MAKER_CHECKER` (quien aprueba tiene que ser otra persona: 403 `PRICE_SELF_APPROVAL`). Es variable de entorno y no un switch de la consola, para que bajar el control no se pueda hacer desde la misma consola (mismo criterio que CD-4). Una propuesta automática por índice **siempre** necesita la aprobación de una persona, en los dos modos.

##### Resolución del precio en cada factura

- **Alta (checkout), cambio de plan y cambio de período**: la versión vigente del `price` destino en ese instante, es decir la `SCHEDULED` o `EFFECTIVE` de `effectiveFrom` más reciente que ya empezó (D-033). Es una compra nueva al precio de lista.
- **Renovación (P-73, D-027)**: la suscripción guarda `priceId` y `contractedPriceVersionId`. En cada renovación se elige, entre las versiones del mismo `price` en `SCHEDULED`, `EFFECTIVE` o `SUPERSEDED` con `effectiveFrom ≤ inicio del nuevo período` **y** con un `priceChangeNotice` a esa suscripción enviado al menos **30 días** antes del inicio del período, la de `effectiveFrom` más reciente. Además, el **primer** cambio de precio de una suscripción solo aplica en una renovación cuyo período empiece al menos **3 meses** después del inicio de su primer período pago (P-85, D58, D-040); antes de eso sigue la contratada. Si ninguna es más nueva que la contratada, sigue la contratada. La consulta es por fecha: no depende de que el job de activación haya corrido (D-033).
  - Por eso una versión ya `SUPERSEDED` se puede seguir cobrando a quien no llegó a cumplir el plazo de la siguiente (F8-126).
  - **El anual mantiene su precio todo el año**: solo renueva una vez por año.
- **Prorrateos y licencias extra** a mitad de período usan la versión contratada, no la vigente.
- El **aviso de renovación de 7 días** (D-013) ya calcula con esta regla. Si se cancela una versión `SCHEDULED` que ya figuraba en avisos de renovación enviados, se recalculan esos `renewalNotice` y se reenvía el aviso con el monto nuevo.
- Migración a un plan sucesor (Fase 8.2, R82.17): toma la versión `EFFECTIVE` del `price` del sucesor; el aviso de retiro de ≥ 30 días cumple el plazo.
- En USD, `PaddleBillingEngine` crea un *price* de Paddle por cada `priceVersion` (`providerPriceRef`) y, cuando una suscripción cumple la regla, cambia sus ítems para el próximo período sin prorrateo. *A verificar en el spike de Paddle*.

**Aviso de cambio de precio (P-73).** Al pasar una versión a `SCHEDULED` o `EFFECTIVE`, el outbox (`PriceVersionScheduled`) genera un `priceChangeNotice` por cada suscripción viva (`ACTIVE`, `PAST_DUE`) de ese `price`, salvo las que terminan (`cancelAtPeriodEnd`) antes de que el precio les aplique. Se notifica con la clave nueva **`billing.price_change_notice`**: categoría `BILLING` (obligatoria: email y campana no se pueden apagar, R-NOT.5), a los contactos de facturación, ✉️ 🔔, `dedupeKey` `billing.price_change_notice:{priceVersionId}:{subscriptionId}`. Texto: "El precio de tu plan {plan} cambia de {monto actual} a {monto nuevo} por licencia por {período}. Se aplica desde tu renovación del {fecha}. Puedes desactivar la renovación sin cargo antes del {fecha}", con un link directo a "Desactivar renovación automática" en Facturación (P-76). Si la versión se cancela, sale **`billing.price_change_cancelled`** ("Cancelamos el cambio de precio de tu plan {plan}: tu próxima renovación sigue en {monto}"), con la misma categoría y canales. `priceChangeNotice.sentAt` es la hora en que se creó la notificación; sin fila no hay cambio de precio para esa suscripción. Las dos claves se suman al catálogo de [[Spec - Notificaciones]] (no se editó).

**Ajuste por índice en ARS (P-74).**
- `priceAdjustmentRule` por `price` en ARS: índice (`IPC_NATIONAL`, nivel general de INDEC; o `USD_BNA_OFFICIAL`, conversión de una referencia en USD al dólar oficial BNA con tope por ajuste `capBasisPoints`, que **solo admite `mode = OFF`** hasta una nueva decisión, P-76), periodicidad (**solo `QUARTERLY` en el MVP**, P-76 y D75; la columna se mantiene para sumar otra después sin cambiar el esquema), paso de redondeo (`roundingStepCents`, por ejemplo 50.000 = $ 500,00), **ancla** (`anchorAmountCents`, `anchorSeatDiscountCents`, `anchorIndexPeriod`), última evaluación (`lastEvaluatedPeriod`), última propuesta (`lastProposedVersionId`) y **`mode`** (`OFF` \| `DRY_RUN` \| `ON`, reemplaza a `active`). Un precio en USD no admite regla (409 `PRICE_ADJUSTMENT_NOT_SUPPORTED`): USD se ajusta a mano.
- Valores del índice en `priceIndexValue` (período, valor con 4 decimales guardado como entero escalado, fecha de publicación y fuente). Los trae el puerto `PriceIndexProvider` (adapter de INDEC por la API de series de tiempo de datos.gob.ar, *a verificar*; respaldo: carga manual desde la consola; `FakePriceIndexProvider` en tests).
- El job `price.index-adjust` corre a diario a las 09:00 hora argentina. Cuando hay un valor nuevo para el período que toca (por **trimestre calendario**: evalúa en enero, abril, julio y octubre con el último IPC publicado, D59), calcula `monto = redondeo al paso HALF_UP de (ancla × I_nuevo / I_ancla)`, con **una sola** operación de redondeo y sin `number` (`Money.multiplyRatioRoundedToStep`). Lo mismo para el descuento por licencia.
  - Si el monto redondeado es igual al de la última versión `SCHEDULED`/`EFFECTIVE`: no propone nada y solo actualiza `lastEvaluatedPeriod`.
  - Si no: crea una `priceVersion` `PROPOSED` con origen `INDEX_ADJUSTMENT`, `effectiveFrom` = día 1 del mes siguiente, motivo "Ajuste por IPC: +{x} % ({período ancla} → {período nuevo})" y la foto de los valores del índice.
  - Si ya hay una propuesta abierta **del mismo job**, la retira (`WITHDRAWN`, actor proceso) y crea la nueva. Si la abierta es **manual**, no propone y deja la alerta `billing.price_index.blocked`.
- **`mode`**: en `OFF` el job no evalúa la regla. En `DRY_RUN` evalúa igual pero **no crea versiones ni avisos**: registra una fila en `priceAdjustmentEvaluation` (período, valor del índice, monto y descuento por licencia que propondría y resultado). En `ON` propone como se describe arriba y también deja su fila de evaluación.
- **Seed y apertura** (P-76, D59, D-041): el seed crea reglas `QUARTERLY` `IPC_NATIONAL` sobre los 4 `price` en ARS (Completo Business y Educación, mensual y anual) en `DRY_RUN`; hasta D-AC los ajustes de lista son manuales. `checkout:open-ars` las pasa a `ON`.
- El ancla **solo cambia cuando se aprueba una versión manual** (pasa a su monto, con el último período publicado del índice). Las versiones por índice no la mueven: así el redondeo no se acumula de una evaluación a la otra.
- Si el índice del período no aparece 5 días después de su fecha esperada de publicación: alerta `billing.price_index.stale`.

**Vista previa de impacto (`PriceChangeImpact`).** Para una propuesta, antes de decidir: suscripciones alcanzadas (`ACTIVE` y, aparte, `PAST_DUE`), MRR actual y propuesto **en la moneda del precio** con la definición de CD-18 (neto de volumen y de cupones `REPEATING`/`FOREVER`, sin impuestos, anual ÷ 12, HALF_UP al final), diferencia, primera y última fecha en que el precio nuevo aplica según D-027 y D-040 (3 meses pagos) y cuántas suscripciones cambian por mes. Usa el mismo `InvoiceComposer` en modo cálculo que las facturas, así lo que se muestra es lo que se va a cobrar.

**Precio fundador de los pilotos (P-66): cupón `FOREVER`, no un `Price` propio.**
- **La promesa es "50 % del precio vigente"** (P-84), nunca un monto fijo: el descuento sigue a los cambios de lista y a los ajustes por IPC.
- Cada organización piloto recibe un `coupon` "Precio fundador" (50 %, `FOREVER`, `eligiblePlanCodes` con el plan pago y sus sucesores) y un `couponCode` atado a esa organización (`organizationId`). El checkout lo trae precargado ("Tu precio fundador ya está aplicado"); como es el único código de la compra (D-009), no se suma otro.
- Por qué no un `Price` propio: (1) la identidad de `Price` es plan × línea × moneda × período; un precio por grupo de clientes agregaría una dimensión que rompe el catálogo, el MRR y la vista de impacto; (2) un porcentaje sigue solo a los ajustes por IPC y a los cambios de lista, mientras que un `Price` aparte necesitaría su propia regla, sus propias aprobaciones y se desfasaría; (3) la factura lo muestra como línea `COUPON` "Precio fundador −50 %", que es transparente para el piloto; (4) terminarlo, si algún día se decide, es cerrar el `discount` con aviso, sin migrar suscripciones; (5) es el mismo mecanismo que CD-14 ya usa para precios negociados.
- El piloto recibe los avisos de cambio de precio como cualquier cliente: su monto sube en la misma proporción y con el mismo plazo de 30 días.
- **Un solo canje** (P-82, D57): `couponCode.maxRedemptions = 1`. Si el piloto nunca compra, `couponCode.validUntil` = D-FB + 30 días (fin de su acceso gratis + 30 días, P-89) y el código vencido libera su lugar del tope de 50 (D56).
- **Alcance**: aplica a **todas** las licencias de la organización, incluidas las que sume después (P-84): la línea `COUPON` se calcula sobre el subtotal de `RECURRING` y de `SEAT_PRORATION`.
- **Fin** (P-84, D57): el `discount` termina **en el acto** con la baja voluntaria (`CANCELLED`, o `EXPIRED` al fin de un período con `cancelAtPeriodEnd`) o con el `EXPIRED` por dunning, y guarda `discount.endedReason` (`SUBSCRIPTION_CANCELLED` \| `SUBSCRIPTION_EXPIRED`). El `EXPIRED` por mora de Net-30 sigue la misma regla cuando A-14 defina la mora (*pendiente del abogado*). Una compra nueva con el mismo código responde 409 `PROMO_CODE_NOT_APPLICABLE` con `reason: ALREADY_REDEEMED`.
- **Alta de pilotos** (D56): `pilot:enroll` cierra en el lanzamiento abierto (D-LA) y con tope de 50 organizaciones.

**Preaviso legal en Argentina (verificación del 27-nov, búsqueda web; validar con un abogado antes de cobrar).**
- No encontré una norma que fije un plazo de preaviso específico para aumentos de un servicio de suscripción de software. La Ley 24.240 obliga a respetar los términos y condiciones pactados (art. 19) y regula la baja del servicio (art. 10 ter). La Resolución SC 316/2018 exige un "botón de baja" visible en la web, y la Disposición 357/2021 lo extendió a otros servicios por suscripción, como streaming.
- El plazo de 60 días que exige ENACOM para registrar cambios de precio alcanza a licenciatarios TIC (internet, TV paga, telefonía), no a un SaaS.
- Riesgo a revisar (de conocimiento previo, no confirmado en esta búsqueda): el art. 37 de la Ley 24.240 y el Código Civil y Comercial tratan como abusivas las cláusulas que permiten al proveedor modificar el contrato en forma unilateral. El aviso de 30 días, la posibilidad de desactivar la renovación antes de que aplique el aumento y la explicación del motivo en Términos reducen ese riesgo.
- Conclusión: **sin verificar** que exista una obligación concreta; los 30 días de P-73 son una decisión de producto, no un requisito legal confirmado. Fuentes: [Ley 24.240](https://www.argentina.gob.ar/normativa/nacional/ley-24240-638/texto), [Res. 316/2018](https://www.argentina.gob.ar/normativa/nacional/norma-310734/texto), [Disp. 357/2021](https://www.argentina.gob.ar/normativa/nacional/norma-350429/texto), [Res. ENACOM 1466/2020](https://www.argentina.gob.ar/normativa/nacional/norma-345455/texto).

##### Lecciones trasladadas de agustina-bermejo-app

| Lección (origen) | Cómo queda en Tribu |
|---|---|
| Identidad separada del valor (`Price` + `PriceVersion`, V105) | Igual; la factura apunta a la versión (`invoiceLine.priceVersionId`), no al precio |
| Máquina de estados como tabla de transiciones (`PriceVersionStateMachine`) | `const` tipada con `satisfies` y test exhaustivo estado × evento |
| Historial append-only con actor persona **o** proceso (`price_version_status_change`, check XOR) | `priceVersionStatusChange` con el mismo check y trigger que rechaza `UPDATE`/`DELETE` |
| Doble barrera para "una propuesta abierta": policy + índice único parcial | Igual (`SingleOpenPriceProposalPolicy` + `where status = 'PROPOSED'`) |
| Montos inmutables por trigger (`forbid_price_version_value_change`) | Igual; la app devuelve 409 `PRICE_IMMUTABLE` antes de llegar a la base |
| Checks de la base: rechazo y cancelación con motivo, decisión con quién/cuándo | Igual, como `check` en la migración |
| Activación por precio en transacción propia con lock (`PriceLocker`, `REQUIRES_NEW`) y log de corrida | Igual con pg-boss; métricas de activadas y fallidas |
| Resolución por fecha que incluye `SUPERSEDED` (índice de resolución) | Igual; además filtra por el aviso de 30 días (D-027, D-033) |
| Propuestas que vencen si llega la fecha sin decisión (`EXPIRE`) | Igual, por job |
| Cancelar solo `SCHEDULED` que todavía no rige (`ScheduledPriceVersionCancellablePolicy`) | Igual |
| Impacto con el mismo cálculo que factura (`PriceChangeImpact`) | Igual, por moneda y con cupones vigentes |
| Policies que declaran las decisiones que cubren (`@PolicyRule(decisions=…)`) | Cada policy exporta `decisions: ['D-0xx']` y el test del registro (F8-117) las cruza |
| No se trasladan | El descuento de marketing por versión (en Tribu lo hacen los cupones) y el circuito genérico de `authorization_request` (lo reemplazan `TRIBU_PRICE_APPROVAL_MODE` y los comandos de la consola) |

#### Cupones de precio vs. promociones de features

| | Cupón de precio (esta fase) | Promoción de features (Fase 8.1) |
|---|---|---|
| Qué hace | **Baja el precio** de una factura | **Da features** sin cambiar el precio |
| Modelo | `coupon` (regla: % o monto fijo con moneda; duración `ONCE`, `REPEATING n` períodos o `FOREVER`; planes elegibles) + `couponCode` (lo que tipea el cliente: vencimiento, máximo de canjes, solo primera compra, monto mínimo, organización puntual, pausado) + `discount` (aplicación a una suscripción, con períodos restantes) | `promotion`, `promotionGrant`, `promotionRedemption` |
| Dónde se ingresa | Campo "Código de descuento" del checkout (`couponCode`) | "Canjear código" de Configuración → Plan (`POST /api/entitlements/redeem`) |
| Texto visible | "Código de descuento" | "Código promocional" |

- El checkout acepta **un** código por compra. Un `PLATFORM_ADMIN` puede agregar un segundo cupón a una suscripción (por ejemplo, de retención); se aplican en orden de `position`.
- Un código de una promoción de features ingresado en el checkout, o un código de cupón enviado a `/api/entitlements/redeem`, da 404 `PROMO_CODE_INVALID` con el mismo cuerpo que un código inexistente.
- Un código existente que no aplica (plan no elegible, no es primera compra, monto mínimo, otra organización) da 409 `PROMO_CODE_NOT_APPLICABLE` con `reason`.
- Los cupones de USD los define Paddle (*discounts* de Paddle); el `couponCode` de Tribu en USD se pasa a Paddle por su código.

#### Comprobante fiscal (P-49, P-51, P-52)

- **Perfil fiscal de Tribu versionado** (`sellerFiscalProfile`): condición (`MONOTRIBUTO` o `RESPONSABLE_INSCRIPTO`), CUIT, punto de venta doméstico y de exportación, `pricesIncludeTax` y `validFrom`. El cambio de monotributo a responsable inscripto es **una fila nueva con vigencia futura**, nunca una edición; aplica a las facturas que se **finalizan** desde esa fecha (hora argentina).
- **Tipo de comprobante** (`FiscalDocumentTypeResolver`, Strategy):

| Tribu | Receptor | Comprobante | Código ARCA |
|---|---|---|---|
| Monotributo | Cualquiera en Argentina | C | 11 (NC C: 13) |
| Responsable inscripto | Responsable inscripto o monotributista *(validar con el contador)* | A | 1 (NC A: 3) |
| Responsable inscripto | Consumidor final o exento | B | 6 (NC B: 8) |
| Cualquiera | Exterior (Paddle, por cada liquidación) | E | 19 (NC E: 21) |

- **La nota de crédito es siempre del mismo tipo que el comprobante que compensa**, aunque el perfil fiscal haya cambiado después (una factura C de junio se compensa con NC C en julio aunque Tribu ya sea RI).
- **Cuándo se emite** (P-52): con tarjeta, **al cobrar** (evento `InvoicePaid` del outbox); en Net-30, **al facturar** (evento `InvoiceFinalized`); notas de crédito, al confirmarse la devolución; factura E a Paddle, al registrarse la liquidación. Una factura de total cero no genera comprobante *(validar con el contador)*.
- **Condición frente al IVA del receptor**: se informa en cada pedido de CAE (`CondicionIVAReceptorId`: 1 responsable inscripto, 4 exento, 5 consumidor final, 6 monotributo; validar contra `FEParamGetCondicionIvaReceptor`).
- **Integración directa** (P-51): `ArcaInvoiceIssuer` firma el pedido de acceso con el certificado de Tribu contra **WSAA**, cachea el ticket de acceso hasta 10 minutos antes de vencer (`arcaAccessTicket`), y usa `wsfev1` (C, A, B y sus NC) y `wsfexv1` (E y NC E, con moneda `DOL` y la cotización que corresponda según RG 5616, *validar con el contador*). Certificado y clave privada en el gestor de secretos, nunca en el repo. Homologación en todos los entornos salvo producción.
- **Numeración sin huecos**: la emisión se serializa por (punto de venta, tipo) con `SELECT … FOR UPDATE` sobre `fiscalSequence`. El número a pedir es `FECompUltimoAutorizado + 1`. Un rechazo de ARCA no consume número.
- **Punto de venta manual** (D53, D-039): `sellerFiscalProfile.manualPointOfSale` es el punto de venta exclusivo de la preventa, donde Gabriel emite a mano en "Comprobantes en línea". El motor **nunca** emite ahí: `ArcaInvoiceIssuer` rechaza el pedido antes de llamar a ARCA (lo verifica un test) y `fiscalSequence` no tiene fila para ese punto. No se da de baja mientras haya una cobertura de preventa viva (C-16).
- **Caída de ARCA**: el cobro y la suscripción no se bloquean. El `fiscalDocument` queda `PENDING` y se reintenta a los 1, 5, 15 y 60 minutos y después cada hora hasta 72 h; con más de 6 h en `PENDING` hay alerta. Ante un *timeout* ambiguo, antes de reintentar se consulta `FECompConsultar` por ese número: si ARCA lo autorizó, se guarda ese CAE sin pedir otro.
- **Rechazo por datos** (`REJECTED`): alerta operativa; un `PLATFORM_ADMIN` corrige los datos del receptor del pedido (queda auditado) y reintenta. La factura comercial no se toca.
- El PDF del comprobante lleva CAE, vencimiento del CAE y el **código QR** de ARCA.

#### Conciliación

- **Pasarelas**: un job diario a las 03:00 hora argentina compara los pagos aprobados del día anterior en el proveedor (búsqueda de pagos de Mercado Pago, reporte de Mobbex, liquidaciones de Paddle) contra `paymentAttempt`. Resultado por diferencia (`reconciliationDiscrepancy`): `MISSING_LOCAL` (se reinyecta como `paymentEvent`, idempotente), `MISSING_PROVIDER`, `AMOUNT_MISMATCH`, `STATUS_MISMATCH` (estas tres solo se reportan). Compara el monto **bruto**; la comisión y las retenciones se guardan aparte.
- **Transferencia Net-30**: un `PLATFORM_ADMIN` registra el pago con referencia bancaria (única), fecha, monto recibido y, si corresponde, retenciones del pagador (D50). Neto + retenciones = total → `PAID`; parcial → sigue `OPEN` con el pendiente; de más → el excedente va a saldo a favor.
- **Paddle** (R5b): cada liquidación registra un `paddlePayout` y dispara la factura E a Paddle.
- **Sandbox**: en staging, la conciliación diaria corre también contra el sandbox de Mercado Pago (H-12).

#### Facturación en sombra (D51, D-037)

- La sombra corre en un **entorno aparte `shadow`**: la misma imagen y versión que producción, base `tribu_shadow`, cola propia y adapters por variable de entorno (`TRIBU_PAYMENT_GATEWAY_PROVIDER=fake-approving`, `TRIBU_INVOICE_ISSUER_PROVIDER=arca-homologacion`, `TRIBU_MAILER_PROVIDER=ops-mailbox`, `TRIBU_WEB_PUSH_PROVIDER=disabled`; D76). **Producción no tiene filas de sombra**: no existe `subscription.mode` ni `SHADOW_ENDED`.
- `shadow:sync` corre una vez por día en **un solo sentido**: producción genera un export **firmado y cifrado** (organizaciones piloto y de preventa, `billingProfile`, licencias en uso, precios, versiones, reglas de ajuste, códigos fundador y ventas de preventa) en `BlobStorage`, con el CUIT o DNI, la razón social y los emails **seudonimizados** (hash con sal propia del entorno y formato válido; la clave de cifrado solo existe en `shadow`; D68) y `shadow` aplica las diferencias. Producción nunca lee nada de `shadow`.
- Cada día se verifican los invariantes de cada factura de sombra (suma de líneas = total; `priceVersionId` presente; cupón fundador = 50 % del subtotal; un `chargeKey` por período; comprobante de homologación con el mismo total; **0 suscripciones `PAST_DUE` cuyo período viene de `PREPAID_IMPORT`**, H6-08). Cada semana, Gabriel o el contador recalculan 10 facturas a mano y las registran con `shadow:record-sample --invoice --expected-total --notes` (tabla `shadowSample`). La salida de la sombra exige **30 días seguidos** de invariantes sin diferencias **y 4 semanas seguidas** sin diferencias en la muestra (D68); es criterio de entrada de D-AC.
- **La sombra ejercita la preventa** (H6-08): `shadow:seed-subscriptions` (idempotente) crea una suscripción a Completo por piloto con su cupón fundador y una mezcla configurable de mensuales y anuales, **y además** ventas de preventa importadas: pilotos con `coverageStartsAt` y no pilotos con el fin de la cobertura cerca. Desde S70 corren en `shadow` `presale:import --pending`, `presale:extend-pending-coverage` y el resguardo del job de renovación. Así la renovación al fin de una cobertura importada, el aviso de medio de pago y D72 no corren por primera vez en producción.
- **Entorno visible por configuración** (D76): los comandos `shadow:*` se habilitan con `TRIBU_SHADOW_TOOLS_ENABLED` (solo `true` en `shadow`), y la banda de color de las consolas y del prompt de la CLI sale de `TRIBU_ENV_BANNER` (vacía en producción). Ningún módulo lee el nombre del entorno. El staff tiene usuario y 2FA propios de cada entorno (D68). `shadowSample` vive en el esquema común: la migración es la misma en los cuatro entornos y la tabla queda vacía en producción.

#### Preventa y migración al motor

Aplica P-83, P-84, P-87 a P-92, P-94 y P-98 (decisiones D-039 y D-043 a D-049). Viene de las iteraciones 4, 5 y 6 del plan maestro y de su revisión crítica; donde se contradicen, gana la más nueva.

**Qué es.** Una venta de **un año de Completo pagado por adelantado**, en pesos, solo en Argentina y **fuera del motor de cobro** (P-83). Gabriel emite la factura C a mano en "Comprobantes en línea" de ARCA, en el **punto de venta manual** (`sellerFiscalProfile.manualPointOfSale`, D53), y la registra en la CLI de operación. Cuando el motor existe, absorbe estas ventas sin cobrarlas de nuevo (`presale:import`, D54). Todos los comandos `presale:*` tienen vista previa, motivo, TOTP y auditoría, como el resto de la CLI de la Fase 8.2.

**Para quién, a qué precio y con qué cobertura.**

| Cliente | Precio | Cobertura | Límites |
|---|---|---|---|
| **Organización piloto** (inscripta con `pilot:enroll` antes de D-LA; tope 50) | 50 % del precio anual vigente de su línea, por licencia, sobre **todas** sus licencias. Es el cupón fundador y no se suma otro descuento (P-84, D-009) | Empieza en D-FB y dura 12 meses. **Nunca empieza antes de D-AC** (P-87, P-91, P-94). Hasta entonces sigue con su beneficio gratis de piloto | Opcional: quien no prepaga conserva igual el precio fundador (P-84). Ocupa su lugar del tope de 50 pilotos, no de ventas |
| **Institución privada o empresa no piloto** | Precio anual vigente menos **20 % solo el primer año** (cupón `ONCE`, P-88) | Desde el pago, o desde una fecha acordada que no pase de 60 días. **Mientras el checkout no abrió, ninguna cobertura termina** (D72). Al abrir, el fin queda en `max(fin actual, D-AC + 30 días)`. Nunca se acorta | No ocupa lugar del tope de 50. Tope operativo de 20 ventas por ola (`presaleWave.nonPilotSalesCap`) |
| Todas | — | — | Tope fiscal por monto con el dato fiscal al día (P-90, D62, D78) y ventana de la ola (P-92, D65, D73) |

"Precio anual vigente" es la versión `EFFECTIVE` del `price` (`COMPLETE`, línea, `ARS`, `YEAR`) el día del presupuesto. El año queda **congelado** (P-73): no hay ajuste por IPC dentro de la cobertura.

**Lectura de P-91 para los no piloto** (H6-15, a sumar como nota de P-91 en el [[Indice]]). Para un no piloto el servicio empieza al pagar: es lo que compró y lo usa desde ese día. Lo que se aplica de P-91 es su efecto: nadie que pagó pierde días por un atraso de Tribu, porque la cobertura se extiende sin cargo hasta D-AC + 30 días (D72). No hay reembolso por atraso para los no piloto. Texto de su factura (borrador, a confirmar con C-15 y A-18 el 5-abr-2027): "Período de servicio: 12 meses desde el {inicio}. Si al terminar ese período Tribu todavía no abrió la compra en línea, el servicio sigue sin cargo hasta 30 días después de esa apertura".

**Flujo, paso a paso.**
1. **Página `/preventa`** (ver [[#Frontend]]): qué incluye Completo hoy, precio con y sin impuestos nacionales, condiciones y el formulario "Quiero sumarme", que manda un email al buzón de operación y no crea tablas.
2. **Presupuesto**: `presale:quote --org --line --seats [--coverage-start]` crea una `prepaidSale` en `QUOTED` con la `priceVersionId` del día, el cupón aplicable (fundador o de preventa), las líneas y el total, calculados por `PresaleQuoteCalculator` con `Money` y HALF_UP por línea (P-53). Valida, en este orden: ola abierta (409 `PRESALE_CLOSED`), dato fiscal al día (409 `PRESALE_FISCAL_DATA_STALE`), tope fiscal (409 `PRESALE_FISCAL_CAP_REACHED`) y, para un no piloto, tope de ventas de la ola (409 `PRESALE_LIMIT_REACHED`; cuentan las ventas `PAID`, `INVOICED` e `IMPORTED`, no las `REFUNDED`). Validez: 7 días (`quoteValidUntil`). La vista previa muestra si la organización es piloto, cuántos lugares no piloto quedan en la ola, el monto fiscal disponible, la fecha de la última `fiscalTurnoverEntry` y la cobertura. A una venta de piloto se le copia `coverageStartDeadline` de la ola.
   - **Licencias extra**: otra `prepaidSale` con la misma fecha de fin, con monto por día calculado con el VO `ProrationFraction`. La de un piloto referencia el `discount` fundador existente (`prepaidSale.discountId`) y **no vuelve a canjear el código** (H4-22).
3. **Envío**: `presale:mark-sent --sale --channel EMAIL` carga `quoteSentAt`. **D-PV** es el primer `quoteSentAt`: un presupuesto armado y no enviado no abre la preventa.
4. **Cobro**: Gabriel genera a mano en Mercado Pago un link de pago único por el monto exacto, con la referencia corta de la venta, o manda los datos de transferencia. No hay integración con la API ni con los webhooks.
5. **Registro del pago**: `presale:record-payment --sale --method MP_LINK|BANK_TRANSFER --ref --amount --paid-on [--withholding-amount --withholding-type --certificate]` pasa la venta a `PAID`. Valida referencia única (409 `PRESALE_PAYMENT_DUPLICATED`), neto + retenciones = total y presupuesto vigente (409 `PRESALE_QUOTE_EXPIRED`). Un presupuesto hecho dentro de la ola se puede pagar después del cierre mientras siga vigente.
6. **Factura**: `presale:record-invoice --sale --pos --number --cae --cae-due --pdf` pasa la venta a `INVOICED` y guarda el PDF en `BlobStorage`. Valida que el punto de venta sea `manualPointOfSale` (422 `PRESALE_WRONG_POINT_OF_SALE`) y que (punto de venta, tipo, número) no se repita. La factura de un piloto lleva este texto (a confirmar con C-15 y A-18): "Período de servicio: 12 meses desde el fin de tu acceso de piloto. Si al {coverageStartDeadline} ese período no comenzó, puedes pedir el reembolso completo".
7. **Acceso**: para un no piloto, el mismo comando crea un **grant de plan** en `organizationGrant` (Fase 8.1): `planCode = COMPLETE`, `featureKey` null, `kind = GRANT`, `source = PREPAID`, `sourceRef` = la venta, `gridVersionId` = la versión de la grilla del día de la venta, `startsAt` y `endsAt` = la cobertura (D66). El resolver toma la unión de Completo en esa versión y en la vigente; para los límites numéricos gana el más generoso (GD-1). Para un piloto no cambia nada hasta que empieza su cobertura.
8. **Confirmación**: email desde operación con la factura (plantilla fija, no una clave de notificaciones nueva).
9. **Arrepentimiento, baja y reembolso**: en "Configuración → Plan" hay un botón "Arrepentimiento o baja" que crea una solicitud en el buzón de operación (alcance según A-03 y A-18). `presale:refund --sale --reason [--full]` registra la devolución hecha a mano y la **nota de crédito C emitida a mano en el punto de venta manual**; pasa la venta a `REFUNDED` y cierra el grant con `endedReason = REVOKED` o, si ya se importó, recorta o cierra la suscripción importada (D67). `--full` sigue la regla de P-94 (abajo).
10. **Control**: `presale:list` cada semana y `presale:report --month` (desde K3) con lo facturado del mes y los 12 meses móviles. Gabriel lo coteja con el reporte de Mercado Pago y el extracto bancario; no hay conciliación automática.

**Tope fiscal por monto (P-90, D62, D78, D-043).**
- **`presaleFiscalCap`** es una configuración con historial (monto en ARS, fecha desde la que vale, motivo y quién la cargó). Se carga con `presale:set-fiscal-cap` y, desde O3a, en la pantalla de preventa. Valor inicial: el **70 % del tope anual de la categoría** que defina el contador en C-01.
- **`fiscalTurnoverEntry`** registra lo facturado por el CUIT **fuera** de la preventa y del motor (otras actividades de Gabriel, según C-01). Lo carga `fiscal-turnover:record --month --amount --source` una vez por mes; sin otra actividad (AF-00), se carga una entrada en cero. Lo facturado por la preventa y por el motor se suma solo, desde las facturas.
- `presale:quote` suma lo facturado en los 12 meses móviles (por fecha de factura), los presupuestos `QUOTED` vigentes y el presupuesto nuevo, y compara contra el tope vigente. Si se pasa, 409 `PRESALE_FISCAL_CAP_REACHED` con el disponible (`available`).
- **Dato al día** (D78 con el período de gracia de H6-14): exige la `fiscalTurnoverEntry` del mes calendario anterior. Del día 1 al 10 de cada mes acepta la del mes − 2 y la vista previa avisa "Falta cargar lo facturado en {mes}"; desde el día 11, sin la del mes anterior, responde 409 `PRESALE_FISCAL_DATA_STALE` con el último mes cargado. Lo facturado fuera de Tribu en el mes en curso no se ve: lo cubre el margen del 70 %.
- **Alertas**: con el 80 % del tope consumido, email a operación y chip en O3a y O4 (`billing.presale.fiscal_cap`); y un recordatorio de revisar `presaleFiscalCap` con la periodicidad de actualización de las categorías que responda C-01 (`billing.presale.fiscal_cap_review`). Después de D-AC, lo que factura el motor no tiene tope duro: solo la alerta `billing.monotributo.cap` (F8-162).

**Olas (P-92, D65, D73, D-048).**
- **`presaleWave`** guarda número, `opensAt`, `closesAt`, el tope de ventas no piloto, la D-FB prevista el día de apertura, `coverageStartDeadline` y el estado. El precio de una ola es siempre la versión `EFFECTIVE` del día del presupuesto.
- **La apertura es la ejecución de `presale:wave-open --deadline`** (H6-13), y D-PV es siempre ≥ esa apertura. Es el único comando que recibe una fecha prevista como dato, porque la fecha límite **se imprime** en la factura: la vista previa muestra de qué D-FB prevista sale (D-FB prevista + 2 meses). La fecha límite se guarda en la ola, se copia a cada venta de piloto y **no cambia nunca**. `presale:wave-close` cierra a mano; el cierre es automático en `closesAt`.

| Fecha | Regla | Valor con S1 = 4-ene-2027 |
|---|---|---|
| Apertura de la ola 1 | Ejecución de `presale:wave-open` (D-PV prevista) | 14-jun-2027 |
| Cierre de la ola 1 | 31-oct-2027; si la apertura se corre, apertura + 139 días; nunca después del 30-nov-2027 | 31-oct-2027 |
| Apertura de la ola 2 | Publicación de la lista de R4a + 7 días, nunca antes del 14-feb-2028 | 14-feb-2028 |
| Cierre de la ola 2 | Se fija **al abrirla**: `min(apertura + 46 días, D-LA prevista − 1 día)`. Si `launch:open` registra D-LA antes, se adelanta a D-LA − 1 día; un D-LA tardío nunca la alarga (H6-13) | 31-mar-2028 |
| `coverageStartDeadline` de la ola | D-FB prevista el día de `presale:wave-open` + 2 meses | Ola 1: 2-oct-2028 |

- Fuera de una ola abierta, `presale:quote` responde 409 `PRESALE_CLOSED` (con `nextWaveOpensAt` si hay otra programada) y `/preventa` muestra "Preventa cerrada; la próxima abre el {fecha}"; el formulario sigue abierto como lista de interés.
- Si S1 se corre antes de la ola 1, se recalculan las fechas con la tabla; si se corre después, las ventas hechas conservan su fecha límite y la ola 2 toma el pronóstico nuevo. *Pendiente*: si el tope del 30-nov-2027 se mantiene cuando S1 se corre más de 4 semanas (H6-13, pregunta para Gabriel).

**Cobertura de pilotos (P-87, P-91, P-94, D63, D77, D-044, D-049).**
1. `prepaidSale.coverageStartDeadline` se copia de la ola y no cambia; `coverageStartsAt` queda null.
2. En D-AC, `checkout:open-ars` fija **`coverageStartsAt = D-FB`** y agenda el job **`presale:activate-coverage`** para ese instante. Como D-FB = `max(D-AC + 30 días, aviso fundador + 60 días)`, la cobertura siempre empieza **después** de D-AC: no hay períodos retroactivos ni un inicio sin el cobro abierto. A estos pilotos no se les envía `plan.pilot_benefit_end_date`.
3. El job corre en `coverageStartsAt`: ejecuta `presale:import` de esa venta (suscripción con `currentPeriodStart = coverageStartsAt`) y cierra el beneficio de piloto en el mismo instante. Nunca existe una suscripción `ACTIVE` con el período en el futuro.
4. **Reembolso completo** (`presale:refund --full`): permitido si `now ≥ coverageStartDeadline` y (`coverageStartsAt` es null o `now < coverageStartsAt`). Cubre los dos casos: D-AC todavía no ocurrió al llegar la fecha límite, o D-AC ocurrió pero D-FB cae después de la fecha límite; en los dos, el derecho dura desde la fecha límite hasta D-FB. Fuera de eso, 409 `PRESALE_FULL_REFUND_NOT_AVAILABLE`, y aplican el arrepentimiento y la baja (A-02, A-03). Un reembolso completo cancela el job de activación; el beneficio de piloto sigue hasta D-FB.
5. **Aviso del derecho** (P-98, H6-10): el día de la fecha límite, si la cobertura no empezó, se envía `billing.prepaid_refund_available` (email y campana, categoría `BILLING`) y "Configuración → Plan" muestra "Tu año pago todavía no empezó. Puedes pedir el reembolso completo" hasta que la cobertura empiece o la venta pase a `REFUNDED`. Solo hace falta si D-AC pasa del 2-sep-2028; se construye en K6.
6. **`pilot:extend-benefit`** (D77): sobre un piloto con preventa corre `coverageStartsAt` y reprograma el job, **pero se niega** con 409 `PILOT_EXTENSION_PAST_COVERAGE_DEADLINE` si el nuevo D-FB pasaría la fecha límite: una cortesía de soporte nunca crea un derecho de reembolso. Sobre un piloto **sin** compra mueve también `couponCode.validUntil` a nuevo D-FB + 30 días (P-89).

**Extensión sin cargo de los no piloto (D72, H6-04, H6-05, D-044).**
- **Job diario `presale:extend-pending-coverage`** (03:00 hora argentina, por `DueWorkRunner`), activo **mientras `checkoutOpenedAt` es null**. Busca coberturas no piloto con fin ≤ hoy + 7 días y las extiende 30 días (`organizationGrant.endsAt` o `subscription.currentPeriodEnd`), con una fila en `presaleCoverageExtension` (venta, objeto, fin anterior, fin nuevo, motivo `CHECKOUT_PENDING`) y `billing.prepaid_coverage_extended` con la fecha nueva. Es idempotente: dos corridas el mismo día no extienden dos veces.
- **Qué coberturas toma** (H6-04, H6-05): solo de ventas `INVOICED` o `IMPORTED` (nunca `REFUNDED`), y solo si vencen de forma natural:
  - un grant `PREPAID` sin `endedReason` (uno cerrado con `REVOKED` por un reembolso no se toca);
  - una suscripción `ACTIVE` con `cancelAtPeriodEnd = false` cuyo período vigente viene de una factura `PREPAID_IMPORT` **o** de una fila de `presaleCoverageExtension` con motivo `CHECKOUT_PENDING` y `newEndsAt = currentPeriodEnd`. Así las extensiones sucesivas siguen ocurriendo aunque D-AC se atrase varios meses.
- **Resguardo en el job de renovación**: si llega al fin de un período de esos con `checkoutOpenedAt` null, **no genera factura ni pasa a `PAST_DUE`**: aplica la extensión y levanta `billing.presale.coverage_unextended` en O4. Con una baja pedida (`cancelAtPeriodEnd`), la suscripción vence como cualquier otra.
- **Resguardo en el resolver de entitlements**: un grant `PREPAID` vencido por `EXPIRED` con `checkoutOpenedAt` null se lee como vigente y levanta la misma alerta. Uno `REVOKED` no da acceso.
- **Medio de pago**: `billing.payment_method_required` (30, 7 y 1 día antes del fin) solo se envía con el checkout abierto.
- **Costo visible**: O3a y O4 muestran los días de cobertura regalados y su valor proporcional, sumando `presaleCoverageExtension`.

**Importación al motor (D54, D64, D66, D79, H6-06, D-039, D-045).**
- **`presale:import --sale`** importa una venta; **`presale:import --pending`** importa todas las no piloto `INVOICED` sin importar, una transacción por venta, idempotente. Gabriel corre `--pending` desde S74 (inicio de R4c) y cuando quiera después; `checkout:open-ars` lo corre como un paso más. Las de pilotos las importa el job `presale:activate-coverage`.
- **Qué crea, en una transacción por venta**:
  - una `subscription` `ACTIVE`, `interval = YEAR`, `engine = IN_HOUSE`, sin medio de pago, `contractedPriceVersionId` = la del presupuesto, período = la cobertura y **`gridVersionId` = la versión de la venta**, no la vigente (D66: GD-2 conserva lo que la venta compró hasta renovar y GD-1 suma lo nuevo al instante);
  - un `discount`: el fundador `FOREVER` (el mismo si ya existe) o el de preventa `ONCE`, ya consumido;
  - una `invoice` `PAID` con `origin = PREPAID_IMPORT`, número `PRE-{pv}-{número}`, sus líneas con `priceVersionId` y el `chargeKey` que el job de renovación calcularía para el período cubierto (`{subscriptionId}:{inicio de la cobertura}:RENEWAL`);
  - un `fiscalDocument` `AUTHORIZED` con el punto de venta, el número y el CAE de la factura manual, sin consumir `fiscalSequence`;
  - y cierra en el mismo instante el grant `PREPAID` (`endedReason = REPLACED`) o, para un piloto, su beneficio de piloto. La venta pasa a `IMPORTED` con `importedSubscriptionId`.
- **No pasa por `PlanPurchasability`** (H6-06): cumple una venta previa, como "quien ya lo tiene lo conserva" (P-62). Si ese día Completo está `OFF_SALE` o `RETIRED`, la suscripción se crea igual y, con sucesor, migra en su primera renovación (D-020).
- **Por qué no hay cobro doble**: (1) una venta `IMPORTED` no se vuelve a importar; (2) el job de renovación del período cubierto choca con el índice único de `chargeKey` y no genera factura; (3) la primera factura del motor es la de la renovación al fin de la cobertura.
- **Aviso de precio al importar** (D64, D-045): si la versión `EFFECTIVE` es más nueva que la contratada, en la misma transacción se crea el `priceChangeNotice` y se encola `billing.price_change_notice`. La renovación usa la versión nueva solo si pasaron 30 días desde el aviso y 3 meses pagos (D-027, D-040). Si el fin de la cobertura cae antes de importación + 30 días, se extiende sin cargo hasta esa fecha (motivo `PRICE_NOTICE_WINDOW`). El cliente nunca paga un precio que no se le avisó, y Tribu nunca renueva con el precio de 2027 por olvido.
- **Renovación**: con el checkout abierto, `billing.payment_method_required` sale 30, 7 y 1 día antes del fin de la cobertura (o el beneficio Net-30, D-034). Si llega el fin sin medio de pago, corre el ciclo normal de cobro fallido; si termina en `EXPIRED`, el piloto pierde el precio fundador en el acto (P-84).

**Notas de crédito sobre facturas importadas (D67, D-046).** El motor se niega a emitir una NC sobre una factura `PREPAID_IMPORT` (422 `INVOICE_REQUIRES_MANUAL_CREDIT_NOTE`). Toda NC sobre esas facturas se emite a mano en el punto de venta manual y se registra con `presale:refund`, que funciona también después de importar.

**Métricas (D69, D-047).** D-PC (primer cobro real), MRR y "suscripciones pagas" excluyen las facturas `PREPAID_IMPORT`: D-PC se registra con el primer `paymentAttempt` `APPROVED`, o `manualPayment`, de una organización `CUSTOMER` sobre una factura `ENGINE`. Las importadas aparecen aparte como "Preventa".

**Apertura del checkout (`checkout:open-ars`, D55).** Un solo comando, idempotente, con vista previa, motivo y TOTP:
1. Verifica las condiciones de entrada (salida de la sombra y de los cobros internos registradas, respuestas del contador y del abogado marcadas, O4 en producción) y se niega si falta alguna.
2. `PlanPurchasability` para ARS pasa de `WAITLIST` a `SELF_SERVE`; registra `checkoutOpenedAt`.
3. Fija D-FB y `benefitEndsAt` de cada piloto; para cada piloto con preventa, `coverageStartsAt = D-FB` y el job de activación; para cada cobertura no piloto, fin = `max(fin actual, D-AC + 30 días)` con motivo `CHECKOUT_OPENED` y aviso de la fecha final; fija `couponCode.validUntil = D-FB + 30 días` en los códigos fundador no canjeados (P-89); desactiva `presale:extend-pending-coverage`.
4. Corre `presale:import --pending` (D79). Se niega solo si alguna importación falla, y lista cuál y por qué.
5. Encola `plan.purchase_available` para la lista de espera en ARS y `plan.pilot_benefit_end_date` para los pilotos sin preventa.
6. Pone en `ON` las reglas trimestrales de IPC (D59, D-041).
7. Deja anotado que el entorno `shadow` se apaga (paso manual aparte).

**Qué no se construye.** Checkout web de la preventa; integración con la API o los webhooks de Mercado Pago (el link se crea a mano); emisión por web services (la factura se hace a mano en ARCA); planes mensuales; USD; renovación automática dentro de la preventa (la hace el motor después de importar); prorrateo automático; dunning (es prepago); conciliación automática; notificaciones por la plataforma antes de importar, salvo las de D72 y P-98; pantalla web hasta O3a (que la muestra en lectura) y métricas en la consola hasta O3a.

**Riesgos y cómo se acotan.** Dos caminos de emisión (contra P-60): el manual vive en otro punto de venta, con tope de ventas, solo anual y con importación probada en staging con copias de las ventas reales (D53, D54). Facturar un año entero de golpe acerca el tope del monotributo: lo acotan el tope por monto (P-90) y su dato al día. Un atraso de D-AC: lo absorben la extensión sin cargo (no pilotos) y el reembolso completo desde la fecha límite (pilotos).

#### Registro de decisiones de cobro

Lo pide P-54. Vive en el repo de Tribu en `docs/billing/decision-registry.md`, desde la primera PR de billing, con una tabla `| ID | Decisión | Origen | Estado | Tests |`. Cada test de billing nombra en su título las decisiones que verifica (`[D-003]`). Un test de CI parsea el registro y los títulos: falla si una decisión `VIGENTE` no tiene test o si un test cita un `D-xxx` que no existe. Carga inicial:

| ID | Decisión | Origen |
|---|---|---|
| D-001 | Redondeo HALF_UP por línea sobre el valor absoluto; total = suma de líneas | P-53 |
| D-002 | Prorrateo por día en hora argentina; vista previa = cobro con `prorationDate` | P-53 |
| D-003 | Reintentos días 1, 3, 5 y 7; `EXPIRED` el día 8 | P-53 |
| D-004 | Orden de cálculo: lista → volumen → cupones en orden → prorrateos → base → impuestos → saldo a favor | Investigación |
| D-005 | Comprobante fiscal al cobrar (tarjeta), al facturar (Net-30), al devolver (NC) y al liquidar (Paddle) | P-52 |
| D-006 | Factura inmutable desde `OPEN`; se corrige con `VOID` o nota de crédito | Investigación (L-2) |
| D-007 | Único punto de emisión: `InvoiceComposer`; `chargeKey` único | Investigación (L-1, L-9) |
| D-008 | Precio anual como `price` propio con período `YEAR` (antes: fila propia de `planPrice`; reformulada por D-025) | Investigación (I-8) |
| D-009 | Cupón de precio ≠ promoción de features; un código por checkout | Investigación (I-4) |
| D-010 | `INCOMPLETE` no da features y vence a las 24 h | P-55 |
| D-011 | Tipo de comprobante según perfil fiscal vigente y condición del receptor | P-49 |
| D-012 | La nota de crédito es del tipo del comprobante original | Investigación |
| D-013 | Aviso 7 días antes y monto avisado congelado | Investigación (I-14) |
| D-014 | En USD, prorrateo y dunning son los de Paddle (diferencia aceptada) | P-30 |
| D-015 | Total cero: `PAID` sin cobro y sin comprobante | Esta spec (validar con el contador) |
| D-016 | Con `pricesIncludeTax`, base = total / 1,21 HALF_UP e IVA = total − base | Esta spec |
| D-017 | El saldo a favor reduce el total a cobrar, no la base imponible | Investigación |
| D-018 | La moneda de una suscripción no cambia; tokens de pago no se migran entre pasarelas | Investigación |
| D-019 | Mercado Pago modo `PREAPPROVAL`: reintentos del proveedor (diferencia aceptada hasta tener "Pagos automáticos") | P-56 |

Decisiones de precios versionados (27-nov). Empiezan en **D-025** porque D-020 a D-024 ya están reservadas por la [[Spec - Consola de administración]] (sección "Cambios a otros documentos"):

| ID | Decisión | Origen |
|---|---|---|
| D-025 | Precio = `Price` (plan × línea × moneda × período) + `PriceVersion` inmutable; reemplaza a `planPrice` | P-72 |
| D-026 | Máquina de estados de `PriceVersion` (tabla de [[#Precios versionados (P-72 a P-75)]]), una sola propuesta abierta por precio, sin `effectiveFrom` retroactivo e historial append-only de cada transición | P-72 |
| D-027 | Renovación: la versión más reciente con `effectiveFrom ≤ inicio del período` y aviso a esa suscripción enviado ≥ 30 días antes y, para el primer cambio, período que empieza ≥ 3 meses después del inicio del primer período pago (D-040); si no hay, sigue la contratada. El anual mantiene su precio todo el año; prorrateos y licencias usan la versión contratada; altas y cambios de plan, la vigente | P-73 |
| D-028 | Aviso automático y obligatorio (`billing.price_change_notice`) al programar o publicar una versión; la cancelación avisa (`billing.price_change_cancelled`) y recalcula los avisos de renovación ya enviados | P-73 |
| D-029 | Ajuste ARS por índice: monto = redondeo HALF_UP al paso de (ancla × I_nuevo / I_ancla), un solo redondeo; genera `PROPOSED`; el ancla solo cambia con una versión manual aprobada; USD sin regla | P-74 |
| D-030 | Aprobación por `TRIBU_PRICE_APPROVAL_MODE`: `SINGLE_STEP` o `MAKER_CHECKER` (aprobador ≠ proponente); una propuesta por índice siempre la aprueba una persona | P-75 |
| D-031 | Toda línea de factura que sale de un precio (`RECURRING`, `VOLUME_DISCOUNT`, `PRORATION_*`, `SEAT_PRORATION`) guarda su `priceVersionId` | P-72 |
| D-032 | Precio fundador = cupón `FOREVER` atado a la organización, no un `Price` propio | P-66 |
| D-033 | La resolución del precio es por fecha y no depende de que el job de activación haya corrido | Lección de agustina-bermejo-app |

Decisiones de la [[Spec - Consola de administración]] (reservadas allí, se pasan acá):

| ID | Decisión | Origen |
|---|---|---|
| D-020 | Plan retirado: migra al sucesor en la primera renovación con inicio ≥ fecha efectiva, con ≥ 30 días de aviso | Fase 8.2 |
| D-021 | Cancelación inmediata por admin: `EXPIRED` + `ADMIN_TERMINATED`, factura sin pagos `VOID` | Fase 8.2 |
| D-022 | Extensión de días: sin factura, corre fin de período y ancla | Fase 8.2 |
| D-023 | Definición de MRR (CD-18) | Fase 8.2 |
| D-024 | Plan `OFF_SALE`/`HIDDEN`: renueva en el mismo plan al precio vigente | Fase 8.2 |

Decisiones de los planes maestros, iteraciones 2 a 4 (numeración de la iteración 4):

| ID | Decisión | Origen |
|---|---|---|
| D-034 | Net-30 solo por beneficio de organización `billing.bank_transfer`, con vigencia | P-78 (D49) |
| D-035 | Precio fundador = 50 % del precio vigente, un canje, termina con baja voluntaria o `EXPIRED`; alta de pilotos con corte en el lanzamiento abierto y tope 50; fin del beneficio gratis = `max(apertura + 30 días, aviso + 60 días)` | P-82, P-84, P-89 (D55, D56, D57) |
| D-036 | Compra y lista de espera por moneda | P-79, P-80 (D45, D47) |
| D-037 | Sombra en entorno aparte; producción sin datos simulados | D51 |
| D-038 | Precio con y sin impuestos nacionales (*pendiente de C-08*) | P-76 (D48) |
| D-039 | Preventa: emisión manual de la factura C en un punto de venta exclusivo (`manualPointOfSale`), donde el motor nunca emite, e importación idempotente al motor (`origin = PREPAID_IMPORT`, número propio, `chargeKey` del período cubierto) sin cobro doble; la importación cumple una venta previa y no pasa por `PlanPurchasability` | P-83 (D53, D54, H6-06) |
| D-040 | Primer cambio de precio de una suscripción solo con ≥ 3 meses pagos | P-85 (D58) |
| D-041 | Reglas de IPC por trimestre calendario, en `DRY_RUN` hasta la apertura y en `ON` desde ella | P-76 (D59) |
| D-042 | Cuentas internas fuera de las métricas comerciales | D52 |
Decisiones de la preventa y de los planes maestros, iteraciones 5 y 6:

| ID | Decisión | Origen |
|---|---|---|
| D-043 | Tope fiscal de la preventa por monto: `presaleFiscalCap` con historial y `fiscalTurnoverEntry`; `presale:quote` exige el dato del mes anterior, con gracia hasta el día 10 | P-90 (D62, D78, H6-14) |
| D-044 | Cobertura de preventa: pilotos desde D-FB, nunca antes de D-AC, con reembolso completo desde la fecha límite mientras no empiece (P-94) y aviso por email y en la app (P-98); no pilotos sin vencimiento con el checkout cerrado, solo sobre ventas vigentes y coberturas que vencen de forma natural, también en extensiones sucesivas | P-87, P-91, P-94, P-98 (D63, D72, H6-04, H6-05) |
| D-045 | Aviso de precio al importar | D64 |
| D-046 | NC sobre facturas importadas solo en el punto de venta manual | D67 |
| D-047 | Hitos y métricas sin importadas | D69 |
| D-048 | Olas y fecha límite ancladas a eventos; la apertura es la ejecución de `presale:wave-open` y el cierre de la ola 2 se fija al abrirla | P-92 (D65, D73, H6-13) |
| D-049 | Extensión de piloto acotada por la fecha límite | D77 |
| D-050 | Ajuste por IPC solo trimestral en el MVP | P-76 (D75) |

- Solo el **Admin** del workspace gestiona la facturación; un Miembro recibe 403 `FORBIDDEN`.

### Criterios de aceptación

Niveles: U unitario · C contrato · I integración · E E2E · NF no funcional. Lo que incluye cada plan, las promociones y los beneficios se prueban en la [[Spec - Grilla de planes, promociones y beneficios]] (criterios G-01 a G-50). Acá se prueba el cobro.

#### F8.1 — Página de planes

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F8-01 | Un visitante desde Argentina | Abre `/planes` | Precios en ARS de la línea Business, con el selector Mensual / Anual que muestra el ahorro | E | `plans-page.e2e › AR` |
| F8-02 | Un visitante desde otro país | Abre `/planes` | Precios en USD | E | `plans-page.e2e › USD` |
| F8-03 | El selector "Docentes y estudiantes" | Se elige | Precios de la línea Educación y la nota "Requiere verificación" | E | `plans-page.e2e › educación` |
| F8-04 | Un usuario logueado en el plan más alto a la venta (Completo al lanzamiento) | Abre `/planes` | Su tarjeta dice "Tu plan" y está deshabilitada; las de planes inferiores dicen "Incluido en tu plan" | E | `plans-page.e2e › plan actual` |
| F8-05 | `/planes` | Se pide sin JS | El HTML incluye precios, la tabla comparativa y JSON-LD `Offer`; Lighthouse SEO ≥ 95 | E, NF | `seo.e2e › planes` |

#### F8.3 — Paywalls

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F8-06 | Free con 5 sesiones terminadas en una presentación | Abre las vistas Preguntas o Participantes de la cuarta más reciente | 402 `UPGRADE_REQUIRED` con `feature: results.history_sessions`; la UI desenfoca y muestra "Desbloquea todos los resultados con {plan}" con el plan mínimo de la grilla (Completo al lanzamiento). El Resumen sí se ve | I, E | `paywall.int › historial`, `locked-results.e2e` |
| F8-07 | Free | Ve sus 3 sesiones más recientes | Las ve completas | I | `paywall.int › últimas 3` |
| F8-08 | Free en una sesión en vivo con 2.000 participantes | Usa la sesión | Nunca recibe 402 | I | `paywall.int › en vivo` |
| F8-09 | Una función paga en la UI | Se mira | Tiene la estrella; al usarla se abre el modal con el plan mínimo según la grilla vigente | E | `upgrade-dialog.e2e` |
| F8-10 | Un 402 forzado por API (sin pasar por la UI) | Se recibe | Trae `feature` y `requiredPlan`; el front muestra el mismo modal | I | `paywall.int › contrato 402` |

#### F8.4 — Checkout

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F8-11 | Básico Educación con versión vigente del `price` anual = 120,00 por licencia y `perExtraSeatDiscount` = 12,00 (`price` anual propio, D-008) | Se cotizan 3 licencias anuales en USD | Descuento por volumen = 2 × 12,00 = 24,00; total = 3 × 120,00 − 24,00 = **USD 336,00**, todo en `Money` y sin floats | U | `volume-discount-pricing.spec` |
| F8-12 | Mensual vs. anual | Se cambia el selector | La cotización se recalcula (debounce) y muestra el ahorro del anual | E | `checkout.e2e › período` |
| F8-13 | Más licencias que `MAX_SELF_SERVE_SEATS` (1.000 por defecto, D61) | Se eligen en el selector | Se ofrece "Hablar con ventas" en lugar de pagar (ver F8-138) | E | `checkout.e2e › above-self-serve-limit` |
| F8-14 | Un código de descuento (`couponCode`) válido | Se aplica | Aparece la línea `COUPON` y el total baja | I | `promo-code.int › descuento` |
| F8-15 | Un código inexistente, vencido o pausado | Se aplica | 404 `PROMO_CODE_INVALID` con el mismo cuerpo en los tres casos y "Ese código no es válido" | I | `promo-code.int › inválido` |
| F8-16 | País de facturación AR | Se inicia el checkout | `BillingEngineResolver` elige `InHouseBillingEngine` y ARS, con la pasarela de `billing.ars.defaultGateway` (Mercado Pago por defecto; Mobbex si se configura); el cliente no puede forzar otra moneda ni otro motor | I | `billing-engine-resolver.spec` |
| F8-17 | **R5b.** País de facturación ≠ AR | Se inicia | `PaddleBillingEngine`, `PaddlePaymentGateway` y USD (P-30) | I | `billing-engine-resolver.spec › otros` |
| F8-18 | "Comprar como empresa" | Se completa con CUIT válido (dígito verificador) o ID fiscal | Se guarda en la suscripción y sale en la factura; un CUIT inválido da 400 | U, I | `cuit.spec`, `checkout.int › empresa` |
| F8-19 | El resumen del checkout | Se mira | Muestra el texto de renovación con la fecha y el monto exactos del período elegido | E | `checkout.e2e › renovación` |
| F8-20 | Un pago aprobado de una suscripción INCOMPLETE | Llega el webhook | Suscripción ACTIVE con `gridVersionId` vigente, licencias asignadas al comprador, factura `PAID` y comprobante fiscal `PENDING` encolado por el outbox (en ARS) | I | `subscription.int › activar` |
| F8-21 | El mismo webhook 3 veces | Llega | Se activa una sola vez (clave `provider` + `providerEventId`; detalle por pasarela en F8-89) | I | `webhook.int › idempotente` |
| F8-22 | Un webhook con firma inválida | Llega | 400, sin escribir nada, con log WARN | I | `webhook.int › firma` |
| F8-23 | Un pago rechazado en el checkout | Llega el webhook | La suscripción queda INCOMPLETE (no da features), la factura sigue `OPEN` y el usuario ve "El pago fue rechazado. Intenta con otro medio de pago" con opción de reintentar; sin pago en 24 h pasa a INCOMPLETE_EXPIRED (F8-77) | I, E | `checkout.int › rechazado` |
| F8-24 | Los adapters Mercado Pago, Mobbex y Paddle | Corre la suite de contrato | Pasan los casos de F8-112 según las capacidades que declara cada adapter | C | `payment-gateway.contract` |
| F8-25 | Ningún log de la fase | Se revisa | No contiene números de tarjeta, CVV ni tokens del proveedor | I | `logging.int › pci` |

#### F8.5 — Facturación y ciclo de la suscripción

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F8-26 | Una suscripción con 3 licencias | Se asigna una cuarta persona | 409 `NO_SEATS_AVAILABLE` y la opción de comprar más | I | `seats.int` |
| F8-27 | La renovación automática desactivada | Llega `currentPeriodEnd` | El job la pasa a EXPIRED → Free; los datos se conservan y los límites de Free aplican desde `currentPeriodEnd` | I (FakeClock) | `subscription.int › fin de período` |
| F8-28 | El flujo de desactivar la renovación | Se recorre | Paso 1: lista de lo que se pierde (desde la grilla); paso 2: confirmación. Se puede reactivar hasta el fin del período | E | `cancel-renewal.e2e` |
| F8-29 | Un cobro de renovación rechazado | Llega | PAST_DUE con 7 días de gracia y reintentos los días 1, 3, 5 y 7 (F8-81); aviso por email y banner; al día 8, EXPIRED → Free | I | `subscription.int › past due` |
| F8-30 | Una transición inválida (por ejemplo, de EXPIRED a PAST_DUE) | Se intenta | El dominio la rechaza | U | `subscription.spec › transiciones` |
| F8-31 | Las facturas | Se descargan | PDF comercial con número `TRB-AAAA-NNNNNN`, datos fiscales congelados, período, líneas, descuentos e impuestos; y, aparte, el PDF del comprobante fiscal con CAE, vencimiento del CAE y QR de ARCA | I | `invoice.int` |
| F8-32 | Una renovación | Ocurre | Se cobra la versión de precio que corresponde según D-027 (F8-124) y `gridVersionId` pasa a la versión vigente (G-11) | I | `subscription.int › renovación` |

#### F8.6 — Reembolso

**Pendiente de P0.5**: los criterios del botón de arrepentimiento y del botón de baja (Ley 24.240, Res. SC 316/2018) se agregan antes de B2.

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F8-33 | Plan anual comprado hace 10 días, sin ninguna sesión en vivo posterior | Se pide el reembolso | Nota de crédito comercial por el total, reembolso total por el adapter, suscripción REFUNDED y vuelta a Free; la nota de crédito fiscal se emite al confirmarse la devolución (F8-105) | I | `refund.int › elegible` |
| F8-34 | Plan anual comprado hace 10 días con al menos una sesión con `startedAt` posterior a la compra y ≥ 1 participante | Se mira Facturación | No aparece el botón de reembolso; el texto dice "El reembolso no está disponible porque ya usaste el plan en una sesión en vivo" | I, E | `refund.int › usado` |
| F8-35 | Plan anual de hace 15 días | Se pide por API | 409 `REFUND_WINDOW_CLOSED` | I | `refund.int › plazo` |
| F8-36 | Plan mensual | Se mira Facturación | No hay reembolso; aparece "Cancela cuando quieras: no se renueva" | E | `billing.e2e › mensual` |

#### F8.7 — Línea educativa (P-12)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F8-37 | **Post-MVP** (H3-11; en el MVP toda verificación es manual, F8-38). Un email de un dominio de `educationDomain` (por ejemplo `@docentes.edu.ar`) | Elige la línea Educación | Queda verificado automáticamente y ve esos precios | I | `education.int › dominio` |
| F8-38 | Un email de un dominio no educativo | Elige Educación | Se le pide una constancia; mientras está en PENDING ve los precios Business y "Tu verificación está en revisión" | I, E | `education.int › constancia` |
| F8-39 | Una constancia de más de 5 MB o en otro formato | Se sube | 413/415 | I | `education.int › archivo` |
| F8-40 | Un `PLATFORM_ADMIN` | Aprueba o rechaza con motivo | El usuario recibe el resultado por email y en la app; si se aprueba, ve los precios Educación | I, E | `education-admin.int` |
| F8-41 | Un usuario no admin | Llama a `/api/admin/education/*` | 404 | I | `admin-access.int › education` |
| F8-42 | Un subdominio (`x.edu.ar`) o mayúsculas en el email | Se verifica | Se reconoce igual (sufijo de dominio, sin distinguir mayúsculas) | U | `education-domain.spec` |


#### Motion y comportamiento visual

Valores de [[Sistema de diseño y biblioteca de componentes]]: las tolerancias son ±10 % salvo que se indique otra cosa. Con `prefers-reduced-motion`, todo pasa a fade ≤ 150 ms (DS-08).

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F8-43 | El selector Mensual / Anual en `/planes` y en el checkout | Se cambia | El indicador de `SegmentedTabs` se desliza en 250 ms y los precios cambian con `OdometerNumber` (400 ms) | E | `plans.motion.e2e › período` |
| F8-44 | Una función paga | Se usa en Free | El `UpgradeDialog` abre como `Dialog` (DS-09) con el badge del plan mínimo | E | `paywall.motion.e2e` |
| F8-45 | Resultados bloqueados | Se abre la vista | `LockedContent`: desenfoque de 6 px con fade 250 ms y CTA centrado; el contenido no se puede seleccionar ni leer por lector de pantalla | E | `locked-results.motion.e2e` |
| F8-46 | El resumen del checkout | Cambia la cantidad de licencias | El total y los descuentos cambian con `OdometerNumber`; no hay saltos de layout | E | `checkout.motion.e2e` |


#### F8.8 — Correcciones y cobertura de la revisión del 27-nov

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F8-47 | Una suscripción PAST_DUE | Un reintento de cobro se aprueba | Vuelve a ACTIVE, se quita el banner y se avisa por email | I | `subscription.int › recupera` |
| F8-48 | Básico mensual a mitad de período | Sube a Pro, o baja de Pro a Básico | Subir: aplica al instante y cobra el prorrateo de los días restantes en `Money`. Bajar: queda programado y aplica en `currentPeriodEnd` (P-23) | U, I | `plan-change.int` |
| F8-49 | Una suscripción EXPIRED o REFUNDED | El usuario compra de nuevo | Se crea una suscripción nueva fijada a la versión vigente de la grilla | I | `subscription.int › recompra` |
| F8-50 | Una suscripción PAST_DUE | Se pide reembolso | 409 `REFUND_NOT_ALLOWED` | I | `refund.int › past due` |
| F8-51 | Un Miembro (no Admin) del workspace | Llama a cualquier endpoint de `/api/billing/*` (salvo webhooks) | 403 `FORBIDDEN` | I | `billing-access.int` |
| F8-52 | Una verificación educativa PENDING | El admin la aprueba | Pasa a APPROVED; el usuario ve precios Educación | I | `education.int › aprobada` |
| F8-53 | Una verificación PENDING | El admin la rechaza con motivo | Pasa a REJECTED, el usuario ve el motivo y puede subir otra constancia (vuelve a PENDING) | I | `education.int › rechazada` |
| F8-54 | Una verificación APPROVED o REJECTED | Se intenta aprobar o rechazar de nuevo | 409 `INVALID_VERIFICATION_TRANSITION` | U, I | `education-verification.spec` |
| F8-55 | Una organización con el beneficio `billing.bank_transfer` vigente (P-78), en cualquier plan pago | Elige "Pagar por transferencia" | Se emite una factura a 30 días y la suscripción queda ACTIVE; sin pago al vencer, PAST_DUE (P-26). Sin el beneficio, o con el beneficio vencido, la opción no aparece y la API responde 402 `UPGRADE_REQUIRED` con `requiredPlan: null` (la feature no está en ningún plan) | I (FakeClock) | `bank-transfer.int [D-034]` |
| F8-56 | El checkout | Se mira el resumen | En ARS con Tribu monotributista muestra "Precio final" sin línea de impuesto; en ARS con Tribu RI y `pricesIncludeTax = false`, "IVA (21 %)" con su monto; en USD, el impuesto que calcula Paddle. Siempre con el link a Términos antes de pagar | E | `checkout.e2e › impuesto y términos` |
| F8-57 | El selector de licencias | Se cambian las licencias | Muestra "Precio completo" tachado y el ahorro acumulado del descuento por volumen | E | `checkout.e2e › selector` |
| F8-58 | Un usuario Gratis | Abre Facturación | Ve "Tu plan: Gratis", sin métodos de pago, con "Mejorar plan" | E | `billing.e2e › free` |
| F8-59 | Un visitante | Envía "Hablar con ventas" (nombre, email, organización, tamaño, mensaje) | Se guarda el lead, se notifica al equipo comercial por el `Mailer` y ve "Te contactamos en 1 día hábil"; campos inválidos → 400 | I, E | `sales-lead.int` |
| F8-60 | La tabla de planes | Se pasa el mouse o el foco por un "?" | `Tooltip` con la explicación de la feature | E | `plans.e2e › tooltips` |
| F8-61 | Un usuario Free | Abre el menú del avatar | Ve una tarjeta "Mejora tu plan" que lleva a `/planes` | E | `avatar-menu.e2e › upgrade` |

Los criterios F8-62 a F8-118 salen de la [[Investigación - Motor de facturación]] y de P-49 a P-56. Montos de ejemplo en ARS; "monotributo" y "RI" indican el `sellerFiscalProfile` vigente en el test. Cada test cita en su título las decisiones `D-xxx` que verifica.

#### F8.9 — Factura comercial, cálculo y cupones

El ejemplo concreto del precio fundador (cupón `FOREVER` por organización piloto) está en F8-132, F8-137 y F8-152 a F8-155.

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F8-62 | Pro Business anual, 3 licencias, versión vigente del `price` anual 115.200,00, `perExtraSeatDiscount` anual 9.600,00 y cupón `LANZAMIENTO15` (15 %, `ONCE`) | `InvoiceComposer` arma la factura de alta | Líneas en centavos: `RECURRING` 34.560.000, `VOLUME_DISCOUNT` −1.920.000, `COUPON` −4.896.000; base 27.744.000. Monotributo: sin `invoiceTax`, total **ARS 277.440,00**. RI con `pricesIncludeTax = false`: IVA 5.826.240, total **ARS 335.702,40** | U | `invoice-composer.spec › ejemplo 1 [D-001][D-004]` |
| F8-63 | La tabla completa estado × evento de `Invoice` (`DRAFT`, `OPEN`, `PAID`, `VOID`, `UNCOLLECTIBLE` × `recalculate`, `finalize`, `discard`, `pay`, `void`, `markUncollectible`) | Se aplica cada par | Solo pasan las transiciones de [[#Factura comercial]]; el resto lanza 409 `INVALID_INVOICE_TRANSITION` sin cambiar nada. Cambiar una línea de una factura `OPEN` lanza `InvoiceImmutableError` | U | `invoice.spec › transiciones [D-006]` |
| F8-64 | El código del módulo `billing` | Corre el test de arquitectura en CI | Falla si algún archivo fuera de `InvoiceComposer` crea una `Invoice` o inserta en `invoice` | U | `billing-architecture.spec [D-007]` |
| F8-65 | Una renovación del 1-mar-2027 | El job de renovación y un reintento manual la disparan 3 veces en paralelo contra Postgres real | Una sola factura con `chargeKey` `{subId}:2027-03-01:RENEWAL` y un solo cobro; los perdedores terminan sin efecto o con 409, nunca 500. Repetido con la validación de aplicación desactivada, lo frena el índice único | I | `invoice-concurrency.int [D-007]` |
| F8-66 | La primera factura finalizada de 2027 y un `DRAFT` descartado antes | Se finalizan facturas el 31-dic-2027 23:59 y el 1-ene-2028 00:00 (hora argentina) | Números `TRB-2027-000001` en adelante sin huecos (el descartado no consumió número); la del 1-ene-2028 es `TRB-2028-000001`; un `DRAFT` no tiene número | I | `invoice-numbering.int` |
| F8-67 | Una factura `OPEN` emitida con razón social "Acme SA" | La organización cambia su `billingProfile` a "Acme SRL" | La factura y su PDF siguen diciendo "Acme SA"; la próxima factura dice "Acme SRL" | I | `invoice.int › snapshot fiscal` |
| F8-68 | Pro mensual de 34.000,00 (3 licencias) con cupón 10 % `REPEATING 3`; otra con 10 % `FOREVER`; otra con 10 % `ONCE` | Pasan 4 facturas (alta + 3 renovaciones, FakeClock) | `REPEATING 3`: 30.600,00 en las facturas 1 a 3 y 34.000,00 en la 4.ª. `FOREVER`: 30.600,00 en las 4. `ONCE`: 30.600,00 solo en la 1.ª. `discount.remainingPeriods` baja de a uno al finalizar | I (FakeClock) | `coupon-duration.int` |
| F8-69 | Base 34.000,00 con dos cupones: 20 % en `position` 1 y 5.000,00 fijo en `position` 2 | Se compone la factura, y después con el orden invertido | Orden 20 % → fijo: 34.000,00 − 6.800,00 − 5.000,00 = **22.200,00**. Orden fijo → 20 %: 34.000,00 − 5.000,00 − 5.800,00 = **23.200,00** | U | `invoice-composer.spec › orden de cupones [D-004]` |
| F8-70 | Base 34.000,00 y un cupón fijo de 50.000,00 | Se compone y finaliza | La línea `COUPON` es −34.000,00 (nunca deja la base negativa), total 0,00, la factura pasa a `PAID` sin `paymentAttempt` y sin `fiscalDocument` | U, I | `invoice-composer.spec › cupón tope [D-015]` |
| F8-71 | Un `couponCode` `firstPurchaseOnly` usado por una organización que ya compró; un código de una promoción de features de la Fase 8.1 | Se ingresan en el checkout | El primero: 409 `PROMO_CODE_NOT_APPLICABLE` con `reason: FIRST_PURCHASE_ONLY` y "Este código no aplica a esta compra". El segundo: 404 `PROMO_CODE_INVALID` con el mismo cuerpo que un código inexistente. Un `couponCode` enviado a `/api/entitlements/redeem` también da 404 | I | `coupon-code.int › restricciones y frontera [D-009]` |

#### F8.10 — Prorrateo

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F8-72 | Básico mensual a 6.000,00, 3 licencias, sin descuento por volumen, período 1-dic-2027 → 1-ene-2028 | Sube a Pro (12.000,00) el 11-dic a las 15:00 hora argentina | `PRORATION_CREDIT` −12.193,55 y `PRORATION_DEBIT` 24.387,10, cada una con "21 de 31 días". Monotributo: total **ARS 12.193,55**. RI: IVA 2.560,65, total **ARS 14.754,20** | U, I | `proration.spec › subida [D-001][D-002]` |
| F8-73 | Pro mensual a 12.000,00 con `perExtraSeatDiscount` 1.000,00, 3 licencias, mismo período | Compra 2 licencias el 11-dic | Una línea `SEAT_PRORATION` de **ARS 14.903,23** (2 × 1.100.000 × 21 / 31 = 1.490.322,58 → 1.490.323); al aprobarse el pago hay 5 licencias asignables; la renovación del 1-ene cobra **ARS 56.000,00**. Pedir bajar a 2 licencias con 3 asignadas: 409 `SEATS_IN_USE` con `assigned: 3`; con 2 asignadas, la baja queda en `pendingChange` para el 1-ene | U, I | `seat-proration.int [D-002]` |
| F8-74 | El mismo cambio que F8-72 | Ocurre el 10-dic a las 23:30 hora argentina (02:30 UTC del 11-dic) | Cuenta 22 de 31 días: crédito −12.774,19, débito 25.548,39, total **ARS 12.774,20**; el resultado es el mismo con `TZ=UTC` | U | `proration.spec › zona horaria [D-002]` |
| F8-75 | Precios, licencias, días restantes y días del período aleatorios (fast-check, 1.000 casos, semilla fija) | Se calcula el prorrateo | crédito + débito redondeados por separado difiere a lo sumo en 1 centavo del neto exacto; nunca se usa `number` (lint de `billing/domain`) | U | `proration.property [D-001]` |
| F8-76 | Una vista previa de subida pedida el 10-dic a las 23:50 con `prorationDate` | Se confirma a las 00:10 del 11-dic con el mismo `prorationDate` | Cobra exactamente lo mostrado (22 de 31 días). Confirmada pasados 30 minutos del `prorationDate`: 409 `QUOTE_EXPIRED` con la vista previa nueva en el cuerpo y "El total cambió. Revisa el nuevo monto antes de confirmar" | I | `plan-change.int › vista previa [D-002]` |

#### F8.11 — Estado `INCOMPLETE` (P-55)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F8-77 | Un checkout iniciado el 1-mar a las 10:00 | No llega pago | Mientras tanto la suscripción está `INCOMPLETE`, la factura `OPEN` y exportar da 402 (sigue en Free). El 2-mar a las 10:00 pasa a `INCOMPLETE_EXPIRED` y la factura a `VOID`; abrir `/app/checkout/{id}` da 410 `CHECKOUT_EXPIRED` | I (FakeClock) | `checkout.int › incompleto vence [D-010]` |
| F8-78 | Una suscripción `INCOMPLETE` | El Admin inicia otro checkout | La anterior pasa a `INCOMPLETE_EXPIRED` y su factura a `VOID`; queda una sola `INCOMPLETE` | I | `checkout.int › reemplazo [D-010]` |
| F8-79 | Dos pestañas pagan el mismo checkout y las dos se aprueban | Llegan los dos webhooks | Una suscripción `ACTIVE`, una factura `PAID`; el segundo pago se reembolsa solo (clave `refund:duplicate:{attemptId}`) con log WARN `payment.duplicate_refunded` | I | `checkout-concurrency.int` |
| F8-80 | Una organización con una suscripción `EXPIRED` | Inicia dos checkouts en paralelo; en otro caso, la pasarela no responde | Paralelo: uno crea la `INCOMPLETE` y el otro recibe 409 `CHECKOUT_IN_PROGRESS` (índice único parcial). Pasarela caída: 503 `PAYMENT_PROVIDER_UNAVAILABLE` y no queda ninguna `INCOMPLETE` | I | `checkout-concurrency.int › paralelo y caída` |

#### F8.12 — Dunning (P-53)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F8-81 | Pro mensual con renovación el 1-mar-2027 y una tarjeta que siempre rechaza | El harness avanza día por día hasta el 10-mar | Intentos el 1-mar y los días 1, 3, 5 y 7 (2, 4, 6 y 8-mar a las 10:00 hora argentina): **5** `paymentAttempt` con claves `{invoiceId}:1` a `{invoiceId}:5` y ningún otro; 5 emails de fallo; el 9-mar a las 00:00 `EXPIRED`, factura `UNCOLLECTIBLE` y email de vencimiento | I (FakeClock) | `dunning.int › agota reintentos [D-003]` |
| F8-82 | El mismo caso | El intento del 6-mar (día 5) se aprueba | `ACTIVE`, sin intento el 8-mar; el período sigue 1-mar → 1-abr y la próxima renovación es el 1-abr; el comprobante fiscal sale con fecha 6-mar | I (FakeClock) | `dunning.int › recupera día 5 [D-003][D-005]` |
| F8-83 | Una factura Net-30 finalizada el 1-mar-2027 (vence el 31-mar) | Se registra el pago el 30-mar (día 29); en otro caso, el 1-abr por la tarde (día 31) | Día 29: `PAID`, la suscripción nunca deja `ACTIVE`. Día 31: el 1-abr a las 00:00 pasa a `PAST_DUE` (sin cobro automático, aviso por email) y al registrar el pago vuelve a `ACTIVE`. Sin pago: avisos el 2, 4, 6 y 8-abr y `EXPIRED` el 9-abr | I (FakeClock) | `bank-transfer.int › vencimiento [D-003]` |

#### F8.13 — Ciclo completo con FakeClock

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F8-84 | Pro mensual, 3 licencias (34.000,00 por mes), alta el 15-ene-2027, monotributo, tarjeta que siempre aprueba | El harness avanza **día por día** hasta el 14-ene-2029 corriendo los jobs reales (renovación, aviso, dunning, expiración, conciliación, emisión fiscal) | Exactamente **24** facturas `PAID` que suman **ARS 816.000,00**; 24 comprobantes C `AUTHORIZED` con números consecutivos; 24 avisos de renovación (7 días antes de cada renovación, incluida la del 15-ene-2029); ningún `paymentAttempt` rechazado | I (FakeClock) | `billing-timeline.int › 24 meses [D-001][D-005][D-013]` |
| F8-85 | El mismo caso con una `priceVersion` nueva de 14.000,00 aprobada el 1-jun-2027 con `effectiveFrom` 15-jul-2027 (aviso de cambio de precio el 1-jun) | Corre el harness de 24 meses | El aviso de renovación del 8-jul dice **ARS 40.000,00**; 6 facturas de 34.000,00 y 18 de 40.000,00, total **ARS 924.000,00**. Variante: si la versión se aprueba el 10-jul, la renovación del 15-jul cobra 34.000,00 (aviso de precio de hace 5 días, menos de 30) y desde el 15-ago cobra 40.000,00 | I (FakeClock) | `billing-timeline.int › cambio de precio [D-013][D-027]` |
| F8-86 | Mensual con alta el 31-ene-2027 | Corre el harness hasta el 31-mar-2028 | Los períodos empiezan el 28-feb-2027, 31-mar, 30-abr, 31-may, 30-jun, 31-jul, 31-ago, 30-sep, 31-oct, 30-nov, 31-dic-2027, 31-ene-2028, **29-feb-2028** y 31-mar-2028; `billingAnchorDay` sigue en 31 | I (FakeClock) | `billing-timeline.int › ancla 31` |
| F8-87 | Anual con alta el 29-feb-2028 | Corre el harness hasta el 27-feb-2030 | Exactamente 2 facturas: 29-feb-2028 y **28-feb-2029**; la siguiente renovación queda el 28-feb-2030 | I (FakeClock) | `billing-timeline.int › anual bisiesto` |
| F8-88 | Todos los escenarios de F8-81 a F8-87 | Corre la suite | Después de cada día el `BillingInvariantChecker` (SQL) verifica: total = pendiente + pagos netos de devoluciones + notas de crédito; a lo sumo una factura no anulada por `chargeKey`; ninguna `ACTIVE` con `currentPeriodEnd` vencido; toda factura `PAID` en ARS con total > 0 tiene comprobante `AUTHORIZED` o `PENDING` de menos de 6 h; monedas coherentes. La suite corre con `TZ=America/Argentina/Buenos_Aires` y con `TZ=UTC` con resultados idénticos. Una factura duplicada insertada a mano hace fallar el checker con el nombre del invariante | I | `billing-invariants.int` |

#### F8.14 — Webhooks e idempotencia por pasarela

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F8-89 | Un evento de pago aprobado de cada pasarela (`mercadopago`, `mobbex`, `paddle`) con firma válida | Se entrega 3 veces en paralelo a `/api/billing/webhooks/:provider` | Las 3 responden 200; hay **una** fila en `paymentEvent` (pk `provider` + `providerEventId`), una transición y `appliedAt` se escribe una vez | I | `webhook.int › idempotencia por pasarela` |
| F8-90 | El mismo `providerEventId` (`"123"`) en Mercado Pago y en Mobbex | Llegan los dos | Son dos filas distintas y cada una se aplica a su suscripción | I | `webhook.int › mismo id en dos pasarelas` |
| F8-91 | Un evento de Paddle con `occurredAt` 10:05 que llega después de otro de la misma suscripción con 10:10 | Se procesa | Se guarda pero no cambia la proyección (`skipReason: STALE`); la proyección refleja el de 10:10. En Mercado Pago, cuyo aviso solo trae el id, el adapter consulta el pago por API y usa ese estado, no el del cuerpo | I | `webhook.int › orden y fuente de verdad` |

#### F8.15 — Conciliación

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F8-92 | El `FakePaymentGateway` con 10 pagos aprobados el 9-mar: uno sin `paymentAttempt` local y uno de 33.999,00 que localmente es de 34.000,00 | Corre el job de conciliación el 10-mar a las 03:00 | 2 discrepancias: `MISSING_LOCAL` (se reinyecta y la factura queda `PAID` una sola vez) y `AMOUNT_MISMATCH` (solo se reporta); métrica `tribu.billing.reconciliation.discrepancies` +2; correrlo de nuevo no duplica discrepancias | I (FakeClock) | `reconciliation.int` |
| F8-93 | Un cobro de 34.000,00 en Mercado Pago con comisión 1.394,00 y retención de IIBB 340,00 informadas en la liquidación | Se registra | `paymentAttempt`: bruto 3.400.000, `feeCents` 139.400, `withholdingCents` 34.000, `netCents` 3.226.600; la conciliación compara el bruto | I | `reconciliation.int › neto` |
| F8-94 | Una factura Net-30 de 40.000,00 | Un `PLATFORM_ADMIN` registra 25.000,00 (referencia `TRF-1`) y después 20.000,00 (`TRF-2`) | Tras el primero: `OPEN` con 15.000,00 pendientes. Tras el segundo: `PAID` y 5.000,00 de saldo a favor; la siguiente factura de 40.000,00 tiene base 40.000,00 y `amountDue` **35.000,00**. Volver a registrar `TRF-1`: 409 `DUPLICATE_PAYMENT_REFERENCE` | I | `bank-transfer.int › conciliación [D-017]` |

#### F8.16 — Comprobante fiscal con ARCA (P-51, P-52)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F8-95 | Monotributo, consumidor final con DNI, una factura de 34.000,00 que se cobra con tarjeta | Llega `InvoicePaid` | `fiscalDocument` tipo C (código 11), punto de venta doméstico, número = último autorizado + 1, `CondicionIVAReceptorId` 5, CAE de 14 dígitos con vencimiento, estado `AUTHORIZED`; el PDF lleva CAE y QR. Si el cobro se rechaza no se emite nada | I (`FakeInvoiceIssuer`) | `fiscal-document.int › al cobrar [D-005][D-011]` |
| F8-96 | Una factura Net-30 | Se finaliza (`InvoiceFinalized`) | El comprobante se pide en ese momento, antes de cualquier pago | I | `fiscal-document.int › al facturar [D-005]` |
| F8-97 | ARCA devuelve 503 desde las 10:00 hasta las 12:30 | Se cobra una factura a las 10:00 | La suscripción queda `ACTIVE` y la factura `PAID`; el comprobante queda `PENDING` con reintentos a los 1, 5, 15 y 60 minutos y después cada hora; se autoriza en el intento de las 13:00. Con una caída de 7 h, a las 6 h se dispara la alerta `billing.fiscal.pending_age` | I (FakeClock) | `fiscal-document.int › ARCA caído` |
| F8-98 | ARCA autoriza el número 42 pero la respuesta se pierde por *timeout* | Se reintenta | Primero se consulta `FECompConsultar` por el 42; como está autorizado, se guarda ese CAE y `FECAESolicitar` se llamó **una sola vez** | I | `fiscal-document.int › timeout ambiguo` |
| F8-99 | Último C autorizado = 41 | Se pagan 20 facturas en paralelo | Los comprobantes C son del 42 al 61, sin huecos ni duplicados (lock sobre `fiscalSequence`) | I | `fiscal-document.int › numeración concurrente` |
| F8-100 | ARCA rechaza un pedido por documento del receptor inválido | Se procesa | `REJECTED` con el código y el mensaje de ARCA, alerta operativa y el número **no** se consume (el próximo comprobante usa el mismo número). Un `PLATFORM_ADMIN` corrige el documento del pedido (queda auditado), reintenta y pasa a `AUTHORIZED`; la factura comercial no cambia | I | `fiscal-document.int › rechazo` |
| F8-101 | El ticket de WSAA vigente | Se emiten 50 comprobantes en 1 hora; en otro caso, el ticket vence en 9 minutos | Una sola llamada a WSAA en la hora; con 9 minutos restantes se renueva antes de la siguiente emisión | I | `arca-auth.int` |
| F8-102 | **R5b.** Paddle registra una liquidación de USD 1.000,00 el 10-mar | Llega el evento de liquidación | Un `paddlePayout` y un comprobante **E** (código 19) a Paddle como cliente del exterior por `wsfexv1`, moneda `DOL`, punto de venta de exportación y cotización guardada; igual en monotributo y en RI | I | `fiscal-document.int › factura E Paddle [D-005]` |
| F8-103 | La suite `invoiceIssuerContract` | Corre de noche contra **homologación** de ARCA | Obtiene CAE para C y NC C (con CUIT de prueba monotributista), A, B, NC A y NC B (con CUIT de prueba RI) y E y NC E; cada NC referencia su comprobante asociado | C | `invoice-issuer.contract` |
| F8-104 | Un checkout en Argentina | Se envía sin `ivaCondition`, o como responsable inscripto con DNI | 400 `VALIDATION_ERROR` con `issues[].path` `billingProfile.ivaCondition` o `billingProfile.taxId`. Consumidor final con DNI pasa | I | `checkout.int › datos fiscales` |

#### F8.17 — Notas de crédito

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F8-105 | Monotributo, anual de 277.440,00 pagado hace 10 días y elegible para reembolso | Se pide el reembolso | `creditNote` `REFUND` por 277.440,00 → reembolso por el adapter con clave `refund:{creditNoteId}` → al confirmarse, NC C (código 13) asociada a la factura C; el invariante de F8-88 se cumple (pagos netos 0 + NC 277.440,00 = total) | I | `refund.int › nota de crédito [D-006][D-012]` |
| F8-106 | Una factura de 277.440,00 con una nota de crédito parcial de 100.000,00 | Se pide otra de 200.000,00 | 409 `CREDIT_NOTE_EXCEEDS_INVOICE` con `remaining` 177.440,00 | U, I | `credit-note.spec › tope` |
| F8-107 | Una factura C del 20-jun-2027 y el paso a RI con vigencia 1-jul-2027 | Se reembolsa el 5-jul | La nota de crédito fiscal es **NC C**, no NC B | I | `refund.int › tipo original [D-012]` |
| F8-108 | Una factura Net-30 `OPEN` con comprobante C autorizado y sin pagos | Un `PLATFORM_ADMIN` la anula | Factura `VOID`, `creditNote` `VOID_AFTER_FISCAL` por el total y NC C. Anular una factura con pagos imputados: 409 `INVALID_INVOICE_TRANSITION` | I | `invoice.int › anular con comprobante [D-006]` |

#### F8.18 — Cambio de condición fiscal (P-49)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F8-109 | Un `sellerFiscalProfile` RI cargado con vigencia 1-jul-2027 00:00 hora argentina | Se finalizan facturas el 30-jun a las 23:59 y el 1-jul a las 00:00 | La del 30-jun es C. Las del 1-jul: A para cliente RI y B para consumidor final, con números = último autorizado + 1 de cada tipo; la secuencia de C no cambia. Un `DRAFT` armado el 30-jun y finalizado el 1-jul se recalcula con IVA | I (FakeClock) | `seller-fiscal-profile.int › cambio a RI [D-011]` |
| F8-110 | Un `PLATFORM_ADMIN` | Carga un perfil con vigencia pasada | 409 `FISCAL_PROFILE_RETROACTIVE` y "La vigencia tiene que ser una fecha futura". Un usuario que no es `PLATFORM_ADMIN`: 404 | I | `seller-fiscal-profile.int › validaciones` |
| F8-111 | RI, consumidor final, renovación de 34.000,00 | Con `pricesIncludeTax = true` y con `false` | `true`: base 28.099,17 (3.400.000 / 1,21 → 2.809.917) + IVA 5.900,83 = **34.000,00** (factura B). `false`: base 34.000,00 + IVA 7.140,00 = **41.140,00**, y el aviso de 7 días antes ya dice 41.140,00 | U, I | `invoice-composer.spec › IVA incluido [D-016][D-013]` |

#### F8.19 — Contrato de adapters

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F8-112 | `paymentGatewayContract` | Corre contra cada adapter | Casos: crear checkout; `chargeStoredMethod` con la misma `idempotencyKey` dos veces → un solo cobro y el mismo `attemptRef`; aprobado → `PAYMENT_APPROVED` con `Money`; rechazado → `PAYMENT_FAILED` con `failureCode` normalizado; reembolso total y parcial; firma inválida → `InvalidWebhookSignatureError`; `listSettledPayments` con bruto, comisión, retenciones y neto. Los casos dependen de las capacidades declaradas (Mercado Pago `AUTOMATIC_PAYMENTS` y Mobbex: `storedMethodCharge`; Mercado Pago `PREAPPROVAL` y Paddle: `providerManagedRenewal`); un meta-test falla si un adapter declara una capacidad y saltea sus casos | C | `payment-gateway.contract` |
| F8-113 | La suite de F8-112 | Se ejecuta en CI | `FakePaymentGateway` en cada PR con todas las combinaciones de capacidades; Mercado Pago y Paddle contra sandbox en el job nocturno; Mobbex contra respuestas grabadas (su sandbox usa credenciales productivas) más un smoke manual antes de cada release | C | `payment-gateway.contract › entornos` |
| F8-114 | `MercadoPagoPaymentGateway` en modo `PREAPPROVAL`, renovación el 1-abr de 40.000,00 | Avanza el FakeClock | El 30-mar se actualiza el monto del preapproval a 40.000,00; el cobro que informa Mercado Pago se imputa a la factura de ese período por id de preapproval + período. La suite de F8-112 pasa en los dos modos | C, I | `mercado-pago.contract › modos [D-019]` |
| F8-115 | `billingEngineContract` | Corre contra `InHouseBillingEngine` (FakeClock) y `PaddleBillingEngine` (sandbox) | Pasan alta, subida con prorrateo, baja programada, cancelación al fin de período, reembolso y `PAST_DUE → EXPIRED`; las diferencias con Paddle se verifican con el resultado esperado del proveedor y citan D-014. La parte de `PaddleBillingEngine` es de **R5b** | C | `billing-engine.contract [D-014]` |
| F8-116 | **Post-MVP** (con Mobbex, H3-11). Suscripciones existentes en Mercado Pago | Se cambia `billing.ars.defaultGateway` a Mobbex | Las existentes siguen cobrando por Mercado Pago (`gatewayId` guardado); las nuevas usan Mobbex | I | `billing-engine-resolver.spec › cambio de pasarela [D-018]` |

#### F8.20 — Registro de decisiones de cobro (P-54)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F8-117 | `docs/billing/decision-registry.md` con D-001 a D-019 `VIGENTE` | Se borra el único test que cita `[D-003]` | CI falla con "D-003 no tiene tests" | U | `decision-registry.spec › cobertura` |
| F8-118 | Un test que cita `[D-099]`, inexistente, o una decisión `REEMPLAZADA` | Corre CI | Falla con "D-099 no existe en el registro" o "D-0xx fue reemplazada por D-0yy" | U | `decision-registry.spec › referencias` |

#### F8.21 — Precios versionados (P-72 a P-75, P-66)

Salvo que se diga otra cosa: `price` Completo Business ARS mensual con versión `EFFECTIVE` V1 de **10.000,00** por licencia y `perExtraSeatDiscount` 0, suscripciones de 1 licencia, monotributo, modo `SINGLE_STEP` y fechas de 2027 en hora argentina.

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F8-119 | Una `PriceVersion` en cada uno de los 8 estados | Se aplica cada uno de los 11 eventos (88 combinaciones) | Pasan solo las 8 transiciones de la tabla (5 desde `PROPOSED`, 2 desde `SCHEDULED`, 1 desde `EFFECTIVE`) y cada una escribe exactamente una fila en `priceVersionStatusChange` con de, a, evento y actor (persona o proceso, nunca los dos). Las otras 80 lanzan `IllegalPriceVersionTransitionError` (409 `INVALID_PRICE_VERSION_TRANSITION` con `status` y `event`) sin cambiar nada; por ejemplo `EFFECTIVE` + `CANCEL` o `REJECTED` + `APPROVE_FOR_FUTURE` | U | `price-version.spec › transiciones [D-026]` |
| F8-120 | Modo `MAKER_CHECKER` y una propuesta `PROPOSED` de 12.000,00 | Se propone otra de 12.500,00; en otro caso, dos propuestas llegan en paralelo contra Postgres real | 409 `PRICE_PROPOSAL_ALREADY_OPEN` y queda una sola `PROPOSED`. En paralelo: una se crea y la otra recibe 409 (la frena el índice único parcial aunque se desactive la policy), nunca 500 | U, I | `price-proposal.int › una abierta [D-026]` |
| F8-121 | V1 vigente | El 10-mar se publica V2 de 12.000,00 con `effectiveFrom` 1-abr; se cotiza un checkout el 31-mar a las 23:59 y el 1-abr a las 00:01 (antes del job de las 00:05) | V2 queda `SCHEDULED`. Cotización del 31-mar: **10.000,00**; del 1-abr 00:01: **12.000,00** (D-033). A las 00:05 el job deja V2 `EFFECTIVE` y V1 `SUPERSEDED`, con 3 filas de historial (`PUBLISH_FOR_FUTURE` del staff, `REACH_START` y `SUPERSEDE` del proceso). Variante: V2 el 1-abr y V3 de 12.500,00 el 2-abr con el job caído hasta el 3-abr: queda V3 `EFFECTIVE` y V2 `SUPERSEDED` con sus dos transiciones | I (FakeClock) | `price-activation.int [D-026][D-033]` |
| F8-122 | V2 de 12.000,00 `SCHEDULED` para el 1-abr | Se cancela el 20-mar con motivo; en otro caso, sin motivo; en otro, el 1-abr | Con motivo: `CANCELLED`, la cotización del 1-abr sigue en 10.000,00 y sale `billing.price_change_cancelled` a cada suscripción que había recibido el aviso. Sin motivo: 400 `VALIDATION_ERROR`. El 1-abr: 409 `PRICE_VERSION_ALREADY_EFFECTIVE` | I (FakeClock) | `price-cancel.int [D-026][D-028]` |
| F8-123 | Modo `MAKER_CHECKER` | (a) Se propone 12.000,00 con `effectiveFrom` 5-mar el 6-mar; (b) se aprueba el 10-mar una propuesta con `effectiveFrom` 10-mar; (c) una propuesta con `effectiveFrom` 1-abr nadie la decide | (a) 409 `PRICE_RETROACTIVE`. (b) Pasa directo a `EFFECTIVE` (`APPROVE_FOR_TODAY`) y la anterior a `SUPERSEDED`. (c) El 1-abr a las 00:05 queda `EXPIRED` con actor proceso; aprobarla después da 409 `PRICE_PROPOSAL_NOT_OPEN` | I (FakeClock) | `price-proposal.int › fechas [D-026]` |
| F8-124 | V2 de 12.000,00 publicada el 10-mar con `effectiveFrom` 1-abr (aviso el 10-mar); S renueva los días 15 y T los días 5 | Corre el harness hasta el 20-may | S: 15-mar **10.000,00** (V2 no rige), 15-abr **12.000,00** (10-mar + 30 = 9-abr ≤ 15-abr). T: 5-abr **10.000,00** (rige, pero el plazo vence el 9-abr), 5-may **12.000,00**. Cada factura apunta a la versión que cobró | I (FakeClock) | `price-renewal.int › plazo de 30 días [D-027]` |
| F8-125 | Completo Business ARS **anual** con V1 de 96.000,00, comprado el 20-feb-2027 con 1 licencia; V2 de 120.000,00 publicada el 10-mar con `effectiveFrom` 1-abr | El 20-jun compra 1 licencia más; el harness llega al 20-feb-2028 | `SEAT_PRORATION` con la versión contratada: 9.600.000 × 245 / 365 = 6.443.835,62 → **ARS 64.438,36** (no 80.547,95). Ninguna factura con 120.000,00 antes del 20-feb-2028; la renovación de ese día cobra 2 × 120.000,00 = **ARS 240.000,00** y su línea apunta a V2 | I (FakeClock) | `price-renewal.int › anual mantiene precio [D-027][D-002]` |
| F8-126 | S renueva los días 15. V2 de 11.000,00 publicada el 1-mar con `effectiveFrom` 1-abr; V3 de 13.000,00 publicada el 20-abr con `effectiveFrom` 1-may | Corre el harness hasta el 20-jun | 15-abr: **11.000,00** (V2). 15-may: **11.000,00** con V2 ya `SUPERSEDED` (el plazo de V3 vence el 20-may). 15-jun: **13.000,00** (V3) | I (FakeClock) | `price-renewal.int › versión reemplazada [D-027]` |
| F8-127 | Regla `QUARTERLY` sobre V1 con paso 500,00, ancla 10.000,00 / descuento por licencia 1.000,00 en el período 2026-11 (IPC 1.000,0) | Se publican IPC dic = 1.023,0 (14-ene-2027), mar = 1.048,6 (14-abr) y jun = 1.075,9 (14-jul), más los de los otros meses; el job corre a diario y dos veces el 14-abr; nadie aprueba la propuesta de abril | Enero (con el IPC de diciembre): 10.230,00 → 10.000,00, igual a V1: **sin propuesta**, `lastEvaluatedPeriod` 2026-12. Febrero, marzo, mayo y junio: no evalúa. Abril (con el IPC de marzo): 10.486,00 → **10.500,00** `PROPOSED`, origen `INDEX_ADJUSTMENT`, `effectiveFrom` 1-may, motivo "Ajuste por IPC: +4,86 % (nov-2026 → mar-2027)", descuento 1.048,60 → 1.000,00, actor `PriceIndexAdjustmentJob`; la segunda corrida del 14-abr no crea otra. El 1-may vence (`EXPIRED`). Julio (con el IPC de junio): 10.759,00 → **11.000,00** `PROPOSED` con `effectiveFrom` 1-ago, contra el ancla de nov-2026: la propuesta de abril sin aprobar no impidió esta evaluación (D75) | U, I (FakeClock) | `price-index-adjustment.int › trimestral [D-029] [D-050]` |
| F8-128 | Regla `QUARTERLY` con ancla 10.000,00 en 2027-03 (IPC 1.000,0) | Se publican abr = 1.020,0, may = 1.050,0 y jun = 1.081,3 (14-jul); se aprueba; el 14-oct sale sep = 1.150,0 y su propuesta automática de 11.500,00 se rechaza; `FINANCE` propone a mano 12.000,00 para el 1-nov y se aprueba el 20-oct | Abr y may: sin propuesta. Jun: 10.813,00 → **11.000,00** con `effectiveFrom` 1-ago; aprobada, el ancla **no** cambia. Tras la manual: ancla **12.000,00 en 2027-09**; la próxima evaluación es con el IPC de dic | U, I (FakeClock) | `price-index-adjustment.int › trimestral y ancla [D-029]` |
| F8-129 | Un `price` en USD; y una regla ARS con una propuesta manual abierta | Se crea una regla para el USD; llega un IPC nuevo para el ARS | USD: 409 `PRICE_ADJUSTMENT_NOT_SUPPORTED`. ARS: no se crea propuesta, la manual sigue abierta y se dispara `billing.price_index.blocked`. Sin IPC nuevo 5 días después de su fecha esperada: alerta `billing.price_index.stale` | I (FakeClock) | `price-index-adjustment.int › límites [D-029]` |
| F8-130 | 85 suscripciones vivas de V1: 77 `ACTIVE` sin cupón, 3 `ACTIVE` con precio fundador (50 % `FOREVER`) y 5 `PAST_DUE`; renuevan en días distintos del mes | Se pide el impacto de 12.000,00 con `effectiveFrom` 1-abr el 10-mar | Alcanzadas: 80 + 5 en riesgo. MRR ARS actual 77 × 10.000,00 + 3 × 5.000,00 = **785.000,00**; propuesto 924.000,00 + 18.000,00 = **942.000,00**; diferencia **+157.000,00**. MRR en riesgo 50.000,00 → 60.000,00. Si se aprueba hoy, aplica entre el **9-abr** y el **8-may**, con el conteo por fecha. Variante anual: 25 suscripciones de 96.000,00 → 120.000,00: MRR 200.000,00 → 250.000,00 (**+50.000,00**), repartido en las renovaciones de los próximos 12 meses. Sin USD en la respuesta (no se convierte) | U, I | `price-change-impact.int [D-027]` |
| F8-131 | La factura del ejemplo 1 (F8-62) | Se finaliza; después alguien intenta cambiar `unitAmountCents` de su versión, o insertar una línea `RECURRING` sin `priceVersionId` | Las líneas `RECURRING` y `VOLUME_DISCOUNT` guardan el `priceVersionId` de la versión de 115.200,00; la `COUPON` no. El `UPDATE` lo rechaza el trigger y la API responde 409 `PRICE_IMMUTABLE`; la línea sin versión la rechaza el `check`. El PDF de la factura no cambia | I | `invoice-price-version.int [D-031][D-025]` |
| F8-132 | Una organización piloto con su `couponCode` "Precio fundador" (50 %, `FOREVER`, atado a ella) | Compra Completo; V2 de 12.000,00 se publica y le aplica en su renovación; otra organización ingresa el mismo código; después Completo se retira con sucesor Pro (incluido en `eligiblePlanCodes`) | Checkout: el código aparece precargado, `RECURRING` 10.000,00, `COUPON` "Precio fundador" −5.000,00, total **ARS 5.000,00**. Con V2: **ARS 6.000,00**. La otra organización: 409 `PROMO_CODE_NOT_APPLICABLE` con `reason: OTHER_ORGANIZATION`. Al migrar a Pro, el descuento sigue (mismo `discount`) | I (FakeClock) | `founder-price.int [D-032][D-009]` |
| F8-133 | Modo `MAKER_CHECKER` | Ana (`FINANCE`) propone 12.000,00 y la aprueba ella misma; después la aprueba Beto (`FINANCE`). Una propuesta del job de IPC en modo `SINGLE_STEP` | Ana: 403 `PRICE_SELF_APPROVAL`; Beto: `SCHEDULED`, con el historial que muestra a Ana en `PROPOSE` y a Beto en `APPROVE_FOR_FUTURE`. La del job sigue `PROPOSED` hasta que una persona la aprueba | I | `price-approval.int [D-030]` |
| F8-134 | Las 85 suscripciones de F8-130, más una 86.ª con `cancelAtPeriodEnd` que termina el 5-abr | Se publica V2 el 10-mar; se corre el despacho dos veces; un Admin intenta apagar el email de cobro | 85 `priceChangeNotice` (la 86.ª no, porque termina antes de que le aplique) y un `billing.price_change_notice` por contacto de facturación, por email y campana: "El precio de tu plan Completo cambia de $ 10.000,00 a $ 12.000,00 por licencia por mes. Se aplica desde tu renovación del 15 abr 2027". El segundo despacho no duplica (`dedupeKey`). Apagar el email: 409 `NOTIFICATION_CATEGORY_MANDATORY` | I (FakeClock) | `price-change-notice.int [D-028]` |
| F8-135 | Todos los escenarios de F8-119 a F8-134 | Corre la suite con el `BillingInvariantChecker` después de cada día | Se suman los invariantes: a lo sumo una versión `EFFECTIVE` por `price`; el estado de cada versión coincide con el `to` de su última fila de historial; `unitAmount` de cada línea `RECURRING` = el de su `priceVersionId`; `contractedPriceVersionId` pertenece al `priceId` de la suscripción; ninguna renovación cobra una versión sin `priceChangeNotice` con 30 días. Una segunda `EFFECTIVE` insertada a mano hace fallar el checker con el nombre del invariante | I | `billing-invariants.int › precios [D-025][D-027]` |


#### F8.22 — Contratos con planes como datos y licencias (D61, plan maestro iteración 5)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F8-136 | Completo a la venta en ARS; `MAX_SELF_SERVE_SEATS` = 1.000 | `POST /api/billing/checkout` con `planCode: "COMPLETE"` y `seats: 25` | 200; la factura tiene 25 licencias en la línea `RECURRING` | Integración | checkout.seats.spec |
| F8-137 | Piloto con cupón fundador; Completo anual Educación | Checkout con `seats: 200` y el código fundador | Línea `COUPON` = −50 % del subtotal de las 200 licencias (P-84); total = 50 % del subtotal | Integración | checkout.seats.spec |
| F8-138 | `MAX_SELF_SERVE_SEATS` = 1.000 | Checkout con `seats: 1001` | 422 `SEATS_ABOVE_SELF_SERVE_LIMIT` con `max: 1000`; la interfaz muestra "Hablar con ventas" | Integración + E2E | checkout.seats.spec |
| F8-139 | Plan `TEAM_PLUS` creado en la consola en `DRAFT`, y un `planCode` que no existe (`NOPE_PLAN`) | Checkout con cada uno | `TEAM_PLUS`: 409 `PLAN_NOT_AVAILABLE`. `NOPE_PLAN`: 400 `VALIDATION_ERROR` con `issues[].path = planCode`. El esquema de `contracts` acepta los dos códigos (solo valida formato) (D74) | Unitario + integración | checkout.plan-code.spec |
| F8-140 | Feature `assessments.lti` que no está en ningún plan a la venta | Un usuario de Gratis la usa | 402 `UPGRADE_REQUIRED` con `requiredPlan: null`; la interfaz muestra "No disponible en tu plan" sin botón de compra | Integración | entitlements.upgrade-required.spec |


#### F8.23 — Compra por moneda, cuentas internas y Net-30 (D45, D50, D52, P-78)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F8-141 | Completo `SELF_SERVE`; motor USD no habilitado (antes de R5b) | Un visitante de Chile abre `/planes` y además llama a `POST /api/billing/checkout` en USD | La tarjeta muestra "Avisarme cuando pueda comprar"; la API responde 409 `PLAN_NOT_AVAILABLE`; dejar el email crea una entrada de lista de espera con país `CL` y moneda `USD`. Desde Argentina, con ARS habilitado, el checkout pasa | I, E | `purchasability.int › por moneda [D-036]` |
| F8-142 | Lista de espera con 3 entradas ARS y 2 USD | Corre `checkout:open-ars` | Sale `plan.purchase_available` solo a las 3 de ARS, una vez cada una (correrlo de nuevo no reenvía); las 2 de USD siguen esperando hasta R5b | I | `purchasability.int › aviso por moneda [D-036]` |
| F8-143 | Completo ARS en `WAITLIST`; una organización `INTERNAL` con `billing.checkout_early_access` vigente y otra `CUSTOMER` sin el beneficio | Las dos inician el checkout | La interna obtiene su checkout y su suscripción sigue el ciclo normal (`INCOMPLETE → ACTIVE`, factura y comprobante reales); la externa recibe 409 `PLAN_NOT_AVAILABLE` | I | `checkout.int › cuenta interna [D-042]` |
| F8-144 | 10 suscripciones `ACTIVE` de cuentas `CUSTOMER` y 3 de cuentas `INTERNAL` | Se piden MRR, conversión y suscripciones pagas de la consola | Cuentan solo las 10; las 3 aparecen aparte como "Internas" con su propio MRR | I | `billing-metrics.int › internas [D-042][D-023]` |
| F8-145 | Una factura Net-30 de 100.000,00 de una universidad agente de retención (*pendiente de C-12*) | Un `PLATFORM_ADMIN` registra 94.000,00 recibidos con retención de 6.000,00 tipo `IIBB` y su certificado; en otro caso, 94.000,00 sin retención | Con retención: `PAID` (neto + retenciones = total) y `manualPayment` guarda monto, tipo y certificado. Sin retención: `OPEN` con 6.000,00 pendientes. La conciliación cierra en los dos | I | `bank-transfer.int › retenciones [D-034]` |


#### F8.24 — Ajuste por IPC con modo, primer ajuste y aviso (P-76, P-85, D58, D59)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F8-146 | Regla `QUARTERLY` en `DRY_RUN` con ancla 10.000,00 en 2027-03 (IPC 1.000,0) y paso 500,00 | Se publica jun = 1.081,3 el 14-jul y corre el job dos veces | Una sola fila en `priceAdjustmentEvaluation` (período 2027-06, valor, `amountCents` 1.100.000, `outcome` `WOULD_PROPOSE`); no se crea `priceVersion` ni `priceChangeNotice` y el precio sigue en 10.000,00 | I (FakeClock) | `price-index-adjust.int › dry run [D-041]` |
| F8-147 | Una regla en `OFF`; y una regla `USD_BNA_OFFICIAL` | Llega un IPC nuevo; se intenta poner la de `USD_BNA_OFFICIAL` en `DRY_RUN` u `ON` | La de `OFF` no evalúa ni deja fila. La de `USD_BNA_OFFICIAL`: 400 `VALIDATION_ERROR` con `issues[].path` `mode` (solo admite `OFF`, P-76) | I | `price-adjustment-rule.int › modos` |
| F8-148 | Regla `QUARTERLY` en `ON`; IPC publicados todos los meses de 2027 | Corre el job a diario de febrero a diciembre | Solo evalúa en abril, julio y octubre (y en enero de 2028), cada vez con el último IPC publicado (en abril, el de marzo); en los demás meses no deja fila | I (FakeClock) | `price-index-adjust.int › trimestre calendario [D-041]` |
| F8-149 | Las 4 reglas ARS del seed en `DRY_RUN` | Corre `checkout:open-ars` | Las 4 pasan a `ON` en la misma operación; antes de eso ninguna regla ARS del seed estaba en `ON` | I | `checkout-open.int › reglas IPC [D-041]` |
| F8-150 | Suscripción mensual con alta el 1-mar (primer período pago); V2 de 12.000,00 publicada el 10-mar con `effectiveFrom` 1-abr | Corre el harness hasta el 1-jul | 1-abr: 10.000,00 (aviso de menos de 30 días). 1-may: **10.000,00** (aviso cumplido, pero el período empieza a 2 meses del alta, P-85). 1-jun: **12.000,00**. Una anual dada de alta el 1-mar no cambia dentro del año. `PriceChangeImpact` de V2 cuenta esta suscripción en junio, no en abril ni en mayo | I (FakeClock) | `renewal-price.int › 3 meses pagos [D-040][D-027]` |
| F8-151 | Una suscripción que recibe `billing.price_change_notice` para su renovación del 1-may | Se abre el email y se sigue el link; se desactiva la renovación el 20-abr | El texto dice "Puedes desactivar la renovación sin cargo antes del 1/5/2027" y el link abre Facturación con "Desactivar renovación automática"; al desactivar, el 1-may no hay factura ni cobro y la suscripción vence al fin del período | I, E | `price-notice.int › baja sin cargo [D-028]` |


#### F8.25 — Precio fundador: un canje y fin del beneficio (P-84, P-89, D56, D57)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F8-152 | Un piloto con el `discount` fundador activo (amplía F8-132) | Desactiva la renovación, la suscripción vence y vuelve a comprar con el mismo código | Al vencer: `discount.endedAt` y `endedReason` `SUBSCRIPTION_CANCELLED`. La compra nueva: 409 `PROMO_CODE_NOT_APPLICABLE` con `reason: ALREADY_REDEEMED` (`maxRedemptions = 1`); puede comprar a precio de lista | I (FakeClock) | `founder-price.int › baja y vuelta [D-035]` |
| F8-153 | Un piloto con el `discount` fundador y un cobro de renovación rechazado | Fallan los reintentos de los días 1, 3, 5 y 7 | El día 8 la suscripción pasa a `EXPIRED` y en la misma transacción el `discount` termina con `endedReason` `SUBSCRIPTION_EXPIRED`; una compra nueva con el código: 409 `PROMO_CODE_NOT_APPLICABLE` con `reason: ALREADY_REDEEMED` | I (FakeClock) | `founder-price.int › dunning [D-035]` |
| F8-154 | Un piloto con 10 licencias de Completo mensual a 10.000,00 con el 50 % fundador | El día 11 de un período de 30 días suma 5 licencias y después renueva | La factura del prorrateo lleva `SEAT_PRORATION` y su `COUPON` de −50 % sobre esas licencias; la renovación cobra 15 licencias con −50 % sobre el subtotal | I (FakeClock) | `founder-price.int › licencias agregadas [D-035]` |
| F8-155 | Un piloto que nunca compró; D-FB = 5-jul-2028 | Usa su código el 4-ago y, en otro caso, el 5-ago | 4-ago: aplica (`validUntil` = D-FB + 30 días, P-89). 5-ago: 404 `PROMO_CODE_INVALID` y su lugar del tope de 50 queda libre para `pilot:enroll` (D56) | I (FakeClock) | `founder-price.int › vencimiento del código [D-035]` |


#### F8.26 — Precio con y sin impuestos nacionales (P-76, D48)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F8-156 | Completo ARS mensual con versión vigente de 10.000,00 | Se abren `/planes` y el checkout con Tribu en monotributo y, en otro caso, en responsable inscripto con `pricesIncludeTax = true` | Los dos muestran el precio final 10.000,00 y el precio sin impuestos nacionales que calcula `PriceDisplayPolicy`: en RI, 8.264,46 (10.000,00 / 1,21 HALF_UP); en monotributo, el valor que defina C-08 (*pendiente del contador*). `/planes` y checkout muestran el mismo número | U, E | `price-display-policy.spec [D-038]` |


#### F8.27 — Sombra, conciliación contra sandbox, tope de monotributo y reloj (D51, H-12, H-22)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F8-157 | El entorno `shadow` con pilotos sincronizados | Corre una semana de facturación en sombra | En producción `count(invoice)`, `count(fiscalDocument)`, `invoiceNumberSequence` y `fiscalSequence` no cambian; en `shadow` las facturas se cobran con `FakeApprovingPaymentGateway`, los comprobantes salen en homologación y los emails van al buzón de operaciones (ningún piloto recibe nada) | I, NF | `shadow.int › aislamiento [D-037]` |
| F8-158 | Facturas de sombra de un día | Corre el chequeo diario de invariantes | Cada factura: suma de líneas = total, `priceVersionId` presente, cupón fundador = 50 % del subtotal, un `chargeKey` por período y comprobante de homologación con el mismo total. Una diferencia dispara alerta y reinicia la cuenta de días seguidos; la muestra semanal de 10 facturas queda registrada con quién la recalculó | I | `shadow.int › invariantes [D-037]` |
| F8-159 | Un export de `shadow:sync` con una organización nueva, un cambio de licencias y una versión de precio nueva; y otro export con la firma alterada | `shadow` aplica los dos | El primero aplica las tres diferencias y aplicarlo de nuevo no cambia nada; el segundo se rechaza sin aplicar nada. Producción no tiene ninguna dependencia de lectura hacia `shadow` | I | `shadow-sync.int [D-037]` |
| F8-160 | `FakeApprovingPaymentGateway` con comisión 4,10 % y una organización marcada para rechazo | Se cobran renovaciones | Las aprobadas quedan con liquidación simulada a 18 días, `feeCents` y `withholdingCents` según la configuración; la marcada recorre el dunning completo, termina `EXPIRED` y pierde el fundador (F8-153). La suite de F8-112 pasa contra este adapter | C, I | `fake-approving-gateway.contract` |
| F8-161 | Staging con Mercado Pago sandbox y pagos de prueba del día | Corre la conciliación diaria contra el sandbox | Compara los pagos del sandbox contra `paymentAttempt` con las mismas reglas de F8-92; con 0 discrepancias el job termina en verde y con alguna deja la alerta de conciliación | I | `reconciliation.sandbox.int` |
| F8-162 | `sellerFiscalProfile` `MONOTRIBUTO` con tope anual de su categoría configurado en 10.000.000,00 y umbral en 80 % | Un comprobante autorizado lleva lo facturado en los últimos 12 meses de 7.990.000,00 a 8.010.000,00 | Se dispara una vez `billing.monotributo.cap` con el acumulado y el porcentaje; los comprobantes siguientes no la repiten hasta cruzar otro umbral configurado | I | `monotributo-cap.int` |
| F8-163 | `FakeClock` en la fecha de una renovación con cobro rechazado | Se avanza el reloj por los días 1, 3, 5, 7 y 8 y se ejecuta el `DueWorkRunner` dos veces por día | Renovación, reintentos, vencimiento y activación de precios corren en la fecha del `Clock`, sin horarios fijos de pg-boss ni `now()` de Postgres; la segunda ejecución no duplica cobros ni transiciones | I (FakeClock) | `due-work.int › billing [D-003]` |


#### F8.28 — Preventa: presupuesto, olas, tope fiscal, cobro y factura manual (P-83, P-88, P-90, P-92; D62, D65, D73, D78)

Salvo que la fila diga otra cosa: ola abierta, tope fiscal con margen, `fiscalTurnoverEntry` del mes anterior cargada y Completo anual Educación vigente en 120.000,00 por licencia. Cada fila conserva la referencia al criterio PV-xx de los planes maestros.

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F8-164 | Piloto con 30 licencias; ola 1 abierta con `coverageStartDeadline` 2-oct-2028 | `presale:quote` | Venta `QUOTED`: `RECURRING` 3.600.000,00, `COUPON` "Precio fundador −50 %" −1.800.000,00, total **1.800.000,00**, con la `priceVersionId` del día y `coverageStartDeadline` 2-oct-2028 copiada de la ola; la vista previa dice "cobertura desde el fin de tu acceso de piloto" (PV-01) | U, I | `presale-quote.int › piloto [D-039]` |
| F8-165 | Institución no piloto con 25 licencias; cupón de preventa 20 % `ONCE` | `presale:quote` | 3.000.000,00 − 600.000,00 = **2.400.000,00**; cobertura desde el pago; no ocupa lugar del tope de 50 pilotos (PV-02, P-88) | U, I | `presale-quote.int › no piloto [D-039]` |
| F8-166 | 20 ventas no piloto `PAID`, `INVOICED` o `IMPORTED` en la ola abierta | `presale:quote` de otra no piloto; después se reembolsa una de las 20 y se repite | Primero: 409 `PRESALE_LIMIT_REACHED`. Después del reembolso el presupuesto sale: una venta `REFUNDED` no cuenta para el tope de la ola (PV-03) | I | `presale-quote.int › tope de la ola` |
| F8-167 | Un presupuesto de hace 8 días; y otro vigente cuya referencia de pago ya usó otra venta | `presale:record-payment` en cada uno | 409 `PRESALE_QUOTE_EXPIRED` y 409 `PRESALE_PAYMENT_DUPLICATED`; ninguna venta cambia de estado (PV-04, PV-06) | I | `presale-payment.int` |
| F8-168 | Presupuesto de 2.400.000,00 | `presale:record-payment` con neto 2.352.000,00 y retención 48.000,00 con tipo y certificado; en otro caso, neto 2.352.000,00 sin retención | Primero: `PAID`, con la retención, su tipo y el certificado en `BlobStorage`. Segundo: 400 `VALIDATION_ERROR` (neto + retenciones ≠ total) y la venta sigue `QUOTED` (PV-05) | I | `presale-payment.int › retenciones` |
| F8-169 | Venta `PAID`; `manualPointOfSale` = 5 y punto de venta del motor = 3 | `presale:record-invoice --pos 3`; después `--pos 5`; aparte, el motor intenta emitir un comprobante en el punto 5 | `--pos 3`: 422 `PRESALE_WRONG_POINT_OF_SALE`. `--pos 5`: `INVOICED` con CAE y PDF guardados. El motor: `ArcaInvoiceIssuer` rechaza el pedido sin llamar a ARCA y `fiscalSequence` no tiene fila para el 5 (PV-07, D53) | U, I | `presale-invoice.int [D-039]` |
| F8-170 | Venta no piloto pagada el 1-jul-2027; grilla vigente `v3` | `presale:record-invoice` | Grant de plan: `planCode = COMPLETE`, `featureKey` null, `kind = GRANT`, `source = PREPAID`, `sourceRef` = la venta, `gridVersionId = v3`, `startsAt`/`endsAt` = 1-jul-2027 / 1-jul-2028; "Configuración → Plan" muestra "Completo pago hasta 1/7/2028" (PV-08, D66) | I, E2E | `presale-grant.int` |
| F8-171 | Venta no piloto `INVOICED` hace 6 días, con su grant `PREPAID` vigente | `presale:refund --sale --reason` por arrepentimiento | Venta `REFUNDED`; grant cerrado con `endedReason = REVOKED`; NC C manual registrada en el punto de venta manual; la organización pierde Completo en el acto (PV-09, H6-04) | I | `presale-refund.int` |
| F8-172 | 3 ventas facturadas en julio de 2027 y una en agosto | `presale:report --month 2027-07` | Total facturado del mes (las 3), cantidad por estado y acumulado de 12 meses móviles para la alerta del monotributo (PV-14) | I | `presale-report.int` |
| F8-173 | Tope fiscal 30.000.000,00; facturado en 12 meses 27.000.000,00 (incluye 5.000.000,00 de `fiscalTurnoverEntry`) | `presale:quote` por 3.600.000,00 | 409 `PRESALE_FISCAL_CAP_REACHED` con `available` 3.000.000,00 (PV-18, D62) | I | `presale-fiscal-cap.int [D-043]` |
| F8-174 | Última `fiscalTurnoverEntry` de mayo de 2027 (falta junio) | `presale:quote` el 7-jul-2027 y el 11-jul-2027 | 7-jul: el presupuesto sale (gracia hasta el día 10, acepta el mes − 2) y la vista previa avisa "Falta cargar lo facturado en junio". 11-jul: 409 `PRESALE_FISCAL_DATA_STALE` con `lastEntryMonth` 2027-05 (PV-29, D78, H6-14) | I (FakeClock) | `presale-fiscal-cap.int › dato al día [D-043]` |
| F8-175 | Tope 30.000.000,00; facturado en 12 meses 23.900.000,00 | Se registra una factura de preventa de 200.000,00; después otra de 100.000,00 | La primera cruza el 80 %: un email a operación y el chip en O3a y O4 (`billing.presale.fiscal_cap`). La segunda no repite la alerta (D62) | I | `presale-fiscal-cap.int › alerta [D-043]` |
| F8-176 | Ola 1 cerrada el 31-oct-2027; un presupuesto del 29-oct | `presale:quote` el 2-nov-2027; `presale:record-payment` del presupuesto del 29-oct el 5-nov y, en otro caso, el 6-nov | 2-nov: 409 `PRESALE_CLOSED`, con `nextWaveOpensAt` si la ola 2 está programada. 5-nov: `PAID` (presupuesto vigente). 6-nov: 409 `PRESALE_QUOTE_EXPIRED` (PV-20) | I (FakeClock) | `presale-wave.int › cierre [D-048]` |
| F8-177 | Ninguna ola abierta todavía | `presale:quote`; después `presale:wave-open --deadline 2028-10-02`, `presale:quote` y, por último, `presale:mark-sent --sale --channel EMAIL` | Antes de abrir: 409 `PRESALE_CLOSED`. `opensAt` = el instante del `wave-open`, y la vista previa muestra la D-FB prevista de la que sale la fecha límite. El presupuesto creado y no enviado no registra D-PV; después de `mark-sent`, D-PV = ese `quoteSentAt`, siempre ≥ `opensAt` (PV-32, D73, H6-13) | I | `presale-wave.int › apertura y D-PV [D-048]` |
| F8-178 | Ola 2 abierta el 14-feb-2028 con D-LA prevista el 17-abr-2028: `closesAt` = `min(14-feb + 46 días, 16-abr)` = 31-mar-2028 | Variante A: `launch:open` registra D-LA el 20-mar-2028. Variante B: la registra el 24-abr-2028 | A: `closesAt` pasa a 19-mar-2028 y un presupuesto del 20-mar responde 409 `PRESALE_CLOSED` (PV-31). B: `closesAt` sigue en 31-mar-2028; un D-LA tardío nunca alarga la ola (H6-13) | I (FakeClock) | `presale-wave.int › ola 2 [D-048]` |
| F8-179 | Piloto con venta pagada y el cupón fundador canjeado | `presale:quote` de 10 licencias extra con la misma fecha de fin | La venta nueva referencia el mismo `discount` (`prepaidSale.discountId`); `couponCode.redemptions` no cambia; el monto es por día con `ProrationFraction` y −50 % (PV-23) | U, I | `presale-quote.int › licencias extra [D-035]` |


#### F8.29 — Preventa: importación al motor (D54, D64, D66, D67, D69, D79)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F8-180 | Venta no piloto `INVOICED` | `presale:import --sale` dos veces | Una sola `subscription` `ACTIVE` (`interval = YEAR`, `engine = IN_HOUSE`, sin medio de pago, `contractedPriceVersionId` del presupuesto, período = la cobertura, `gridVersionId` de la venta); una sola factura `PAID` con `origin = PREPAID_IMPORT`, número `PRE-5-…` y `chargeKey` del período; un solo `fiscalDocument` `AUTHORIZED`; `invoiceNumberSequence` y `fiscalSequence` sin cambios; grant cerrado con `endedReason = REPLACED` en el mismo instante; venta `IMPORTED` con `importedSubscriptionId` (PV-10, D54) | I | `presale-import.int › idempotencia [D-039]` |
| F8-181 | Cada venta importada en staging | `InvoiceComposer` en modo cálculo con los mismos datos (versión, licencias y cupón) | Mismo total que `PresaleQuoteCalculator`, línea por línea (PV-13) | U, I | `presale-import.int › mismo cálculo` |
| F8-182 | Venta no piloto presupuestada con la versión de jun-2027; versión `EFFECTIVE` de R4a (7-feb-2028) más nueva | `presale:import` el 22-may-2028 | En la misma transacción, `priceChangeNotice` y `billing.price_change_notice` encolado; la renovación usa la versión de R4a solo si pasaron ≥ 30 días desde el aviso y 3 meses pagos (D-027, D-040); si el fin cae antes de importación + 30 días, se extiende sin cargo hasta esa fecha con motivo `PRICE_NOTICE_WINDOW` (PV-15, D64) | I (FakeClock) | `presale-import.int › aviso de precio [D-045]` |
| F8-183 | Una factura `PREPAID_IMPORT` | El motor intenta emitir una NC (`POST /api/admin/billing/invoices/:id/credit-notes` o `RequestRefund`) | 422 `INVOICE_REQUIRES_MANUAL_CREDIT_NOTE`, sin NC ni `fiscalDocument`; `presale:refund` sobre la venta importada registra la NC C manual y recorta o cierra la suscripción importada (PV-17, D67) | I | `presale-refund.int › importada [D-046]` |
| F8-184 | 3 ventas importadas de organizaciones `CUSTOMER` y ninguna factura `ENGINE` | Se consultan D-PC, MRR y "suscripciones pagas" en O4 | D-PC sin registrar; MRR = 0; suscripciones pagas = 0; las importadas aparecen aparte como "Preventa" (PV-21, D69) | I | `billing-metrics.int › preventa [D-047]` |
| F8-185 | Venta no piloto con grilla `v3`, importada; `v4` le sumó una feature a Completo y `v5` (R6) le quita otra | Resolver de entitlements durante el período importado; después, la renovación | Durante el período conserva la feature quitada (GD-2, `subscription.gridVersionId = v3`) y tiene la sumada (GD-1); al renovar pasa a `v5` (PV-22, D66) | I | `presale-import.int › grilla` |
| F8-186 | 2 ventas no piloto `INVOICED` sin importar | `checkout:open-ars`; en otro caso, con una de las dos con datos que hacen fallar la importación | Primero: las importa en el mismo paso (`presale:import --pending`: dos suscripciones y dos facturas `PREPAID_IMPORT`) y sigue. Segundo: se niega a abrir y lista la venta que falló y por qué (PV-30, D79) | I | `checkout-open.int › importación pendiente` |
| F8-187 | Piloto con venta pagada y `coverageStartsAt` 2-ago-2028; ese día Completo está `RETIRED` con sucesor | Corre `presale:activate-coverage` | Crea la suscripción a Completo sin pasar por `PlanPurchasability` (no hay 409 `PLAN_NOT_AVAILABLE`), con el `gridVersionId` de la venta, y cierra el beneficio de piloto; en su primera renovación migra al sucesor según D-020 (H6-06) | I (FakeClock) | `presale-activation.int › plan retirado [D-039]` |
| F8-188 | Venta importada; `checkoutOpenedAt` null; el job diario no corrió (fallo simulado) | Llega el fin del período y corre el job de renovación | 0 facturas; la suscripción sigue `ACTIVE` con el fin extendido 30 días; fila en `presaleCoverageExtension`; alerta `billing.presale.coverage_unextended` en O4; ningún `billing.payment_method_required` (PV-11) | I (FakeClock) | `presale-extension.int › resguardo de renovación [D-044]` |
| F8-189 | Suscripción no piloto importada, sin medio de pago; `checkoutOpenedAt` 3-jul-2028 y fin 2-ago-2028 (D-AC + 30 días) | Corre el harness del 3-jul al 10-ago sin que el cliente cargue un medio | `billing.payment_method_required` el 3-jul, el 26-jul y el 1-ago; el 2-ago la renovación genera la factura al precio que resuelve D-027 y, sin medio de pago, sigue el ciclo de cobro fallido (`PAST_DUE`, días 1, 3, 5 y 7, `EXPIRED` el día 8). En un piloto, el mismo caso termina el `discount` fundador con `SUBSCRIPTION_EXPIRED` (P-84) | I (FakeClock) | `presale-renewal.int [D-035]` |


#### F8.30 — Preventa: cobertura de pilotos, extensión y reembolso (P-87, P-91, P-94, P-98; D63, D72, D77)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F8-190 | Piloto con venta pagada; fecha límite 2-oct-2028; aviso fundador 1-may-2028; D-AC = 3-jul-2028 | `checkout:open-ars`; después, `presale:refund --full` antes y después del 2-ago | D-FB = 2-ago-2028; `coverageStartsAt` = 2-ago-2028; job agendado; no existe suscripción hasta esa fecha; no recibe `plan.pilot_benefit_end_date`. `--full` responde 409 `PRESALE_FULL_REFUND_NOT_AVAILABLE` las dos veces: la cobertura empieza antes de la fecha límite (PV-12) | I (FakeClock) | `presale-activation.int › D-FB [D-044]` |
| F8-191 | Piloto con preventa; fecha límite 2-oct-2028; D-FB 2-ago-2028 | `pilot:extend-benefit` a 15-oct-2028; después, a 20-sep-2028 | Primero: 409 `PILOT_EXTENSION_PAST_COVERAGE_DEADLINE`, sin cambios. Segundo: `coverageStartsAt` = 20-sep-2028 y el job reprogramado (PV-16, D77) | I | `pilot-extend.int [D-049]` |
| F8-192 | Piloto con venta pagada; fecha límite 2-oct-2028; D-AC = 16-oct-2028 (atraso) | Pide el reembolso completo el 20-oct-2028 | D-FB = 15-nov-2028; `--full` permitido (fecha límite cumplida y cobertura sin empezar); NC C manual registrada; venta `REFUNDED`; job de activación cancelado; el beneficio de piloto sigue hasta D-FB (PV-25, P-94) | I (FakeClock) | `presale-refund.int › completo [D-044]` |
| F8-193 | Piloto con venta pagada; fecha límite 2-oct-2028; D-AC = 15-sep-2028 | Pide el reembolso completo el 5-oct-2028 y, en otro caso, el 16-oct-2028 | D-FB = 15-oct-2028. 5-oct: `--full` permitido. 16-oct (cobertura empezada): 409 `PRESALE_FULL_REFUND_NOT_AVAILABLE` y aplica la baja normal (PV-26, P-94) | I (FakeClock) | `presale-refund.int › ventana [D-044]` |
| F8-194 | Piloto con venta pagada; fecha límite 2-oct-2028; checkout sin abrir ese día (D-AC 16-oct-2028); y otro piloto cuya cobertura ya empezó | Corre el job de la fecha límite el 2-oct, dos veces | Al primero: una sola `billing.prepaid_refund_available` (email y campana) y el aviso en "Configuración → Plan" ("Tu año pago todavía no empezó. Puedes pedir el reembolso completo"), que se quita cuando la cobertura empieza o la venta pasa a `REFUNDED`. Al segundo no se le envía nada (P-98, H6-10) | I (FakeClock), E2E | `presale-refund-notice.int [D-044]` |
| F8-195 | Piloto **sin** compra; D-FB 2-ago-2028; `validUntil` 1-sep-2028 | `pilot:extend-benefit` a 20-sep-2028 | `couponCode.validUntil` = 20-oct-2028 (PV-27, D77, P-89) | I | `pilot-extend.int › sin compra [D-049]` |
| F8-196 | Venta no piloto pagada el 1-jul-2027 (fin 1-jul-2028); D-AC se atrasa al 15-jul-2028 | Corre el job diario el 24-jun-2028; se consulta el acceso el 2-jul; corre `checkout:open-ars` el 15-jul | 24-jun: fin = 31-jul-2028 y `billing.prepaid_coverage_extended`. 2-jul: acceso a Completo vigente. 15-jul: fin = max(31-jul, 14-ago) = **14-ago-2028**, motivo `CHECKOUT_OPENED`, y aviso con la fecha final (PV-19, D72) | I (FakeClock) | `presale-extension.int › apertura [D-044]` |
| F8-197 | `checkoutOpenedAt` null; venta con fin dentro de 7 días | El job diario corre dos veces el mismo día | Una sola extensión, una sola fila en `presaleCoverageExtension` y un solo aviso (PV-28) | I | `presale-extension.int › idempotencia [D-044]` |
| F8-198 | Suscripción no piloto importada con fin 1-jul-2028; D-AC se atrasa al 3-sep-2028 | Corre el job diario el 24-jun y el 24-jul; desde el 25-jul se apaga (fallo simulado) y llega el 30-ago; corre `checkout:open-ars` el 3-sep | 24-jun: fin 31-jul (fila 1; el período viene de `PREPAID_IMPORT`). 24-jul: fin 30-ago (fila 2; el período viene de una extensión `CHECKOUT_PENDING`). 30-ago: el resguardo de la renovación extiende a 29-sep con alerta en O4, sin factura. 3-sep: fin = max(29-sep, 3-oct) = 3-oct. En ningún momento hay `PAST_DUE` (H6-05) | I (FakeClock) | `presale-extension.int › extensiones sucesivas [D-044]` |
| F8-199 | `checkoutOpenedAt` null: (a) venta no piloto `REFUNDED` con su grant cerrado como `REVOKED`; (b) suscripción importada con `cancelAtPeriodEnd` (baja pedida, A-03) y fin dentro de 7 días | Corre el job diario; se consulta el acceso de (a); llega el fin de (b) | (a): sin acceso a Completo (el resguardo del resolver solo toma grants vencidos por `EXPIRED`) y sin extensión. (b): sin extensión; al fin pasa a `EXPIRED` como cualquier baja. Ninguna fila nueva en `presaleCoverageExtension` (H6-04) | I (FakeClock) | `presale-extension.int › ventas no vigentes [D-044]` |


#### F8.31 — Precios, IPC trimestral y sombra con preventa (D70, D71, D75, D76, H6-08)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F8-200 | `price:publish` en K2 | Se publica una versión para hoy y otra para el día 1 del mes siguiente | Las dos pasan por `Price.publish` (`PUBLISH_FOR_TODAY` → `EFFECTIVE`, `PUBLISH_FOR_FUTURE` → `SCHEDULED`) con su fila de `priceVersionStatusChange`; el test de las 88 combinaciones de `PriceVersionStateMachine` incluye ese camino y acepta las filas ya existentes (PV-24, D70) | U, I | `price-publish-cli.int [D-026]` |
| F8-201 | `launch:open` registró D-LA el 17-abr-2028; `checkoutOpenedAt` null; regla de IPC en `DRY_RUN` | `FINANCE` propone una versión de Completo ARS el 10-may y se corre `price:publish` ese día; llega el IPC de abril; después corre `checkout:open-ars` y se repite la propuesta | Antes de abrir: 409 `PRICE_LIST_FROZEN` en los dos, sin filas nuevas; la regla deja su `priceAdjustmentEvaluation` como siempre. Después de abrir: la propuesta se crea (D71) | I (FakeClock) | `price-publication-policy.int › lista congelada` |
| F8-202 | Un `price` en ARS | `PUT /api/admin/billing/prices/:priceId/adjustment-rule` con `periodicity: MONTHLY` | 400 `VALIDATION_ERROR` con `issues[].path = periodicity` (solo `QUARTERLY` en el MVP); un insert directo en la base falla por el check (D75, P-76) | U, I | `price-adjustment-rule.int › solo trimestral [D-050]` |
| F8-203 | Entorno `shadow` con `shadow:seed-subscriptions`, 2 ventas de pilotos con `coverageStartsAt` y 2 no pilotos con fin dentro de 10 días; `checkoutOpenedAt` null en `shadow` | Corren una semana `presale:import --pending`, `presale:extend-pending-coverage` y la renovación; aparte, se llama a un comando `shadow:*` con `TRIBU_SHADOW_TOOLS_ENABLED=false` | Las ventas se importan, las coberturas no piloto se extienden y el chequeo diario de invariantes informa 0 suscripciones `PAST_DUE` con período `PREPAID_IMPORT`. Con la variable en `false`, el comando responde que no está habilitado (H6-08, D76) | I | `shadow-presale.int [D-037]` |


#### F8.32 — Pantallas en detalle (relevamiento 27-nov)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F8-204 | `/planes` | Se elige "Docentes y estudiantes" y "Mensual" y se recarga | La URL tiene `?line=education&period=month` y la página vuelve con esa selección, también sin JS | E | `plans-page.e2e › estado en URL` |
| F8-205 | Un usuario con `preferredLine = EDUCATION` | Abre `/planes` sin parámetros | Ve la línea Educación y el período Anual elegidos | E | `plans-page.e2e › defaults` |
| F8-206 | La grilla de lanzamiento (Gratis + Completo a la venta) | Se abre `/planes` | Hay tarjetas Gratis, Completo (destacada, primera en móvil) e Instituciones; un plan `OFF_SALE` no tiene tarjeta (P-62) | E | `plans-page.e2e › tarjetas` |
| F8-207 | Un visitante sin sesión antes de D-AC | Toca "Avisarme cuando pueda comprar" en Completo | Abre el diálogo con el email vacío y "Avisarme" deshabilitado; con "abc@" muestra "Ingresa un email válido"; con un email válido muestra "Listo. Te escribimos a {email} cuando puedas comprar" | E | `waitlist-dialog.e2e` |
| F8-208 | Un usuario ya anotado en la lista de espera | Abre `/planes` | El CTA de Completo dice "Te avisaremos" y está deshabilitado | E | `plans-page.e2e › ya anotado` |
| F8-209 | Un usuario en la prueba de Completo con 5 días restantes | Abre `/planes` | La tarjeta Completo lleva el chip "Estás probando Completo · quedan 5 días" y su CTA sigue a `PlanPurchasability` | E | `plans-page.e2e › prueba` |
| F8-210 | Un visitante sin sesión con Completo `SELF_SERVE` | Toca "Comprar Completo" | Pasa por el registro y vuelve al checkout de Completo con la línea y el período elegidos (`continue` validado) | E | `plans-page.e2e › comprar sin sesión` |
| F8-211 | La tabla comparativa con 20 filas | Se hace scroll vertical | El encabezado con los nombres de los planes queda fijo; las features futuras dicen "Próximamente" | E | `plans-page.e2e › tabla` |
| F8-212 | `/planes` en 375 px | Se mira | Las tarjetas se apilan en una columna con Completo primero; la tabla se desplaza en horizontal con la primera columna fija y sin scroll horizontal de la página | E | `plans-page.e2e › móvil` |
| F8-213 | Una pregunta frecuente | Se pulsa Enter con el foco en ella | Se despliega con altura `motion.duration.base`, `aria-expanded=true`; otra abierta sigue abierta | E | `plans-page.e2e › faq` |
| F8-214 | Un control pago con estrella | Se pasa el mouse 400 ms o se enfoca | `Tooltip` "Función de {plan}"; el control no está deshabilitado y al usarlo abre el `UpgradeDialog` sin ejecutar la acción | E | `paid-feature.e2e` |
| F8-215 | El `UpgradeDialog` abierto desde "Exportar" | Se mira y se pulsa Esc | Muestra el badge del plan mínimo, "{Función} es parte de {plan}", la frase de valor localizada, "Ahora no" y "Ver planes"; Esc cierra y el foco vuelve a "Exportar" | E | `upgrade-dialog.e2e › contenido` |
| F8-216 | "Ver planes" en el `UpgradeDialog` de `results.export.xlsx` | Se toca | Va a `/planes?from=results.export.xlsx` con la línea del usuario elegida | E | `upgrade-dialog.e2e › ver planes` |
| F8-217 | Un 402 con `requiredPlan: null` | Se muestra el modal | Título "No disponible en tu plan", sin "Ver planes", con un solo botón "Entendido" (F8-140) | E | `upgrade-dialog.e2e › ningún plan` |
| F8-218 | Resultados bloqueados (`LockedContent`) | Se navega con Tab | El foco no entra al contenido desenfocado (`inert`); va directo a "Ver planes" de la tarjeta central | E | `locked-results.a11y.e2e` |
| F8-219 | Un usuario Gratis | Mira la barra superior | Chip "Gratis" y botón "Mejorar plan" a `/planes`; con Completo pago, solo el chip "Completo" sin botón | E | `plan-chip.e2e` |
| F8-220 | Una organización en el día 3 de la prueba de 7 días | Mira la barra superior | El chip dice "Completo · prueba: 4 días" y no hay franja (`PlanBanner`) hasta el día anterior al fin (P-86) | E (FakeClock) | `plan-chip.e2e › prueba` |
| F8-221 | La prueba que termina mañana | Se abre la app | `PlanBanner` "Tu acceso a Completo termina mañana. Lo que creaste se conserva." con el CTA que corresponde a `PlanPurchasability`; no tiene botón de cerrar | E (FakeClock) | `plan-banner.e2e › fin de prueba` |
| F8-222 | Una suscripción `PAST_DUE` y además un beneficio que vence en 7 días | Se abre la app | Se ve una sola franja, la de `PAST_DUE`, con "Actualizar medio de pago" para un Admin; un Miembro ve "Avísale a quien administra el workspace" sin botón | E | `plan-banner.e2e › prioridad` |
| F8-223 | Un Admin con Completo pago | Abre Facturación | Ve "Se renueva el {fecha} por {monto}", el medio "{marca} terminada en {últimos 4}", las licencias "{asignadas} de {total} en uso" y la tabla de facturas con estado como texto e ícono | E | `billing.e2e › pago` |
| F8-224 | Una factura con el comprobante sin autorizar | Se mira su fila | La descarga del comprobante está deshabilitada con `Tooltip` "Comprobante en proceso"; la de la factura comercial funciona | E | `billing.e2e › comprobante en proceso` |
| F8-225 | La renovación desactivada | Se abre Facturación | La tarjeta dice "Tu plan termina el {fecha}" y la acción principal es "Reactivar renovación" | E | `billing.e2e › reactivar` |
| F8-226 | Una organización en la prueba antes de D-AC | Un Admin abre Facturación | "Completo · prueba hasta el {fecha}", sin "Próximo cobro", con "Avisarme cuando pueda comprar"; en Facturas, "Cuando compres un plan, tus facturas van a aparecer acá" | E | `billing.e2e › prueba` |
| F8-227 | Un Miembro (no Admin) | Abre `/app/settings/billing` | `EmptyState` "Solo quien administra el workspace puede ver la facturación", sin acciones (la API responde 403, F8-51) | E | `billing.e2e › sin permiso` |
| F8-228 | El diálogo "Comprar más licencias" | Se cambia la cantidad con + y − | La vista previa del prorrateo se recalcula con debounce; "Pagar {monto}" queda deshabilitado mientras cotiza y el monto cambia con `OdometerNumber` | E | `buy-seats.e2e` |
| F8-229 | Facturación | La carga falla | "No pudimos cargar tu facturación" con "Reintentar" | E | `billing.e2e › error` |


#### F8.33 — Decisiones del relevamiento detallado (P-144 a P-147)

| ID | Dado | Cuando | Entonces | Nivel | Test |
|---|---|---|---|---|---|
| F8-230 | Un visitante sin sesión | Abre `/planes` | Ve el encabezado del sitio de la Fase 10.1 con "Iniciar sesión" y "Empezar gratis"; "Empezar gratis" lleva al registro con `continue=/planes` y los parámetros actuales | E | `plans-page.e2e › encabezado sin sesión` |
| F8-231 | Un usuario con sesión | Abre `/planes` | El mismo encabezado muestra solo "Ir a la app", que lleva a su último workspace abierto; no hay "Iniciar sesión" (P-146) | E | `plans-page.e2e › encabezado con sesión` |
| F8-232 | Un visitante sin sesión y sin parámetros | Abre `/planes` | Empresas y **Anual** elegidos; con `?period=month` abre en Mensual (P-147) | E | `plans-page.e2e › anual por defecto` |
| F8-233 | Una grilla con `security.sso_scim` y `workspace.groups` *futuro*, `publicVisible = false` y valor solo en un plan `DRAFT` | Se abre `/planes` | Ninguna fila, tarjeta ni badge menciona SSO, SCIM, grupos ni "Enterprise", y no hay "Contactar ventas" fuera de la tarjeta de Instituciones (P-144) | E | `plans-page.e2e › sin enterprise` |
| F8-234 | Un Admin en Gratis | Abre la configuración del workspace | Ninguna sección muestra un badge de un plan que no está `ON_SALE` ni funciones sin construir; las secciones de Completo llevan el badge "Completo" y "Ver planes" (P-144) | E | `workspace-settings.e2e › sin enterprise` |
| F8-235 | Un usuario Gratis | Recorre la barra superior, el menú del avatar y la home | No hay contador de uso (participantes, sesiones ni colaboradores) en ningún lugar (P-145) | E | `plan-chip.e2e › sin contador` |
| F8-236 | Una presentación de una organización Gratis con 2, con 3 y con 5 sesiones | Se abre su pestaña Resultados | Con 2, sin aviso; con 3, "Con Gratis ves el detalle de las últimas 3 sesiones…"; con 5, "2 sesiones anteriores muestran solo el resumen…"; en los dos últimos, "Ver planes" va a `/planes?from=results.history_sessions`; el aviso no tiene botón de cerrar | E | `results-limit-notice.e2e` |
| F8-237 | Una organización en Completo o con un beneficio de `results.history_sessions` = ∞ | Abre Resultados de una presentación con 8 sesiones | No hay aviso de límite | E | `results-limit-notice.e2e › ilimitado` |

## Patrones de diseño usados

- **Specification**: `EntitlementPolicy.check(organizationId, featureKey, context)` devuelve `Allowed | Denied(requiredPlan)`. Lo usan los guards de NestJS (`@RequiresFeature('results.export')`) y el front (`useEntitlement`), siempre con la misma fuente.
- **State**: `Subscription` con transiciones explícitas (`activate`, `expireIncomplete`, `markPastDue`, `recover`, `cancelAtPeriodEnd`, `expire`, `refund`) que validan el estado previo. `Invoice` (`recalculate`, `finalize`, `discard`, `pay`, `void`, `markUncollectible`) y `FiscalDocument` (`PENDING → AUTHORIZED | REJECTED`, `REJECTED → PENDING` al reintentar) tienen su propia máquina, sin setters públicos.
- **Ports & Adapters, tres puertos nuevos** (P-29), más `Clock` de la Fase 1 (`SystemClock` / `FakeClock`):
  - **`BillingEngine`**: cotizar, iniciar checkout, cambiar plan o licencias (con vista previa), renovar, cancelar, reembolsar y aplicar eventos de pago. Emite eventos de dominio por el outbox (`SubscriptionActivated`, `InvoiceFinalized`, `InvoicePaid`, `SubscriptionPastDue`, `SubscriptionChanged`, `CreditNoteIssued`). Adapters: `InHouseBillingEngine` (ARS), `PaddleBillingEngine` (USD, proyección por webhook) y `FakeBillingEngine`. Los elige `BillingEngineResolver` (Strategy) según `billingCountry`.
  - **`PaymentGateway`**: solo **mueve plata**: crear checkout o guardar medio de pago, `chargeStoredMethod(amount, idempotencyKey)`, reembolsar, parsear webhooks y listar pagos liquidados para la conciliación. El resultado de un cobro llega **siempre por evento**, aunque el proveedor responda sincrónicamente. Declara `capabilities` (`storedMethodCharge`, `providerManagedRenewal`, `partialRefund`). Adapters: `MercadoPagoPaymentGateway` (modos `AUTOMATIC_PAYMENTS` y `PREAPPROVAL`), `MobbexPaymentGateway`, `PaddlePaymentGateway`, `BankTransferGateway` y `FakePaymentGateway`.
  - **`InvoiceIssuer`**: autorizar comprobantes fiscales y notas de crédito fiscales. Adapters: `ArcaInvoiceIssuer` (WSAA + `wsfev1` + `wsfexv1`, P-51) y `FakeInvoiceIssuer` (numeración y CAE deterministas, fallas programables: 503, *timeout* ambiguo, rechazo).
  - **Anti-Corruption Layer**: los tipos de Mercado Pago, Mobbex, Paddle y ARCA no salen de los adapters; el dominio solo ve `PaymentEvent` (`PAYMENT_APPROVED`, `PAYMENT_FAILED`, `REFUNDED`, `SUBSCRIPTION_UPDATED`, `PAYOUT_SETTLED`…) y `FiscalAuthorization`.
  - Cada puerto tiene su suite de contrato (`billingEngineContract`, `paymentGatewayContract`, `invoiceIssuerContract`).
- **Factory (punto único de emisión)**: `InvoiceComposer` es el único que crea `Invoice`; lo verifica un test de arquitectura (D-007).
- **State + Aggregate para precios**: `Price` es la raíz del agregado y la única que crea o mueve sus `PriceVersion` (`propose`, `publish`, `approve`, `reject`, `withdraw`, `expire`, `cancel`, `activateDueVersions`); cada transición consulta `PriceVersionStateMachine` y agrega su `PriceVersionStatusChange`. Policies puras: `SingleOpenPriceProposalPolicy`, `PriceChangeReasonPolicy`, `PriceEffectiveDatePolicy`, `ScheduledPriceVersionCancellablePolicy`, `PriceApprovalPolicy` (modo y aprobador ≠ proponente), `PriceAdjustmentEligibilityPolicy` (solo ARS). `RenewalPriceResolver` aplica D-027 y `PriceIndexAdjustmentCalculator` aplica D-029. Puerto nuevo `PriceIndexProvider` (INDEC, manual y fake).
- **Strategy**: `PriceCalculator` con `VolumeDiscountPricing`; un precio especial para Education es otra estrategia, no un `if`. `FiscalDocumentTypeResolver` elige C, A, B o E según el `sellerFiscalProfile` vigente y la condición del receptor.
- **Policy**: `RefundEligibilityPolicy`, `CouponEligibilityPolicy` y `PlanChangePolicy` puras, que devuelven `Allowed | Denied(reason)`; el `reason` alimenta el 409 correspondiente.
- **Transactional Outbox (reutiliza la Fase 7)**: el webhook solo verifica la firma, guarda el `PaymentEvent` en el outbox y responde 200. El consumidor aplica la transición de la suscripción de forma idempotente. La emisión fiscal también es un consumidor del outbox (`InvoicePaid`, `InvoiceFinalized`, `CreditNoteIssued`, `PayoutSettled`), así una caída de ARCA nunca bloquea un cobro.
- **Value Objects**: `Money` (centavos en `bigint` con tipo marcado `Cents` + moneda ISO; suma y resta solo con la misma moneda; `divideRounded` HALF_UP sobre el valor absoluto), `Percentage` (puntos básicos), `BillingPeriod` (inicio, fin y ancla, con `Temporal.PlainDate` en hora argentina) y `ProrationFraction` (días restantes / días del período). Una regla de lint prohíbe `number` y `Date` en `billing/domain`; Drizzle usa `bigint({ mode: 'bigint' })`.

## Contratos

```ts
export const PlanCode = z.string().regex(/^[A-Z][A-Z0-9_]{1,29}$/)
export const MAX_SELF_SERVE_SEATS_DEFAULT = 1000
export const PlanCatalogDto = z.object({ line: z.enum(['BUSINESS', 'EDUCATION']), plans: z.array(z.object({ code: PlanCode, monthlyPrice: MoneyDto.nullable(), yearlyPrice: MoneyDto.nullable() })) })
export const MoneyDto = z.object({ amount: z.string().regex(/^-?\d+\.\d{2}$/), currency: z.enum(['ARS', 'USD']) })
export const IvaCondition = z.enum(['FINAL_CONSUMER', 'MONOTRIBUTO', 'REGISTERED_TAXPAYER', 'EXEMPT'])
export const BillingProfileDto = z.object({ legalName: z.string().min(1).max(120), country: z.string().length(2), taxIdType: z.enum(['CUIT', 'CUIL', 'DNI', 'FOREIGN']), taxId: z.string().min(1).max(30), ivaCondition: IvaCondition.optional(), address: AddressDto })
export const CheckoutRequest = z.object({ planCode: PlanCode, line: z.enum(['BUSINESS', 'EDUCATION']), interval: z.enum(['MONTH', 'YEAR']), seats: z.number().int().min(1), couponCode: z.string().max(30).optional(), billingProfile: BillingProfileDto, paymentMethod: z.enum(['CARD', 'BANK_TRANSFER']).default('CARD') })
export const InvoiceLineDto = z.object({ kind: z.enum(['RECURRING', 'VOLUME_DISCOUNT', 'COUPON', 'PRORATION_CREDIT', 'PRORATION_DEBIT', 'SEAT_PRORATION', 'ONE_OFF']), description: z.string(), periodStart: z.string().date(), periodEnd: z.string().date(), quantity: z.number().int(), unitAmount: MoneyDto, amount: MoneyDto, proration: z.object({ remainingDays: z.number().int(), periodDays: z.number().int() }).nullable() })
export const CheckoutQuoteDto = z.object({ lines: z.array(InvoiceLineDto), taxableAmount: MoneyDto, taxes: z.array(z.object({ rateBasisPoints: z.number().int(), amount: MoneyDto })), balanceApplied: MoneyDto, total: MoneyDto, pricesIncludeTax: z.boolean(), renewsAt: z.string().datetime(), renewalAmount: MoneyDto, prorationDate: z.string().datetime().nullable() })
export const InvoiceDto = z.object({ id: z.string().uuid(), number: z.string().nullable(), status: z.enum(['DRAFT', 'OPEN', 'PAID', 'VOID', 'UNCOLLECTIBLE']), periodStart: z.string().date(), periodEnd: z.string().date(), lines: z.array(InvoiceLineDto), total: MoneyDto, amountDue: MoneyDto, dueAt: z.string().datetime().nullable(), fiscalDocument: z.object({ type: z.enum(['A', 'B', 'C', 'E']), status: z.enum(['PENDING', 'AUTHORIZED', 'REJECTED']), number: z.string().nullable(), cae: z.string().nullable() }).nullable(), creditNotes: z.array(z.object({ number: z.string(), amount: MoneyDto, reason: z.enum(['REFUND', 'ERROR', 'VOID_AFTER_FISCAL']) })) })
export const UpgradeRequiredError = z.object({ code: z.literal('UPGRADE_REQUIRED'), feature: z.string(), requiredPlan: PlanCode.nullable() })
```

Reglas de los contratos (D61, iteración 5 del plan maestro, aplicadas el 27-nov-2026):
- `PlanCode` es texto validado por formato: los planes son datos (P-62) y la consola crea códigos nuevos sin cambiar contratos. El backend valida `planCode` contra el catálogo y contra `PlanPurchasability` (D74, R82.15): un código **inexistente** responde 400 `VALIDATION_ERROR` (`issues[].path = planCode`); un código que **existe pero no se puede comprar** (`DRAFT`, `RETIRED`, `OFF_SALE` para una compra nueva, `WAITLIST` o moneda sin motor habilitado) responde 409 `PLAN_NOT_AVAILABLE`. El esquema de `contracts` acepta los dos: solo valida el formato. La importación de una preventa no es una compra y no pasa por `PlanPurchasability` (H6-06).
- `seats` no tiene tope en el esquema: el backend lo valida contra `MAX_SELF_SERVE_SEATS` (configuración, 1.000 por defecto) y responde 422 `SEATS_ABOVE_SELF_SERVE_LIMIT` arriba de eso; la interfaz muestra "Hablar con ventas".
- `UpgradeRequiredError.requiredPlan` es `null` cuando la feature no está en ningún plan a la venta (P-62).


Puertos (en `billing/application/ports`):

```ts
export interface BillingEngine {
  quote(request: QuoteRequest): Promise<Quote>
  startCheckout(request: StartCheckoutRequest): Promise<CheckoutSession>
  previewPlanChange(request: PlanChangeRequest): Promise<Quote>
  changePlan(request: PlanChangeRequest & { prorationDate: Instant }): Promise<PlanChangeResult>
  previewSeatChange(request: SeatChangeRequest): Promise<Quote>
  changeSeats(request: SeatChangeRequest & { prorationDate: Instant }): Promise<SeatChangeResult>
  setAutoRenew(subscriptionId: SubscriptionId, enabled: boolean): Promise<void>
  requestRefund(subscriptionId: SubscriptionId): Promise<CreditNote>
  applyPaymentEvent(event: PaymentEvent): Promise<void>
}

export interface PaymentGateway {
  readonly id: 'MERCADO_PAGO' | 'MOBBEX' | 'PADDLE' | 'BANK_TRANSFER' | 'FAKE'
  readonly capabilities: { storedMethodCharge: boolean; providerManagedRenewal: boolean; partialRefund: boolean }
  createCheckout(request: GatewayCheckoutRequest): Promise<GatewayCheckout>
  chargeStoredMethod(request: { paymentMethodRef: string; amount: Money; idempotencyKey: string; description: string }): Promise<{ attemptRef: string }>
  scheduleRecurringAmount?(request: { recurringRef: string; amount: Money; chargeOn: PlainDate }): Promise<void>
  refund(request: { paymentRef: string; amount: Money; idempotencyKey: string }): Promise<{ refundRef: string }>
  parseWebhook(rawBody: Buffer, headers: Record<string, string>): Promise<PaymentEvent[]>
  listSettledPayments(range: { from: Instant; to: Instant }): AsyncIterable<SettledPayment>
}

export interface InvoiceIssuer {
  issue(request: FiscalDocumentRequest): Promise<FiscalAuthorization>
  findAuthorized(key: { pointOfSale: number; documentType: FiscalDocumentType; number: bigint }): Promise<FiscalAuthorization | null>
  lastAuthorizedNumber(key: { pointOfSale: number; documentType: FiscalDocumentType }): Promise<bigint>
}
```

`scheduleRecurringAmount` solo existe en adapters con `providerManagedRenewal` (Mercado Pago `PREAPPROVAL`). `FiscalDocumentRequest` lleva tipo, punto de venta, número a pedir, receptor (documento y `CondicionIVAReceptorId`), importes por alícuota, moneda y cotización, y el comprobante asociado si es nota de crédito.

## Backend

### Schema (migración `0008_billing`)

```ts
plan:          code varchar(12) pk, line varchar(10), sortOrder int, active boolean
price:              id uuid pk, planCode → plan, line varchar(10), currency char(3), interval varchar(5), providerProductRef varchar(80) null, version int default 1, createdBy, createdAt; unique (planCode, line, currency, interval)
priceVersion:       id uuid pk, priceId → price, status varchar(10) (PROPOSED | SCHEDULED | EFFECTIVE | SUPERSEDED | REJECTED | WITHDRAWN | EXPIRED | CANCELLED), unitAmountCents bigint, perExtraSeatDiscountCents bigint, effectiveFrom date (00:00 hora argentina), origin varchar(16) (INITIAL | MANUAL | INDEX_ADJUSTMENT), changeReason varchar(1000), adjustmentRuleId → priceAdjustmentRule null, indexSnapshot jsonb null, previousVersionId → priceVersion null, providerPriceRef varchar(80) null, proposedBy uuid null (FK a staffUser en `0008b`), proposedByProcess varchar(60) null, proposedAt, decidedBy null, decidedAt null, decisionReason null, directPublication boolean, cancelledBy null, cancelledAt null, cancellationReason null
                    check (unitAmountCents > 0 and 0 <= perExtraSeatDiscountCents <= unitAmountCents); check ((proposedBy is null) <> (proposedByProcess is null)); check (status in ('PROPOSED','WITHDRAWN','EXPIRED') or (decidedBy is not null and decidedAt is not null)); check (status <> 'REJECTED' or decisionReason is not null); check (status <> 'CANCELLED' or cancellationReason is not null)
                    unique parcial (priceId) where status = 'PROPOSED'; unique parcial (priceId, effectiveFrom) where status in ('SCHEDULED','EFFECTIVE'); unique parcial (priceId) where status = 'EFFECTIVE'; índice (priceId, effectiveFrom desc) where status in ('SCHEDULED','EFFECTIVE','SUPERSEDED')
                    trigger: rechaza UPDATE de priceId, unitAmountCents, perExtraSeatDiscountCents y effectiveFrom (PRICE_IMMUTABLE)
priceVersionStatusChange: id uuid pk, priceVersionId → priceVersion, fromStatus varchar(10) null, toStatus varchar(10), event varchar(20), actorStaffId uuid null (FK a staffUser en `0008b`), actorProcess varchar(60) null, changedAt, reason varchar(1000) null; check ((actorStaffId is null) <> (actorProcess is null)); trigger append-only
priceAdjustmentRule: id uuid pk, priceId → price, indexCode varchar(16) (IPC_NATIONAL | USD_BNA_OFFICIAL), periodicity varchar(9) (QUARTERLY; check periodicity = 'QUARTERLY' en el MVP, D75), roundingStepCents bigint, anchorAmountCents bigint, anchorSeatDiscountCents bigint, anchorIndexPeriod char(7), lastEvaluatedPeriod char(7) null, lastProposedVersionId → priceVersion null, mode varchar(7) (OFF | DRY_RUN | ON), capBasisPoints int null, version int, createdBy, createdAt, updatedAt; unique parcial (priceId) where mode <> 'OFF'; check (indexCode <> 'USD_BNA_OFFICIAL' or mode = 'OFF'); trigger: solo para price.currency = 'ARS'
priceAdjustmentEvaluation: id uuid pk, ruleId → priceAdjustmentRule, period char(7), mode varchar(7) (DRY_RUN | ON), indexValueScaled bigint, amountCents bigint, seatDiscountCents bigint, outcome varchar(14) (NO_CHANGE | WOULD_PROPOSE | PROPOSED | BLOCKED), proposedVersionId → priceVersion null, evaluatedAt; unique (ruleId, period)
priceIndexValue:    indexCode varchar(16), period char(7) ('2027-03'), valueScaled bigint (× 10.000), publishedOn date, source varchar(10) (INDEC | MANUAL), recordedBy null, recordedAt; pk (indexCode, period)
priceChangeNotice:  subscriptionId → subscription, priceVersionId → priceVersion, notificationId uuid, sentAt, appliesFromPeriodStart date null, cancelledAt null; pk (subscriptionId, priceVersionId)
sellerFiscalProfile: id uuid pk, taxStatus varchar(22) (MONOTRIBUTO | RESPONSABLE_INSCRIPTO), cuit varchar(11), legalName, domesticPointOfSale int, exportPointOfSale int, manualPointOfSale int null (D53), pricesIncludeTax boolean, validFrom timestamptz unique, createdBy, createdAt
billingProfile:     organizationId pk → organization, legalName, country char(2), taxIdType varchar(8), taxId varchar(30), ivaCondition varchar(20) null, address jsonb, email, updatedAt
subscription:       id uuid pk, organizationId → organization, planCode → plan, line varchar(10), interval varchar(5), currency char(3), billingCountry char(2), seats int, status varchar(18), engine varchar(10) (IN_HOUSE | PADDLE), gatewayId varchar(14), providerRef varchar(80) null, paymentMethodRef varchar(120) null, priceId → price, contractedPriceVersionId → priceVersion, gridVersionId → planGridVersion, billingAnchorDay smallint, billingAnchorMonth smallint null, currentPeriodStart, currentPeriodEnd, cancelAtPeriodEnd boolean, pastDueSince null, checkoutExpiresAt null, lastProviderEventAt null, purchasedAt; unique parcial (organizationId) where status in ('INCOMPLETE', 'ACTIVE', 'PAST_DUE')
subscriptionItem:   id uuid pk, subscriptionId → subscription, kind varchar(10) (SEATS), quantity int, priceVersionId → priceVersion
pendingChange:      id uuid pk, subscriptionId → subscription, kind varchar(10) (PLAN | SEATS | INTERVAL), payload jsonb, effectiveAt, createdAt, appliedAt null, cancelledAt null
renewalNotice:      subscriptionId → subscription, periodStart, amountCents bigint, currency char(3), sentAt; pk (subscriptionId, periodStart)
seatAssignment:     subscriptionId → subscription (cascade), userId → user; pk (subscriptionId, userId)
coupon:             id uuid pk, name, kind varchar(7) (PERCENT | AMOUNT), percentOffBasisPoints int null, amountOffCents bigint null, currency char(3) null, duration varchar(9) (ONCE | REPEATING | FOREVER), durationPeriods int null, eligiblePlanCodes text[] null, createdBy, createdAt
couponCode:         code citext pk, couponId → coupon, status varchar(6) (ACTIVE | PAUSED), validUntil null, maxRedemptions int null, redemptions int default 0, firstPurchaseOnly boolean, minAmountCents bigint null, organizationId null
discount:           id uuid pk, subscriptionId → subscription, couponId → coupon, couponCode null, position smallint, remainingPeriods int null, appliedAt, endedAt null, endedReason varchar(22) null (SUBSCRIPTION_CANCELLED | SUBSCRIPTION_EXPIRED); unique (subscriptionId, position)
invoice:            id uuid pk, number varchar(20) null unique, organizationId, subscriptionId → subscription, chargeKey varchar(120), status varchar(14), currency char(3), periodStart, periodEnd, subtotalCents bigint, discountCents bigint, taxableCents bigint, taxCents bigint, totalCents bigint, balanceAppliedCents bigint, amountDueCents bigint, billingSnapshot jsonb, sellerFiscalProfileId → sellerFiscalProfile null, dueAt null, finalizedAt null, paidAt null, voidedAt null, blobKey varchar(200) null, origin varchar(14) (ENGINE | PREPAID_IMPORT) default 'ENGINE'; unique parcial (chargeKey) where status <> 'VOID'
invoiceLine:        id uuid pk, invoiceId → invoice (cascade), position smallint, kind varchar(18), description jsonb, periodStart, periodEnd, quantity int, unitAmountCents bigint, amountCents bigint, prorationRemainingDays int null, prorationPeriodDays int null, couponId null, priceVersionId → priceVersion null; check (kind not in ('RECURRING','VOLUME_DISCOUNT','PRORATION_CREDIT','PRORATION_DEBIT','SEAT_PRORATION') or priceVersionId is not null)
invoiceTax:         invoiceId → invoice (cascade), rateBasisPoints int, taxableCents bigint, taxCents bigint; pk (invoiceId, rateBasisPoints)
creditNote:         id uuid pk, number varchar(20) unique, invoiceId → invoice, reason varchar(18) (REFUND | ERROR | VOID_AFTER_FISCAL), amountCents bigint, currency char(3), createdBy, createdAt
customerBalance:    organizationId, currency char(3), balanceCents bigint; pk (organizationId, currency)
customerBalanceEntry: id uuid pk, organizationId, currency char(3), amountCents bigint, sourceType varchar(14), sourceId uuid, createdAt
paymentAttempt:     id uuid pk, invoiceId → invoice, gatewayId varchar(14), attemptNumber smallint, idempotencyKey varchar(80) unique, providerPaymentRef varchar(100) null, amountCents bigint, currency char(3), status varchar(9) (PENDING | APPROVED | REJECTED | REFUNDED), failureCode varchar(40) null, feeCents bigint null, withholdingCents bigint null, netCents bigint null, scheduledFor, attemptedAt null, settledAt null
manualPayment:      id uuid pk, invoiceId → invoice, bankReference varchar(60) unique, amountCents bigint, withholdingCents bigint default 0, withholdingType varchar(20) null, withholdingCertificateBlobKey varchar(200) null, currency char(3), receivedOn date, registeredBy, registeredAt
refund:             id uuid pk, paymentAttemptId → paymentAttempt, creditNoteId → creditNote null, amountCents bigint, idempotencyKey varchar(80) unique, providerRefundRef varchar(100) null, status varchar(9)
paymentEvent:       provider varchar(14), providerEventId varchar(100), type varchar(30), occurredAt, payload jsonb, receivedAt, appliedAt null, skipReason varchar(20) null; pk (provider, providerEventId)
fiscalDocument:     id uuid pk, sourceType varchar(14) (INVOICE | CREDIT_NOTE | PADDLE_PAYOUT), sourceId uuid, documentType varchar(4) (A | B | C | E | NC_A | NC_B | NC_C | NC_E), arcaTypeCode smallint, pointOfSale int, number bigint null, status varchar(10), cae char(14) null, caeDueDate date null, issuedOn date, receiverDocType smallint, receiverDocNumber varchar(20), receiverIvaConditionId smallint null, currency char(3), exchangeRate numeric(12,6) null, amountsSnapshot jsonb, associatedFiscalDocumentId null, attempts int, nextAttemptAt null, lastError jsonb null, authorizedAt null, blobKey null; unique (sourceType, sourceId); unique (pointOfSale, documentType, number)
fiscalSequence:     pointOfSale int, documentType varchar(4), lastAuthorizedNumber bigint; pk (pointOfSale, documentType)
arcaAccessTicket:   service varchar(10) pk (wsfe | wsfex), token text cifrado, sign text cifrado, expiresAt
paddlePayout:       id uuid pk, paddlePayoutId varchar(60) unique, amountCents bigint, currency char(3), paidOn date, fiscalDocumentId → fiscalDocument null
reconciliationRun:  id uuid pk, gatewayId varchar(14), rangeFrom, rangeTo, startedAt, finishedAt null
reconciliationDiscrepancy: id uuid pk, runId → reconciliationRun, kind varchar(16) (MISSING_LOCAL | MISSING_PROVIDER | AMOUNT_MISMATCH | STATUS_MISMATCH), providerPaymentRef varchar(100), paymentAttemptId null, details jsonb, resolvedAt null; unique (gatewayId, kind, providerPaymentRef)
invoiceNumberSequence: year smallint pk, lastNumber int
prepaidSale:        id uuid pk, organizationId → organization, isPilot boolean, line varchar(10), seats int, currency char(3) ('ARS'), priceVersionId → priceVersion, couponId → coupon null, discountId → discount null, waveId → presaleWave, lines jsonb, totalCents bigint, quoteValidUntil timestamptz, quoteSentAt null, quoteSentChannel varchar(10) null, paymentMethod varchar(14) null (MP_LINK | BANK_TRANSFER), paymentReference varchar(60) null unique, paidOn date null, netAmountCents bigint null, withholdingCents bigint default 0, withholdingType varchar(20) null, withholdingCertificateBlobKey varchar(200) null, pointOfSale int null, fiscalDocumentType varchar(4) null (C), fiscalNumber bigint null, cae char(14) null, caeDueDate date null, blobKey varchar(200) null, coverageMonths smallint default 12, coverageStartDeadline date null, coverageStartsAt timestamptz null, coverageEndsAt timestamptz null, status varchar(9) (QUOTED | PAID | INVOICED | IMPORTED | REFUNDED), importedSubscriptionId → subscription null, refundedAt null, refundCreditNoteNumber varchar(20) null, createdBy, createdAt
                    unique (pointOfSale, fiscalDocumentType, fiscalNumber); check (isPilot = (coverageStartDeadline is not null)); trigger: rechaza UPDATE de coverageStartDeadline
presaleWave:        id uuid pk, number smallint unique, opensAt timestamptz, closesAt timestamptz, nonPilotSalesCap int default 20, forecastBenefitEndDate date, coverageStartDeadline date, status varchar(6) (OPEN | CLOSED), openedBy, openReason varchar(1000), closedAt null; unique parcial where status = 'OPEN'
presaleFiscalCap:   id uuid pk, amountCents bigint, validFrom date, reason varchar(1000), createdBy, createdAt; trigger append-only
fiscalTurnoverEntry: id uuid pk, month char(7), amountCents bigint, source varchar(60), recordedBy, recordedAt; unique (month, source)
presaleCoverageExtension: id uuid pk, prepaidSaleId → prepaidSale, targetType varchar(12) (GRANT | SUBSCRIPTION), targetId uuid, previousEndsAt, newEndsAt, reason varchar(19) (CHECKOUT_PENDING | CHECKOUT_OPENED | PRICE_NOTICE_WINDOW), createdAt; unique (prepaidSaleId, reason, previousEndsAt)
shadowSample:       id uuid pk, invoiceId → invoice, expectedTotalCents bigint, actualTotalCents bigint, matches boolean, notes varchar(1000) null, recordedBy, recordedAt
```

- `promoCode` desaparece: lo reemplazan `coupon`, `couponCode` y `discount`.
- `planPrice` desaparece: lo reemplazan `price`, `priceVersion`, `priceVersionStatusChange` y `priceAdjustmentRule` (D-025). El seed crea cada `price` con una versión `EFFECTIVE` de origen `INITIAL` y su fila de historial `PUBLISH_FOR_TODAY` con actor proceso `Seed`.
- `subscription.organizationId` deja de ser `unique` (impedía volver a comprar, F8-49): lo reemplaza el índice único parcial sobre los estados vivos.
- Todos los `bigint` se mapean en Drizzle con `mode: 'bigint'`.
- **Preventa** (D53, D54, D62, D63, D65, D72): `prepaidSale`, `presaleWave`, `presaleFiscalCap`, `fiscalTurnoverEntry` y `presaleCoverageExtension` van en el esquema de `billing` (K2 y K3). `shadowSample` va en el esquema común de los cuatro entornos y queda vacía en producción (D76). `organizationGrant` (Fase 8.1) suma `source = PREPAID`, `gridVersionId → planGridVersion null` y `endedReason varchar(8) null` (`EXPIRED` \| `REVOKED` \| `REPLACED`, H6-04); un grant `PREPAID` siempre tiene `endsAt`. `checkoutOpenedAt` lo registra `checkout:open-ars`, y D-LA `launch:open`, entre los hitos de la Fase 8.2.
- Las tablas de precios van en el esquema del módulo `pricing` (D39). `organization += accountKind varchar(8) (CUSTOMER | INTERNAL) default 'CUSTOMER'` (D52) y la lista de espera (`purchaseWaitlistEntry`, con país y moneda, D47) son de las fases que las definen; esta fase las lee.

El seed inicial carga los planes, los precios (filas mensuales y anuales por moneda), las reglas `QUARTERLY` de IPC en `DRY_RUN` sobre los 4 precios ARS (D59), un `sellerFiscalProfile` `MONOTRIBUTO` con los puntos de venta de homologación y la matriz de features (montos de ejemplo hasta el lanzamiento, P-14).

### Endpoints

| Método | Ruta | Use case |
|---|---|---|
| POST | `/api/billing/quote` | `QuoteCheckout` |
| POST | `/api/billing/checkout` | `StartCheckout` → crea la suscripción `INCOMPLETE` y devuelve URL o datos del proveedor |
| GET | `/api/billing/checkout/:checkoutId` | `GetCheckout` (410 `CHECKOUT_EXPIRED` si venció) |
| POST | `/api/billing/webhooks/:provider` | `ReceivePaymentWebhook` (`mercadopago`, `mobbex`, `paddle`; firma + outbox, 200 inmediato) |
| GET | `/api/billing/subscription` · PATCH `/auto-renew` · POST `/refund` | `GetSubscription`, `SetAutoRenew`, `RequestRefund` |
| PUT | `/api/billing/seats` | `AssignSeats` |
| POST | `/api/billing/seats/preview` · POST `/api/billing/seats/change` | `PreviewSeatChange`, `ChangeSeats` (compra prorrateada o reducción programada) |
| POST | `/api/billing/plan-change/preview` · POST `/api/billing/plan-change` | `PreviewPlanChange`, `ChangePlan` (P-23, con `prorationDate`) |
| POST | `/api/billing/invoices/bank-transfer` | `RequestBankTransferInvoice` (P-26) |
| GET | `/api/billing/invoices` · GET `/:id` · GET `/:id/pdf` · GET `/:id/fiscal-document/pdf` | `ListInvoices`, `GetInvoice`, `DownloadInvoicePdf`, `DownloadFiscalDocumentPdf` |
| GET · PUT | `/api/billing/profile` | `GetBillingProfile`, `UpdateBillingProfile` (afecta solo facturas futuras) |
| POST | `/api/public/sales-leads` | `CreateSalesLead` ("Hablar con ventas") |
| POST | `/api/admin/billing/invoices/:id/payments` | `RegisterBankTransferPayment` (solo `PLATFORM_ADMIN`) |
| POST | `/api/admin/billing/invoices/:id/void` · POST `/credit-notes` | `VoidInvoice`, `IssueCreditNote` (solo `PLATFORM_ADMIN`) |
| GET | `/api/admin/billing/fiscal-documents?status=` · POST `/:id/retry` | `ListFiscalDocuments`, `RetryFiscalDocument` (con corrección de receptor auditada; solo `PLATFORM_ADMIN`) |
| GET | `/api/admin/billing/reconciliation?runId=` · POST `/discrepancies/:id/resolve` | `GetReconciliation`, `ResolveDiscrepancy` (solo `PLATFORM_ADMIN`) |
| CRUD | `/api/admin/billing/coupons` · `/api/admin/billing/coupon-codes` · POST `/api/admin/billing/subscriptions/:id/discounts` | `ManageCoupons`, `ApplyDiscount` (solo `PLATFORM_ADMIN`) |
| GET · POST | `/api/admin/billing/seller-fiscal-profiles` | `ListSellerFiscalProfiles`, `ScheduleSellerFiscalProfile` (vigencia futura; solo `PLATFORM_ADMIN`) |
| GET | `/api/admin/billing/prices` · `/:priceId/versions` · `/pending` | `ListPrices`, `ListPriceVersionHistory` (versiones + historial de estados), `ListOpenPriceProposals` |
| POST | `/api/admin/billing/prices/:priceId/impact` | `GetPriceChangeImpact` (monto, descuento y `effectiveFrom` propuestos) |
| POST | `/api/admin/billing/prices/:priceId/versions` · `/versions/:id/approve` · `/reject` · `/withdraw` · `/cancel` | `ProposePriceChange` (o publica en `SINGLE_STEP`), `ApprovePriceChange`, `RejectPriceChange`, `WithdrawPriceProposal`, `CancelScheduledPriceVersion` |
| GET · PUT | `/api/admin/billing/prices/:priceId/adjustment-rule` · POST `/api/admin/billing/price-index-values` | `GetPriceAdjustmentRule`, `UpsertPriceAdjustmentRule`, `RecordPriceIndexValue` (carga manual del IPC) |

Los comandos de la preventa (`presale:*`, `fiscal-turnover:record`, `price:publish`, `checkout:open-ars`) son de la CLI de operación de la Fase 8.2 y no tienen endpoint HTTP: ver [[#Preventa y migración al motor]].

Las rutas `/api/admin/billing/*` responden 404 a quien no es `PLATFORM_ADMIN` (mismo criterio que F8-41).

El catálogo público y los entitlements vigentes los sirve la Fase 8.1 (`GET /api/public/plans` y `GET /api/entitlements`); esta fase no los duplica.

Los guards `@RequiresFeature(...)` se agregan a los endpoints existentes: exportar (Fase 7), vistas de resultados históricos (Fase 7), moderación de Q&A (Fase 6), diseño (Fase 2) y rol editar (Fase 9).

## Frontend

- **`(marketing)/planes`**: SSR + JSON-LD `Product`/`Offer` para SEO, `PlanCards`, `ComparisonTable` (tooltips) y FAQ.
- **`(app)`**:
  - `useEntitlement(featureKey)` + `<PaidFeatureBadge>` (estrella) + `<UpgradeDialog>`;
  - `LockedResults` (desenfoque + CTA);
  - `CheckoutPage` con el resumen en vivo vía `QuoteCheckout` y debounce;
  - `BillingSettings` con `InvoiceList` (factura comercial, comprobante fiscal y notas de crédito), `BuySeatsDialog` (vista previa del prorrateo) y saldo a favor;
  - `BillingProfileForm` (condición frente al IVA y documento, validados con el mismo zod del backend);
  - `CancelRenewalFlow` (dos pasos, con la lista de lo que se pierde).
- **`(admin)/billing`**: comprobantes `PENDING`/`REJECTED` con reintento, conciliación, registro de transferencias, cupones y perfil fiscal de Tribu.
- **`(marketing)/preventa`** (P-83): página sin indexar que se comparte por link. Muestra qué incluye Completo hoy (la grilla vigente, P-70), el precio anual por licencia con y sin impuestos nacionales (D48), las condiciones (cobertura, precio fundador, qué pasa al renovar, ajuste por IPC en la renovación, arrepentimiento y reembolso) y el formulario "Quiero sumarme" (organización, CUIT o DNI, condición frente al IVA, línea, licencias, email), que manda un email al buzón de operación. Fuera de una ola: "Preventa cerrada; la próxima abre el {fecha}", con el formulario como lista de interés.
- **"Configuración → Plan" con preventa**: "Completo pago hasta {fecha}" (no piloto); "Tu año pago empieza cuando termine tu acceso de piloto" (piloto); el botón "Arrepentimiento o baja"; y, desde la fecha límite y mientras la cobertura no empiece, "Tu año pago todavía no empezó. Puedes pedir el reembolso completo" (P-98).
- La interfaz no oculta las funciones pagas: las muestra con la estrella. Así el usuario descubre qué existe.
- **Pantallas en detalle** ([[#Pantallas en detalle]]): `PlanCard`, `WaitlistDialog`, `UpsellContent`, `PlanBanner` (con el chip del plan de la barra superior) y `NumberInput` con `steppers`.

## Observabilidad

- **Logs INFO**: `checkout.started`, `payment.event.received` (proveedor, tipo, id, **sin datos de tarjeta**), `payment.attempt` (factura, intento, pasarela, resultado), `subscription.transition` (de → a), `invoice.finalized` (número, total, `chargeKey`), `credit_note.issued`, `fiscal.document.authorized` (tipo, punto de venta, número; **sin** CAE completo en el log), `reconciliation.finished` y `entitlement.denied` (feature y plan).
- **Logs WARN**: webhook con firma inválida, evento de pago sin suscripción asociada, evento descartado por `STALE`, `payment.duplicate_refunded`, `fiscal.document.retry` (ARCA no responde) y `reconciliation.discrepancy`.
- **Logs ERROR**: `fiscal.document.rejected` (código y mensaje de ARCA) y violación de un invariante del `BillingInvariantChecker` en un entorno no productivo.
- **Métricas**:
  - `tribu.billing.checkouts` (iniciados vs. completados, conversión; `INCOMPLETE_EXPIRED` por motivo);
  - `tribu.billing.webhook.latency` (por pasarela);
  - `tribu.billing.payment_attempts` (counter por pasarela, resultado y número de intento) y `tribu.billing.dunning.recovered` (por día de recuperación 1, 3, 5, 7);
  - `tribu.billing.invoices` (counter por estado) y `tribu.billing.revenue` (por moneda, al pagar);
  - `tribu.billing.fiscal.pending_age` (gauge del `PENDING` más viejo), `tribu.billing.fiscal.rejected` y `tribu.billing.arca.latency` (por web service);
  - `tribu.billing.reconciliation.discrepancies` (counter por pasarela y tipo);
  - `tribu.entitlement.denied` (counter por feature; mide qué paywall empuja más upgrades);
  - `tribu.billing.price_versions` (counter por evento y origen), `tribu.billing.price_activation.failed` y `tribu.billing.price_change_notices` (counter por estado de entrega).
- **Precios**: logs INFO `price.version.transition` (precio, versión, de → a, actor) y `price.index.proposed` (factor y monto redondeado); WARN `price.proposal.expired` y `price.index.blocked`; alertas `billing.price_index.stale` y `billing.price_index.blocked`, y falla del job de activación.
- **Métricas comerciales** (MRR, conversión, suscripciones pagas) excluyen las cuentas `INTERNAL` y las muestran aparte (D52). Log INFO `price.index.dry_run` (regla, período, monto que propondría).
- **Alertas**: `billing.monotributo.cap` cuando lo facturado en los últimos 12 meses (comprobantes autorizados) cruza el umbral configurado del tope de la categoría de monotributo vigente (H-22); comprobante `PENDING` con más de 6 h; cualquier `REJECTED`; discrepancias de conciliación sin resolver por más de 2 días; ticket de WSAA que no se pudo renovar; certificado de ARCA que vence en menos de 30 días.
- **Preventa**: logs INFO `presale.quoted`, `presale.paid`, `presale.invoiced`, `presale.imported`, `presale.refunded` y `presale.coverage.extended` (venta, objeto, fin anterior y nuevo, motivo); alertas `billing.presale.fiscal_cap` (80 % del tope), `billing.presale.fiscal_cap_review` (toca revisar el tope) y `billing.presale.coverage_unextended` (actuó un resguardo de D72); métrica `tribu.billing.presale.gifted_days` (días de cobertura regalados y su valor proporcional).
- MRR, conversión, "suscripciones pagas" y D-PC **excluyen las facturas `PREPAID_IMPORT`** (D69, D-047), que se muestran aparte como "Preventa".

## Tests

- **Unitarios**:
  - `Money` con propiedades (fast-check, ≥ 1.000 casos, semilla fija): suma conmutativa y asociativa en la misma moneda, monedas distintas siempre error, `divideRounded` HALF_UP, sin `number`;
  - `Percentage`, `BillingPeriod` (ancla 29/30/31, bisiestos) y `ProrationFraction`;
  - `VolumeDiscountPricing` e `InvoiceComposer` con los ejemplos 1, 2 y 3 como casos literales y cada orden de cupones;
  - máquinas de estado de `Subscription`, `Invoice` y `FiscalDocument` con la tabla estado × evento completa;
  - `FiscalDocumentTypeResolver` (perfil × condición del receptor);
  - `EntitlementPolicy` por plan y feature, más la regla de sesión en vivo y la exclusión de `INCOMPLETE`;
  - `RefundEligibilityPolicy`, `CouponEligibilityPolicy` y `PlanChangePolicy`;
  - `PriceVersionStateMachine` (88 combinaciones), policies de precios, `RenewalPriceResolver` (tabla de casos de F8-124 a F8-126) y `PriceIndexAdjustmentCalculator` con propiedades (fast-check: un solo redondeo, múltiplo exacto del paso, nunca `number`).
- **Mutación**: Stryker sobre `billing/domain`, umbral ≥ 90 % en los VO y ≥ 80 % en el resto del dominio.
- **Contrato**: `paymentGatewayContract` (F8-112, F8-113), `billingEngineContract` (F8-115) e `invoiceIssuerContract` contra homologación de ARCA (F8-103). Fakes en cada PR; sandboxes y homologación en el job nocturno.
- **Integración** (Testcontainers con Postgres real):
  - harness temporal con `FakeClock` día por día (F8-81 a F8-88), con `BillingInvariantChecker` después de cada paso y corrida doble `TZ=America/Argentina/Buenos_Aires` / `TZ=UTC`;
  - concurrencia con promesas en paralelo: webhook × 3, renovación y cambio de plan simultáneos, dos pestañas pagando, 20 emisiones fiscales; también con la validación de aplicación desactivada para probar que el índice único es la última barrera;
  - webhooks por pasarela, conciliación, emisión fiscal con `FakeInvoiceIssuer` y fallas programadas;
  - 402 en las vistas limitadas para Free y la tabla de `/planes` contra la versión publicada de la grilla (Fase 8.1);
  - preventa con `FakeClock`: presupuesto, pago, factura manual, grant, importación, extensión con el checkout cerrado, apertura, activación de pilotos y primera renovación (F8-164 a F8-203), con el `BillingInvariantChecker` después de cada paso.
- **Arquitectura**: dependency-cruiser verifica que solo `InvoiceComposer` crea facturas y que `billing/domain` no importa adapters ni SDK de proveedores.
- **Registro de decisiones**: `decision-registry.spec` (F8-117, F8-118) en cada PR.
- **E2E**: Free intenta exportar, ve el paywall, hace checkout en sandbox de Mercado Pago (ARS) y de Paddle (USD), vuelve y exporta; descarga la factura y el comprobante.

## Verificación

- [ ] Un checkout completo en sandbox con Mercado Pago (en el modo que esté habilitado) y con Paddle; smoke manual con Mobbex (credenciales productivas, monto mínimo y reembolso inmediato).
- [ ] Desactivar la renovación y avanzar el reloj (FakeClock en el entorno de QA) hasta el fin de período.
- [ ] Forzar un rechazo de tarjeta en QA y avanzar el reloj por los días 1, 3, 5, 7 y 8: ver emails, banner, `PAST_DUE` y `EXPIRED`.
- [ ] Emitir en **homologación** de ARCA una factura C, una NC C y una factura E; abrir los PDF y verificar CAE, vencimiento y QR (escaneado contra el sitio de ARCA).
- [ ] Simular la caída de ARCA (credenciales inválidas en QA) y verificar que el cobro sigue, el comprobante queda `PENDING` y la alerta se dispara a las 6 h.
- [ ] Programar en QA el paso a responsable inscripto y verificar una factura A y una B al día siguiente.
- [ ] Correr la conciliación contra el sandbox y revisar la pantalla de discrepancias.
- [ ] Revisar que `docs/billing/decision-registry.md` exista y que el test de cobertura esté en el pipeline.
- [ ] Revisar que ningún log contenga datos de tarjeta, tokens del proveedor, certificado ni ticket de ARCA.
- [ ] Validar con el contador las marcas *(validar con el contador)* de esta spec antes de producción.
- [ ] En QA: proponer, aprobar, cancelar y dejar vencer versiones de precio; avanzar el reloj y ver el aviso de cambio de precio, la renovación antes y después de los 30 días y el historial en la consola.
- [ ] Cargar a mano un IPC en QA y ver la propuesta redondeada con su motivo y su impacto.
- [ ] Validar con un abogado el preaviso de aumentos y la cláusula de Términos (ver [[#Precios versionados (P-72 a P-75)]]).
- [ ] Ensayo trimestral en staging con dos trimestres simulados (`OffsetClock`): aviso, renovación ≥ 30 días, anual congelado, fundador proporcional, MRR = impacto previsto y una mensual dada de alta un mes antes del ajuste que no cambia de precio hasta cumplir 3 meses pagos (P-85).
- [ ] En producción, sin suscriptores: la regla calcula en `DRY_RUN` con el IPC real y se revisa `priceAdjustmentEvaluation` antes de publicar a mano.
- [ ] Salida de la sombra: 30 días seguidos de invariantes sin diferencias y 4 semanas seguidas sin diferencias en la muestra (`shadowSample`), con ventas de preventa importadas adentro (H6-08), y `count(invoice)` y `count(fiscalDocument)` de producción sin cambios por la sombra.
- [ ] En staging, con copias de las ventas reales: `presale:import --pending` dos veces; totales iguales a `InvoiceComposer` en modo cálculo (F8-181); `invoiceNumberSequence` y `fiscalSequence` sin cambios.
- [ ] Validar con el contador (C-15) y el abogado (A-18) el texto de las facturas manuales de piloto y no piloto antes de la ola 1, y con el contador (C-01) el tope fiscal inicial.
- [ ] En QA, con `checkoutOpenedAt` null, avanzar el reloj hasta el fin de una cobertura no piloto: ver la extensión y `billing.prepaid_coverage_extended`; con el job apagado, ver el resguardo de la renovación y su alerta.

## Decisiones tomadas (27-nov-2026)

Reemplazan las preguntas abiertas. Las referencias P-x apuntan al [[Indice]].

- **P-8 — Free, después de la sesión**:
  - de cada presentación se ve el detalle (Preguntas y Participantes) de las **3 sesiones más recientes**;
  - de las anteriores, solo el Resumen;
  - lo que se cuenta son sesiones terminadas; la sesión en curso nunca se limita.
- **P-9 — Pasarelas** (actualizada por P-30 y P-56): motor propio con Mercado Pago (segunda: Mobbex, post-MVP por P-100) y transferencia si el país de facturación es Argentina; **Paddle** en cualquier otro caso (Stripe no abre cuentas a empresas argentinas). Los elige `BillingEngineResolver` según `billingCountry`, que es una Strategy sobre el puerto `BillingEngine`; cada motor usa su `PaymentGateway`.
- **P-29 — Motor híbrido en TypeScript** con puertos `BillingEngine`, `PaymentGateway` e `InvoiceIssuer`.
- **P-30 — USD con Paddle** como *merchant of record*. Pendiente: confirmar con Paddle que le paga a un vendedor con base en Argentina.
- **P-49 — Condición fiscal**: arranca monotributo (C y E, precios finales) y después responsable inscripto (A, B y E) por configuración versionada (`sellerFiscalProfile`).
- **P-50 y P-56 — Cobro ARS**: Mercado Pago a 18 días; "Pagos automáticos" si lo aprueban, `PREAPPROVAL` mientras tanto; Mobbex como segunda pasarela, **post-MVP desde P-100**.
- **P-51 y P-52 — Comprobante**: integración directa con ARCA; se emite al cobrar (tarjeta) y al facturar (Net-30).
- **P-53 — Cálculo**: HALF_UP por línea, prorrateo por día en hora argentina, reintentos días 1, 3, 5 y 7.
- **P-54 — Registro de decisiones de cobro** en el repo con test de cobertura en CI.
- **P-55 — `INCOMPLETE` y prorrateo de licencias** en esta fase.
- **P-10 — Moneda**: ARS para Argentina y USD para el resto. Hay un `price` por plan, línea, moneda y período. Los precios en ARS se actualizan por versiones, con propuesta automática por IPC (P-74).
- **P-11 — Períodos**: mensual y anual. El anual tiene un descuento configurable (`annualDiscountPercent`, ~20 % por defecto) que la consola usa **solo para sugerir** el precio anual; lo que se guarda y se cobra es la versión del `price` anual propio (D-008).
- **P-72 a P-75 — Precios versionados**: ver [[#Precios versionados (P-72 a P-75)]] y D-025 a D-033.
- **P-66 — Precio fundador**: cupón `FOREVER` por organización (D-032). El checkout muestra el selector "Mensual / Anual (ahorras X)".
- **P-12 — Línea educativa**:
  - en el MVP arranca con **aprobación manual** de cada constancia; la habilitación automática por dominio educativo (tabla `educationDomain`: `.edu`, `.edu.ar` y una lista curada) es **post-MVP** (H3-11);
  - si no, sube una constancia (PDF/JPG, máximo 5 MB, a `BlobStorage`) y la aprueba o rechaza un administrador de la plataforma desde `/admin/education`;
  - mientras está pendiente, ve los precios de la línea Business y el aviso "Tu verificación está en revisión".
- **P-14 — Montos**: de ejemplo en el seed hasta el lanzamiento. Los reales se cargan desde el panel de la grilla (Fase 8.1) sin tocar código.

### Cambios que implican en esta fase

- **Schema**:
  - `price.interval varchar(5)` (`MONTH` o `YEAR`); se quita el supuesto de solo anual. *(Ya integrado en el schema de `0008_billing`; antes estaba en `planPrice`, reemplazada por D-025.)*
  - `subscription += interval varchar(5), billingCountry char(2)`. *(Ya integrado.)*
  - Tablas nuevas `educationDomain (domain pk)` y `educationVerification (id, userId, status PENDING/APPROVED/REJECTED, documentBlobKey, reviewedBy, reviewedAt, reason)`.
  - `account += platformRole varchar(12) null` (`PLATFORM_ADMIN`).
- **Endpoints**:
  - `POST /api/education/verification` (subir constancia) y `GET /api/education/verification`;
  - `GET /api/admin/education/verifications?status=PENDING` y `POST /api/admin/education/verifications/:id/approve|reject` (solo `PLATFORM_ADMIN`).
- **Checkout**:
  - `CheckoutRequest += interval: 'MONTH' | 'YEAR'`;
  - la moneda la decide el servidor según el país de facturación, nunca el cliente;
  - el texto de renovación usa el período elegido ("se renueva el 27/12/2026 por $ X" o "el 27/11/2027 por USD Y").
- **Reembolso (F8.6)**: en el plan mensual, el reembolso de 14 días se reemplaza por "cancelas cuando quieras y no se renueva"; en el anual se mantiene.

## Códigos de error nuevos

Para agregar al [[Plan de implementación - Tribu MVP#Registro central de `ErrorCode`]] (no se editó el plan). Mensajes en español latinoamericano neutro con tú (P-41).

| Código | HTTP | Mensaje (es) | Mensaje (en) | Detalle | Criterios |
|---|---|---|---|---|---|
| `PROMO_CODE_NOT_APPLICABLE` | 409 | Este código no aplica a esta compra | This code doesn't apply to this purchase | Con `reason`: `PLAN_NOT_ELIGIBLE`, `FIRST_PURCHASE_ONLY`, `MIN_AMOUNT`, `OTHER_ORGANIZATION`, `ALREADY_REDEEMED` | F8-71, F8-152 |
| `QUOTE_EXPIRED` | 409 | El total cambió. Revisa el nuevo monto antes de confirmar | The total changed. Review the new amount before confirming | Con la vista previa nueva (`quote`) | F8-76 |
| `CHECKOUT_IN_PROGRESS` | 409 | Ya hay un pago en curso. Espera unos segundos | A payment is already in progress. Wait a few seconds |  | F8-80 |
| `SEATS_IN_USE` | 409 | Primero libera las licencias asignadas | Unassign seats first | Con `assigned` y `requested` | F8-73 |
| `INVALID_INVOICE_TRANSITION` | 409 | Esa acción no corresponde al estado de la factura | That action isn't valid for this invoice's status | Con `status` y `action` | F8-63, F8-108 |
| `CREDIT_NOTE_EXCEEDS_INVOICE` | 409 | El monto supera lo que queda por acreditar en la factura | The amount exceeds what's left to credit on this invoice | Con `remaining` (`MoneyDto`) | F8-106 |
| `DUPLICATE_PAYMENT_REFERENCE` | 409 | Ese pago ya está registrado | That payment is already recorded | Con `bankReference` | F8-94 |
| `FISCAL_PROFILE_RETROACTIVE` | 409 | La vigencia tiene que ser una fecha futura | The effective date must be in the future |  | F8-110 |
| `CHECKOUT_EXPIRED` | 410 | Este pago venció. Empieza la compra de nuevo | This checkout expired. Start again |  | F8-77 |
| `INVALID_PRICE_VERSION_TRANSITION` | 409 | Esa acción no corresponde al estado de este precio | That action isn't valid for this price's status | Con `status` y `event` | F8-119 |
| `PRICE_PROPOSAL_ALREADY_OPEN` | 409 | Ya hay una propuesta pendiente para este precio | There's already a pending proposal for this price | Con `proposalId` | F8-120 |
| `PRICE_PROPOSAL_NOT_OPEN` | 409 | Esta propuesta ya no está pendiente | This proposal is no longer pending | Con `status` | F8-123 |
| `PRICE_RETROACTIVE` | 409 | La fecha de inicio tiene que ser hoy o una fecha futura | The start date must be today or later |  | F8-123 |
| `PRICE_VERSION_ALREADY_EFFECTIVE` | 409 | Este precio ya está vigente. Propone un cambio nuevo | This price is already in effect. Propose a new change |  | F8-122 |
| `PRICE_IMMUTABLE` | 409 | Una versión de precio no se edita. Propone un cambio nuevo | A price version can't be edited. Propose a new change | Reemplaza al de la Fase 8.2 con el mensaje nuevo | F8-131 |
| `PRICE_SELF_APPROVAL` | 403 | Otra persona tiene que aprobar este cambio de precio | Someone else must approve this price change |  | F8-133 |
| `PRICE_ADJUSTMENT_NOT_SUPPORTED` | 409 | La regla de ajuste por índice solo aplica a precios en pesos | Index adjustment rules only apply to ARS prices | Con `currency` | F8-129 |
| `PLAN_NOT_AVAILABLE` | 409 | Este plan no está disponible para comprar | This plan isn't available for purchase | Código que existe pero no se puede comprar (D74); ya en el registro | F8-139, F8-141 |
| `PRESALE_CLOSED` | 409 | La preventa está cerrada | The presale is closed | Con `nextWaveOpensAt` si existe; D65; solo CLI | F8-176, F8-177, F8-178 |
| `PRESALE_LIMIT_REACHED` | 409 | No quedan lugares de preventa en esta ola | No presale spots left in this wave | Solo CLI | F8-166 |
| `PRESALE_QUOTE_EXPIRED` | 409 | El presupuesto venció | The quote has expired | Solo CLI | F8-167, F8-176 |
| `PRESALE_PAYMENT_DUPLICATED` | 409 | Ese pago ya está registrado | That payment is already recorded | Solo CLI | F8-167 |
| `PRESALE_WRONG_POINT_OF_SALE` | 422 | Ese punto de venta no es el de la preventa | That isn't the presale point of sale | D53; solo CLI | F8-169 |
| `PRESALE_FISCAL_CAP_REACHED` | 409 | El presupuesto supera el tope fiscal de la preventa | The quote exceeds the presale fiscal cap | Con `available`; D62; solo CLI | F8-173 |
| `PRESALE_FISCAL_DATA_STALE` | 409 | Falta cargar lo facturado fuera de la preventa del mes anterior | Last month's non-presale turnover is missing | Con `lastEntryMonth`; D78; solo CLI. **Falta en el registro** | F8-174 |
| `PRESALE_FULL_REFUND_NOT_AVAILABLE` | 409 | El reembolso completo no corresponde para esta venta | A full refund isn't available for this sale | Con `coverageStartDeadline` y `coverageStartsAt`; P-94; solo CLI. **Nuevo** | F8-190, F8-193 |
| `PILOT_EXTENSION_PAST_COVERAGE_DEADLINE` | 409 | La extensión pasaría la fecha límite de la cobertura paga | The extension would pass the paid coverage deadline | Con `coverageStartDeadline`; D77; solo CLI. **Falta en el registro** | F8-191 |
| `INVOICE_REQUIRES_MANUAL_CREDIT_NOTE` | 422 | Esta factura solo admite nota de crédito manual | This invoice only accepts a manual credit note | Facturas `PREPAID_IMPORT`; D67 | F8-183 |
| `PRICE_LIST_FROZEN` | 409 | La lista de precios está congelada hasta que abra la compra | The price list is frozen until checkout opens | Con `frozenSince`; D71. **Nuevo** | F8-201 |
| `PAYMENT_PROVIDER_UNAVAILABLE` | 503 | No pudimos conectar con el medio de pago. Intenta de nuevo en unos minutos | We couldn't reach the payment provider. Try again in a few minutes | Con `Retry-After` | F8-80 |

## Visto en la referencia, sin decidir

Solo la parte de pantallas que ve el cliente. No se especifica hasta que Gabriel lo decida.

- **Contador de uso en la franja superior** (en la referencia, participantes del mes con barra de progreso y un "?" que explica el límite). **Decidido: P-145** — sin contador global; el límite de Gratis se avisa en Resultados ([[#Aviso del límite de Gratis en Resultados]]).
- **Badge de plan en cada sección de la configuración del workspace** con planes por encima de Completo (en la referencia, "Enterprise" con "Contactar ventas" en SSO, SCIM y dominios). **Decidido: P-144** — las funciones que no existen no se muestran; el badge solo nombra planes a la venta.
- **Encabezado de marketing con "Ir a la app"** en `/planes` para usuarios con sesión (depende de la Fase 10.1). **Decidido: P-146** — zona 0 de `/planes`.
- **Período por defecto de `/planes`**. **Decidido: P-147** — abre en Anual.
