---
proyecto: agustina-bermejo-app
tipo: registro de decisiones
fecha: 2026-10-31
estado: decidido por Gabriel; aplicado en las notas de la épica (no en código)
---

# Decisiones del apagado de billing (31-oct-2026)

Respuestas de Gabriel a las 8 preguntas de la sección 5 de [[Auditoría del apagado de billing y plan de la consola (31-oct)]]. Índice de la épica: [[Épica 19 - Venta multi-instituto]]. Plan que las ejecuta: [[Plan de implementación - Consola de features]].

## Tabla de decisiones

| # | Tema | Decisión de Gabriel (31-oct-2026) | Recomendación de la auditoría | Consecuencias y dónde se aplica |
|---|---|---|---|---|
| 1 | Modos | Los **tres** modos ya: `OFF`, `MIRROR` y `FULL` | (a) solo `OFF`/`FULL`, `MIRROR` después | `MIRROR` arrastra la importación externa y las pantallas de espejo (19C-5, ~275k más). El formato del proveedor (C5d) sigue sin definirse y bloqueado. Ver [[Auditoría del apagado de billing y plan de la consola (31-oct)#5. Preguntas para Gabriel\|Q1]] |
| 2 | Cómo se aplica | Pantalla de Plataforma + base de datos; aplica al instante, con motivo y auditoría | Pantalla + base + guardia (coincide en lo principal); sugería además variable de entorno como cinturón | La variable de entorno no fue elegida: queda fuera salvo pedido posterior. Ver [[Auditoría del apagado de billing y plan de la consola (31-oct)#5. Preguntas para Gabriel\|Q2]] |
| 3 | Al prender luego | Se factura solo hacia adelante desde la fecha de activación; lo ya inscripto queda sin deuda | (a) solo hacia adelante | Sin backfill. El asistente de corte (19C-5c, ~100k) no entra en esta entrega. Ver [[Auditoría del apagado de billing y plan de la consola (31-oct)#5. Preguntas para Gabriel\|Q3]] |
| 4 | Cohortes | `ProgramCohort` pasa al lado académico (fuera de billing); en billing queda `ProgramYearBillingTemplate`. Un paquete dentro de la ola 3C | (a) mover cohortes | Desbloquea que el apagado no impida inscribirse a carreras. Ver [[Auditoría del apagado de billing y plan de la consola (31-oct)#5. Preguntas para Gabriel\|Q4]] |
| 5 | Director | NO prende ni apaga módulos; SÍ configura dentro del módulo habilitado. Se **mantienen** 19C-2 (medios de pago por instituto) y C4b (sección del director), construidos después del primer hito de apagado (después de la ola 5). Anulado solo el switch del director para activar módulos (C3c) | (a) diferir 19C-2 y C4b | Diverge de la recomendación. Ver [[Auditoría del apagado de billing y plan de la consola (31-oct)#5. Preguntas para Gabriel\|Q5]] y [[Fase 19C-2 - Medios de pago por instituto]], [[Fase 19C-4 - Pantallas de la consola]] |
| 6 | Webhook de Mercado Pago | Con billing apagado: responde 200 y guarda el evento. **Excepción explícita** a la garantía de apagado, acotada a persistir el evento | (c) preflight + (a) 404 | Diverge de la recomendación. Riesgo: billing sigue escribiendo datos con el módulo apagado. Documentado en R-G1 y declarado en T3 de la auditoría. Ver [[Auditoría del apagado de billing y plan de la consola (31-oct)#5. Preguntas para Gabriel\|Q6]] |
| 7 | Catálogo público y avisos | Con billing apagado se oculta todo: precios, CBU y avisos de cuotas/mora. Endpoint público `GET /public/modules` solo con flags | (a) ocultar todo | Coincide con la recomendación. Ver [[Auditoría del apagado de billing y plan de la consola (31-oct)#5. Preguntas para Gabriel\|Q7]] |
| 8 | Orden de olas | Arrancar ya las olas **1A y 1B**. Olas 2 y 3 esperan el cierre de los PRs de billing en vuelo. Olas 4A/4B pueden ir en paralelo | Igual | Ver [[Auditoría del apagado de billing y plan de la consola (31-oct)#5. Preguntas para Gabriel\|Q8]] y la sección 4 de la auditoría |

## Divergencias con la auditoría

- **Q1 (modos):** la auditoría recomendaba solo `OFF`/`FULL`. Gabriel pide los tres ya, lo que sube el costo del apagado.
- **Q5 (director):** la auditoría recomendaba diferir 19C-2 y C4b. Gabriel los mantiene en el plan, después del primer hito de apagado.
- **Q6 (webhook):** la auditoría recomendaba preflight + 404. Gabriel elige 200 + guardar evento. Es la única excepción explícita a la garantía de apagado.

## Riesgos aceptados

- Con billing apagado, el webhook de Mercado Pago sigue escribiendo (persiste el evento crudo). Los tests que garantizan cero escrituras de billing (T1 y T3 de la auditoría) tienen que declarar esta excepción en su allow-list. El webhook es un endpoint, así que T1 también la necesita; la auditoría la declaró en T3 y en R-G1.
- La excepción del webhook debe conciliarse con D-485 en [[Registro de decisiones de facturación]]. Ese registro no se edita desde esta carpeta.
- El costo de MIRROR depende del formato del proveedor, que sigue sin definirse (C5d bloqueado).

## Efectos en el plan

- Costo del apagado: la auditoría estimaba olas 1 a 5 en ~885k de plataforma. Con MIRROR (19C-5, ~275k) el total sube a ~1,16M (estimación ±30%). Marcado en [[Plan de implementación - Consola de features]].
- Orden: 1A y 1B ya. 2A, 2B, 3A y 3B después del cierre de los PRs de billing en vuelo. 4A y 4B en paralelo.
- Ola 3C incluye el movimiento de cohortes al lado académico.
- Después del primer hito de apagado (después de la ola 5): 19C-2 y C4b. C5d sigue BLOQUEADO hasta definir el formato del proveedor.

## Actualización 1-nov

Estado de las olas del apagado al 1-nov-2026 (PRs verificados con `gh`).

- **Ola 1C**: vista previa del apagado de billing y salida de FULL con confirmación, con token HMAC. PR #461, mergeado.
- **Ola 2A, controllers**: guarda de módulo `@RequiresModule` con `BillingMode` en los controllers de billing. Vive en `shared.module`. PR #463, mergeado.
- **Ola 2A, jobs y listeners**: 28 métodos en 25 clases con `minMode=FULL`, con la regla R-G2 estricta. PR #467, mergeado (2-nov-2026).
- **Ola 2A, webhook de Mercado Pago**: con billing en OFF o MIRROR responde 200 y solo guarda el evento crudo. Requiere migración V169 y el puerto `CurrentBillingModePort` en `shared.module`. PR #468, mergeado (2-nov-2026).
- **Corrección de 19C-2**: el webhook solo guarda el evento. No registra pago. Es la única excepción explícita a la garantía de apagado, según la sección "Riesgos aceptados".
- **Riesgo aceptado (decisión del 1-nov)**: los eventos recibidos con billing apagado no se reprocesan al encender. Es solo hacia adelante. Detalle en [[Deuda técnica y gaps de QA]], sección 58, punto 8.

Pendiente:

- Ola 3A: lecturas en MIRROR frente a escrituras en FULL.
- Pantalla de la consola de features (ver [[Plan de implementación - Consola de features]]).
