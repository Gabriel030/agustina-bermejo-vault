---
proyecto: agustina-bermejo-app
tipo: índice de épica
estado: en curso (55 %, relevado el 14-nov-2026; ver Tablero de control)
---

# Épica 19 — Venta multi-instituto

Lo que hace falta para **vender** el sistema a otros institutos y operarlo. Surgió en la
revisión de arquitectura del 3 de octubre de 2026: el agente que analizó el plan desde
producto y operación concluyó que estas cosas pesan más para vender que cualquier
refactor. Se registra acá para que tenga lugar; **no tiene spec todavía**.

## Decisiones de Gabriel (3 de octubre de 2026)

1. **Infraestructura separada por instituto (opción A), sin excepciones.** Cada instituto
   tiene su app, su base y su dominio propio. Es lo más seguro. No hay multi-tenant
   compartido.
2. **Un solo código para todos.** A todos se les actualiza el código; no hay forks por
   instituto. Igual cada despliegue anota qué versión corre, para poder hacer rollout
   escalonado (primero uno, después el resto).
3. **Módulos como add-ons** (estilo CRM): Gabriel tiene un **perfil de administrador de
   plataforma** que, por instituto, activa o desactiva módulos (por ejemplo facturación,
   factura electrónica, analytics o RRHH). **Todo módulo opcional se construye asumiendo
   que puede estar apagado.**

## Arquitectura propuesta de módulos activables

| Pieza | Qué hace |
|---|---|
| **Catálogo de módulos** | Lista fija en el código de qué módulos son **núcleo** (siempre activos) y cuáles son **add-on**. Decidido por Gabriel (3 de octubre de 2026): **núcleo** = toda la gestión académica (identity, academicstructure, enrollment, attendance, evaluation, graduation, announcement, notification); **add-ons** = **facturación** (billing), **factura electrónica** (Épica 20, habilitación propia `fiscal-invoicing` que requiere billing activo: billing funciona sin ella) y **analytics** (Épica 15). A futuro: **control de horas** y **liquidación de sueldos** |
| **Habilitaciones por instituto** (`module_entitlement`) | Tabla en la base de **cada** instituto: qué add-ons tiene activos. Solo la puede cambiar el rol `PLATFORM_ADMIN`, que **no** se puede asignar desde la app del instituto (ni el director puede). La cuenta de Gabriel con ese rol se crea al aprovisionar el instituto |
| **Guardia en el backend** | `@RequiresModule("billing")` en los controllers del módulo: si está apagado, responde 404 como si no existiera. Los jobs del módulo verifican la habilitación antes de correr |
| **Puertos con modo apagado** | Donde un módulo núcleo consulta a un add-on (por ejemplo, graduation pregunta si hay deuda), el puerto tiene una implementación de "módulo apagado" (sin facturación = sin deuda). Los eventos que publica el núcleo no tienen quién los escuche si el add-on está apagado, y no pasa nada. **Esto solo es posible con la modularización de la Épica 18 Fase 3** |
| **Front** | Un endpoint `GET /me/modules` y el menú, las rutas y los bloques de pantallas de un add-on se esconden si no está activo. Va con el front por módulo (Fase 3, F1) |
| **Consola de plataforma** | **Decisión postergada por Gabriel (3 de octubre de 2026).** Opciones: (1) una pantalla dentro de cada instituto, visible solo para `PLATFORM_ADMIN`; (2) una consola central aparte que gestiona todos los institutos. Mientras tanto, la tabla `module_entitlement` y el rol `PLATFORM_ADMIN` son la base de las dos, así que se pueden construir sin decidir esto |
| **Datos** | Las tablas de todos los módulos existen en todos los institutos (Flyway corre todo). Activar un add-on más adelante es solo cambiar la habilitación. Desactivarlo no borra datos |

### "Modo apagado" a definir por cada add-on

| Add-on | Qué pasa en el resto del sistema si está apagado (aceptado por Gabriel, 3 de octubre de 2026) |
|---|---|
| billing | La inscripción no pide pago; el egreso no verifica deuda; no hay estado de cuenta ni suspensiones por mora; el alumno no ve "Pagos" |
| factura electrónica (`fiscal-invoicing`) | Billing emite solo sus facturas internas; no hay comprobantes fiscales ni CAE |
| analytics | No aparece el tablero analítico; nada más depende de él |
| control de horas, liquidación de sueldos | A definir cuando se diseñen; nacen como add-on |

## Temas que van en esta épica

1. **Imagen Docker del backend y del front.** En `develop` no hay ningún `Dockerfile`, y
   nunca hubo uno en la historia de git. `docker-compose.yml` solo levanta Postgres. Sin
   embargo, [[Épica 6 - Infraestructura, Docker y CI]] Fase 1 ("Dockerizar backend y
   frontend") figura como ✅ en el índice. **Hay que revisar esa discrepancia.**
2. **Aprovisionamiento** de un cliente nuevo: base, migraciones, usuario director inicial
   y configuración (pasarela, datos bancarios, políticas de cobranza).
3. **Backups con restore probado**, por cliente o globales según la decisión.
4. **Migraciones de Flyway en N bases**, si es una instalación por cliente.
5. **Configuración por instituto**, si es multi-tenant: hoy el token de Mercado Pago sale de
   una variable de entorno, aunque existe la entidad `PaymentGatewayConfig`.
6. **Operación:** Sentry y alertas ([[Épica 17 - Observabilidad]], fases 3 y 6), más
   [[Plan de implementación - Calidad transversal|Q7]] (métricas por use case).
7. **Escalado horizontal:** [[Plan de implementación - Calidad transversal|Q10]].
8. **Factura electrónica (AFIP):** decidido que se implementa. Va en su propia épica,
   [[Épica 20 - Factura electrónica AFIP]]. Si se vende por instituto, cada uno tiene su
   CUIT, su certificado y su punto de venta, así que es configuración por instituto.

## Specs

- [[Plan de implementación - Consola de features]] (28-oct-2026): consola de features y configuración por instituto, modo de facturación OFF/MIRROR/FULL, medios de pago por instituto, importación externa. Con preguntas abiertas para Gabriel.

## Decisiones de Gabriel (31-oct-2026)

- **Solo `PLATFORM_ADMIN` activa/desactiva módulos; el director no.** El rol `PLATFORM_ADMIN` no se asigna desde la app del instituto. El director sí configura dentro de un módulo ya habilitado (medios de pago, avisos de facturación); eso es configuración interna del módulo, no activación.
- Consecuencia para las notas de la carpeta: la sección del director deja de activar módulos en la [[Plan de implementación - Consola de features]] y en la [[Fase 19C-4 - Pantallas de la consola]]; la nota [[Auditoría del apagado de billing y plan de la consola (31-oct)]] queda superada en su parte del director.
- **Apagado de billing (31-oct):** las 8 preguntas de la auditoría quedaron respondidas; registro completo en [[Decisiones del apagado de billing (31-oct)]]. Los tres modos (`OFF`, `MIRROR`, `FULL`) entran ya, lo que sube el costo del apagado (MIRROR, ~275k). El webhook de Mercado Pago queda como excepción explícita al apagado.

Actualizado 31-oct-2026: solo PLATFORM_ADMIN activa módulos (decisión de Gabriel)


## Mockups pendientes de aprobación (2-nov)
- [[Plataforma · Primer Director]] (H11, requiere backend nuevo)
- [[Plataforma · Módulos]] (consola de modos de facturación, mockup en revisión 3-nov)


## Proceso de corte de facturación (3-nov)

Spec para poder encender facturación desde la consola: [[Spec funcional - Proceso de corte de facturación]] y [[Spec técnica - Proceso de corte de facturación]]. Borrador con 10 preguntas abiertas para Gabriel; paquetes CUT-0 a CUT-5.
