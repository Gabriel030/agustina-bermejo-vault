---
proyecto: tribu
tipo: índice de proyecto
estado: diseño (nada implementado)
---

# Tribu — índice del proyecto

Producto nuevo e independiente de agustina-bermejo-app: presentaciones interactivas en vivo con quizzes, votaciones, nube de palabras y preguntas de la audiencia. El público son docentes con sus alumnos y también empresas y eventos. El presentador proyecta, la audiencia entra desde el celular con un código de 8 dígitos sin registrarse y las respuestas se ven en vivo.

Nombre de trabajo: **Tribu**. Repo propio, a crear. Usa el mismo stack y las mismas convenciones que agustina-bermejo-app.

## Documentos

- [[Plan de implementación - Tribu MVP]]: índice maestro con fases, convenciones compartidas y diagramas.
- [[Arquitectura - Monolito modular hexagonal]]: módulos, puertos, entornos y reglas de tiempo.
- Plan maestro vigente: [[Plan maestro - Iteración 6]] (delta sobre [[Plan maestro - Iteración 5]] y [[Plan maestro - Iteración 4]]), con su [[Plan maestro - Revisión crítica iteración 6|revisión crítica]].
- Relevamiento de referencia (Mentimeter): la spec viva https://claude.ai/artifact/712f82a9f8DZZUwWAvz5HB y las notas crudas en `agustina-bermejo-app/docs/research/mentimeter/notes.md`, en la rama `claude/mentimeter-quiz-app-281e5f`.

## Decisiones de producto tomadas (26-nov-2026)

| # | Decisión | Motivo |
|---|---|---|
| P-1 | Producto aparte, con repo y vault propios | Ciclo de releases y modelo de cobro distintos a los del instituto |
| P-2 | Educación y empresas desde el inicio, con dos líneas de precio | Pedido explícito de Gabriel |
| P-3 | Tiempo real con WebSocket propio detrás de un puerto intercambiable | Sin costo por mensaje hoy; mañana se puede pasar a Ably o Pusher cambiando solo el adapter, sin tocar el dominio |
| P-4 | Free con participantes ilimitados y **resultados limitados después de la sesión** | Modelo actual de Mentimeter para cuentas nuevas: la sesión en vivo nunca se corta y se cobra por lo que queda después |
| P-5 | Identidad visual propia | No se copian assets, tipografías, textos ni marca de la referencia |
| P-6 | Stack TypeScript de punta a punta: Next.js (SEO + app) + NestJS + Socket.IO + Postgres/Drizzle + Redis + pg-boss + Better Auth, autoalojado (27-nov) | Un lenguaje con tipos compartidos entre front y back, builds rápidos y SEO real. Java descartado para este producto: más ceremonia por feature y builds lentos, sin lógica pesada que lo justifique |
| P-7 | Monolito modular hexagonal pragmático: un puerto por servicio externo, con suite de contrato, y adapter elegido por variable de entorno (27-nov) | Requisito de "plug and play" para escalar a servicios externos. Ver [[Arquitectura - Monolito modular hexagonal]] |
| P-8 | Free ve el detalle de las **últimas 3 sesiones por presentación**; de las anteriores, solo el resumen (27-nov) | Fácil de entender y empuja el upgrade a quien usa mucho |
| P-9 | Cobro con **Stripe (exterior) + Mercado Pago (Argentina)**, ambos detrás de `PaymentGateway` (27-nov) | Pesos, cuotas y débito en Argentina; USD en el resto |
| P-10 | Precios en **ARS para Argentina y USD para el resto**, cargados por tabla (27-nov) | Actualizar precios o tipo de cambio es un cambio de datos, no de código |
| P-11 | Facturación **mensual y anual** (anual con ~20 % de descuento) (27-nov) | El mensual baja la barrera de entrada, sobre todo para docentes en Argentina |
| P-12 | Línea educativa: **automática con email institucional** o con constancia aprobada a mano (27-nov) | Equilibrio entre fricción y abuso |
| P-13 | Datos de participantes anónimos: **se guardan mientras exista la presentación**; el nickname se anonimiza a los 12 meses (27-nov) | El historial sigue sirviendo y no se guardan datos personales para siempre |
| P-14 | Montos: **de ejemplo hasta el lanzamiento**, cargados por tabla (27-nov) | Los reales se definen antes de lanzar, sin tocar código |
| P-15 | Fase 1: una sola sesión abierta por presentación; el contador cuenta unidos; renovar el código invalida el anterior al instante; contraseña de 8+ caracteres que no esté entre las comunes (27-nov) | Reglas confirmadas para escribir los criterios de aceptación |
| P-16 | Grilla de planes editable y versionada; promociones y beneficios temporales. Gana el más generoso, salvo las restricciones; los clientes que pagaron conservan lo contratado hasta renovar; al terminar una promoción, lo creado queda en solo lectura (27-nov) | Poder dar más a los planes bajos por un tiempo para impulsar ventas, sin tocar código ni perjudicar a quien ya pagó. Ver [[Spec - Grilla de planes, promociones y beneficios]] |
| P-17 | Reglas fijadas al escribir los criterios: ranking después de cada pregunta del quiz; si el moderador externo está caído, lo enviado se acepta y queda pendiente de revisión; no se vota la respuesta propia; al quitar un miembro del workspace, sus presentaciones pasan al Admin que lo quitó (27-nov) | Sale de F4-04, F5-31, F5-22 y F9-46 |
| P-18 | Diseño fluido y moderno como el de la referencia, con tokens de motion medidos (duraciones y curvas) y una biblioteca única de componentes en `packages/ui`; las pantallas no definen estilos ni animaciones propias (lint) (27-nov) | Que el mismo componente se comporte igual en todas las pantallas y que la sensación sea verificable con números |
| P-19 | Vencimiento del código configurable: 1, 2 (defecto), 7 o 30 días + "Extender"; el link o QR (`voteKey`) no vence (27-nov) | Eventos de varios días sin perder a quienes entran por link |
| P-20 | Se permiten presentaciones sin slides (estado vacío "¿Qué querés crear?"); Presentar deshabilitado sin slides (27-nov) | Igual que la referencia |
| P-21 | Colaboradores: Free 3, Básico 10, Pro ∞; cuentan ACTIVE + PENDING sin el dueño (27-nov) | Límite claro y verificable |
| P-22 | Descarga PNG por pregunta, paga desde Básico (`results.export.image`) (27-nov) | Incentivo de upgrade |
| P-23 | Subir de plan es inmediato y prorrateado; bajar aplica al renovar (27-nov) | Estándar del mercado |
| P-24 | Workspace privado por defecto; "Compartir con el workspace" con un rol (27-nov) | Privacidad entre docentes o equipos |
| P-25 | Nube: con el campo vacío, Enviar deshabilitado, sin modal (27-nov) | Menos fricción |
| P-26 | Entran al MVP: login con Microsoft, link personalizado `/v/{slug}`, slide Instrucciones y transferencia Net-30 (27-nov) | Pedidos de instituciones y empresas |
| P-27 | Defaults de la referencia: nube Ilimitadas, abierta con varias respuestas, solo 👍, Q&A solo en slides de Q&A, filtro de lenguaje por presentación (27-nov) | Sin decisión propia que tomar |
| P-28 | Motion: press opacity 0,6; `FadeInText` 450–600 ms (27-nov) | Medido en la referencia |
| P-29 | Facturación en **TypeScript con motor híbrido**: motor propio mínimo para ARS (Mercado Pago + transferencia Net-30), puertos `BillingEngine`, `PaymentGateway` e `InvoiceIssuer` (comprobante de ARCA aparte) (27-nov) | Las fallas del otro proyecto fueron de modelo, no de lenguaje. Ver [[Investigación - Motor de facturación]] |
| P-30 | **USD con Paddle** como vendedor legal; reemplaza a Stripe en P-9 porque Stripe no abre cuentas a empresas argentinas (27-nov). Falta confirmar que Paddle le paga a un vendedor con base en Argentina | Resuelve impuestos y facturas del exterior |
| P-31 | Evaluaciones: el MVP incluye **en vivo y a ritmo propio con fecha límite** (27-nov) | Diferencial: la referencia no lo tiene. Ver [[Investigación - Evaluaciones]] |
| P-32 | Evaluaciones: el alumno se identifica con **cuenta propia** (email, Google o Microsoft) (27-nov) | Identidad fuerte para poner nota |
| P-33 | Idioma: el perfil arranca en **"Automático (idioma del navegador)"**; si la persona elige un idioma a mano, gana el perfil. Sin login: cookie del selector > navegador > `es`. Emails y jobs: idioma del perfil o, en Automático, el último detectado (27-nov) | Lo normal del mercado (Slack, Notion, Canva): la elección explícita gana a la inferida |
| P-34 | Evaluaciones: nota = % de correctas en **escala 1–10 configurable** con umbral de aprobación (por defecto 6); **la velocidad nunca cuenta** para la nota, solo para el ranking en vivo (27-nov) | Así lo hacen la referencia y todos los competidores |
| P-35 | Varias correctas: **configurable por pregunta**, por defecto **todo o nada** (exactamente las correctas); alternativa proporcional con resta por incorrecta, sin bajar de 0. Resuelve la contradicción de la Fase 4 (27-nov) | Crédito parcial a elección del docente |
| P-36 | LTI 1.3 (Moodle primero) va en la **fase siguiente** a Evaluaciones, dentro de un **plan institucional**; el MVP exporta XLSX (27-nov) | Costo de certificación y soporte |
| P-37 | Retención de notas: **configurable por organización** (mínimo 2 años); en cuentas individuales, las evaluaciones quedan exceptuadas de P-13 y P-8, con aviso (27-nov) | Las notas son registros que hay que conservar |
| P-38 | Evaluaciones en **todos los planes** (Free con límite de alumnos); exportar notas desde Básico (27-nov) | Mismo criterio que P-22 |
| P-39 | Después de publicar notas, **el docente configura** qué ve el alumno: nota; nota + respuestas; nota + respuestas + correctas + explicación (27-nov) | Formativa vs sumativa |
| P-40 | **5 entrevistas a docentes** argentinos en paralelo a la spec; lo que surja la ajusta antes de implementar (27-nov) | No hay datos públicos de LatAm |
| P-41 | Idioma base: **español latinoamericano neutro con tú** (`es-419`), no rioplatense. Los textos de las specs escritos con voseo se pasan a tú al cargarlos en el catálogo (27-nov) | Mercado regional |
| P-42 | **pt-BR** se activa con el sitio de marketing (10.1) y el cobro (8); la estructura i18n existe desde la Fase 1 con `es` y `en` (27-nov) | Menos revisión mientras la UI cambia |
| P-43 | Idioma del participante: por defecto **el del presentador**, con opción "Automático"; el participante puede cambiarlo (27-nov) | Coherente con el contenido de las slides |
| P-44 | Sitio público: **`/` no redirige por idioma**; banner que ofrece `/en`. Las rutas de la app (`/join`, `/v/...`) sí siguen al navegador (27-nov) | SEO (hreflang) |
| P-45 | Traducciones: **git + IA + revisión en el PR**; Tolgee autoalojado cuando haya traductores externos (27-nov) | Cero infraestructura nueva |
| P-46 | pt-BR traducido por IA puede salir **sin revisión, marcado beta**; `en` siempre con revisión (27-nov) | Abrir Brasil sin bloquearse |
| P-47 | El perfil guarda **idioma y huso horario** (precargados del navegador) (27-nov) | Emails y exportaciones con la hora correcta |
| P-48 | Nombres de planes y features de la grilla: **campo localizado en la base** (`{ es, en, pt-BR }`) (27-nov) | La grilla se edita sin deploy |
| P-49 | Condición fiscal: **arranca como monotributo** (facturas C y E, precios finales sin IVA) y después pasa a **responsable inscripto** (A, B, E). El motor soporta las dos por configuración; cómo mostrar el IVA se decide al pasar a RI (27-nov) | Simplicidad al lanzar |
| P-50 | Cobro con el motor propio: **spike de 1–2 días en sandbox**; si se puede, tarjeta guardada con cobro disparado por el motor, si no, preapproval. Pasarela a elegir tras comparar alternativas a Mercado Pago (anexo de la investigación) (27-nov) | Gabriel pidió comparar comisiones |
| P-51 | Comprobante fiscal: **integración directa con los web services de ARCA** (WSAA + `wsfev1`/`wsfexv1`) detrás de `InvoiceIssuer` (27-nov) | Sin costo de terceros |
| P-52 | El comprobante se emite **al cobrar** (tarjeta) y **al facturar** (transferencia Net-30) (27-nov) | Evita anular comprobantes de cobros rechazados |
| P-53 | Redondeo **HALF_UP por línea** (total = suma de líneas); prorrateo **por día en hora argentina**; reintentos de cobro los **días 1, 3, 5 y 7** de la gracia (27-nov) | Explicable en la factura y fácil de probar |
| P-54 | **Registro de decisiones de cobro en el repo** con test de cobertura en CI desde la primera PR (27-nov) | Lección del otro proyecto |
| P-55 | Fase 8 suma ya el estado **`INCOMPLETE`** y el **prorrateo al agregar licencias** a mitad de período (27-nov) | Cambian la migración `0008_billing` |
| P-56 | Pasarela ARS: **Mercado Pago** con acreditación a **18 días** (≈4,10 % con IVA); pedir ya el acceso a "Pagos automáticos" y, hasta que lo aprueben, preapproval con monto actualizable. **Mobbex** como segunda pasarela detrás del mismo `PaymentGateway` (27-nov) | Comisión vs caja; Mobbex permite cobros de monto variable disparados por el motor. Ver anexo de [[Investigación - Motor de facturación]] |
| P-57 | i18n: números, montos y fechas siguen la **región del navegador** cuando el idioma coincide (un argentino ve "$ 1.234.567,50" y "23:00"), sujeto a un spike de medio día con next-intl; `participantLocale` **se fija al crear** la presentación; plantillas sin versión en tu idioma se muestran **al final con etiqueta**; una grilla sin `pt-BR` **publica con aviso** y cae a español (27-nov) | Validaciones de la spec [[Spec - Multilenguaje (i18n)]] |
| P-58 | Evaluaciones: nota **proporcional con piso** (7 de 10 → 7,0), 1 decimal HALF_UP al final; el alumno ve **solo la nota** por defecto; **Free 30 alumnos** por evaluación; retención de organización 5 años (2–10), al vencer **anonimiza y conserva la nota**. Las demás D12 de la spec quedan como propuestas hasta las entrevistas (P-40) (27-nov) | Validaciones de [[Spec - Evaluaciones]] |
| P-59 | Cobro: **un solo código de descuento por compra**; `INCOMPLETE` vence a las **24 h** (`INCOMPLETE_EXPIRED`); se pide **DNI o CUIT siempre**. Pendiente de validar con el contador: factura E a Paddle por cada liquidación, factura A a monotributistas al ser RI, total 0 sin comprobante (27-nov) | Validaciones de [[Spec - Planes, límites y cobro]] |
| P-60 | Facturación = **módulo `billing` aparte** dentro del monolito (límites verificados en CI, extraíble después); "como un reloj": un solo camino de emisión, idempotencia, `Clock` como puerto con tests de 24 meses, conciliación diaria y alertas (27-nov) | Pedido de Gabriel |
| P-61 | **Consola de administración en `admin.tribu.app`**: app aparte con login propio, 2FA obligatorio y cookies separadas. Gestiona suscripciones de clientes, la grilla y los planes (27-nov) | Aislar el back office de la app pública |
| P-62 | **Planes como datos**: se crean, dividen y fusionan desde la consola; cada plan se puede **prender o apagar para la venta** (quien ya lo tiene lo conserva); una feature puede no estar en **ningún** plan; todo retrocompatible por versión de grilla. Lanzamiento con **Gratis + Completo** (27-nov) | Conocer el mercado y dividir planes después |
| P-63 | **Notificaciones** en la app (campana), por **email** y por **push del navegador**, desde el lanzamiento (27-nov) | Pedido de Gabriel |
| P-64 | El plan maestro se itera: **propuesta + revisión crítica** por un agente + comentarios de Gabriel, en varias vueltas (27-nov) | Construir por valor pensando en lo que viene |
| P-65 | Antes del cobro, acceso a Completo por **prueba por cuenta** (N días desde el registro, extensible desde la consola), no por promo global con fecha (27-nov) | H-02 de la revisión crítica: que nadie quede en solo lectura el mismo día |
| P-66 | Pilotos: **precio fundador** al arrancar el cobro (27-nov) | Premiar y retener a los primeros |
| P-67 | El alumno **no es cliente**: cuenta para identificarse, sin workspace, sin plan y sin emails comerciales (27-nov) | H-09 |
| P-68 | Consola: **CLI auditada al inicio**; consola web completa **antes del lanzamiento abierto** (27-nov) | H-06: no sobrecargar los cimientos |
| P-69 | Al arrancar el cobro, las instituciones ya compran **varias licencias** y pagan por **transferencia Net-30** (27-nov) | H-10 |
| P-70 | Completo v1 incluye **solo lo ya construido**; lo nuevo se suma al salir (27-nov) | No prometer lo que no existe |
| P-71 | Educación: **terciario y universitario primero** (18+); secundaria después con acuerdo de datos con la institución (Ley 25.326) (27-nov) | Datos de menores |
| P-72 | Precios versionados con el modelo del otro proyecto: **`Price` (identidad: plan × línea × moneda × período) + `PriceVersion`** (monto, descuento por licencia, `effectiveFrom`, motivo) con máquina de estados PROPOSED → SCHEDULED/EFFECTIVE → SUPERSEDED (+ REJECTED, WITHDRAWN, EXPIRED, CANCELLED), una sola propuesta abierta por precio, auditoría de cambios de estado, **vista previa de impacto** (suscripciones alcanzadas, MRR por moneda) y cada línea de factura apunta a su `priceVersionId` (27-nov) | Probado en agustina-bermejo-app (`billing/pricing`, V94/V105) |
| P-73 | Un suscriptor existente paga el precio nuevo **en su primera renovación que caiga ≥ 30 días después del aviso automático**; un anual mantiene su precio todo el año (27-nov) | Previsibilidad para el cliente |
| P-74 | ARS con **regla de ajuste por índice** (IPC, mensual o trimestral): el sistema genera una `PriceVersion` PROPOSED redondeada a un número prolijo y un admin la aprueba; USD se ajusta a mano (27-nov) | Evitar cambios manuales constantes por inflación |
| P-75 | Aprobación de cambios de precio **por otra persona configurable**: al inicio, proponer y aprobar en un paso; cuando haya rol FINANCE, maker-checker (27-nov) | Staff de una persona al principio |
| P-76 | Precio en Argentina: **ARS para todos con ajuste trimestral por IPC** (P-74 pasa a trimestral), aviso 30 días antes con baja sin cargo, precio con y sin impuestos nacionales (Res. SIC 4/2025); referencia en USD solo informativa para instituciones; la conversión BNA oficial con tope queda en el modelo, apagada. USD real solo para el exterior (Paddle) (27-nov) | Normativa y práctica local (Tiendanube, Xubio, Colppy); evita al cliente la percepción del 30 % de cobrar en USD |
| P-77 | Prueba de Completo por cuenta: **7 días** (27-nov) | Decisión de Gabriel |
| P-78 | Net-30 para instituciones se habilita con un **beneficio por organización** desde la consola (27-nov) | Puntual, con vigencia y auditoría |
| P-79 | Antes del cobro, al terminar la prueba el botón de Completo es **"Avisarme cuando pueda comprar"** (lista de espera con email al arrancar el cobro) (27-nov) | Junta interesados |
| P-80 | El primer cobro (R5) sale **solo en pesos**; USD con Paddle en R5b, cuando Paddle confirme que paga a un vendedor argentino (27-nov) | No atar el cobro a un tercero incierto |
| P-81 | **MCP al final** (R7) (27-nov) | Foco antes de cobrar |
| P-82 | Precio fundador para **pilotos** (usuarios invitados en R1–R3, antes del lanzamiento abierto): **50 % mientras sigan suscriptos**, con 60 días de aviso antes del primer cobro; si se dan de baja y vuelven, lo pierden. Se implementa como cupón FOREVER por organización ("Precio fundador −50 %") (27-nov) | Retener y premiar a los primeros |
| P-83 | **Preventa anual prepaga** desde que funcionan editor y modo presentación (R2a): a pilotos e instituciones, con descuento, factura manual en un punto de venta aparte y link de pago; primer ingreso estimado S22–S26. El motor de cobro sigue su camino (27-nov) | H3-05/06: validar que pagan mucho antes de la semana 61 |
| P-84 | Precio fundador: solo pilotos que entren **antes del lanzamiento abierto (R4)**, **tope 50 organizaciones**; se promete **"50 % del precio vigente"** (no un monto fijo); la preventa es **opcional** para conservarlo; si la suscripción **vence por pagos rechazados, lo pierde en el acto**; en una institución piloto alcanza a **todas sus licencias**, incluidas las que sume (27-nov) | H3-01, H3-02 |
| P-85 | El **primer ajuste por IPC** le aplica a una suscripción recién **después de 3 meses pagos** (con su aviso de 30 días) (27-nov) | Que el primer cobro y un aumento no lleguen juntos |
| P-86 | Prueba de 7 días: **un solo aviso, un día antes**, más contador visible en la app (27-nov) | Evitar avisos redundantes |
| P-87 | El año de la **preventa de un piloto arranca cuando termina su acceso gratis** de piloto (27-nov) | No pierde los meses que igual tenía gratis |
| P-88 | Instituciones **no piloto** en la preventa: **20 % solo el primer año** (no ocupan lugar del tope de 50 fundadores) (27-nov) | Incentivo sin descuento permanente |
| P-89 | El código fundador de un piloto que **nunca compró vence 30 días después de su acceso gratis** y libera su lugar del tope (27-nov) | Cierra el beneficio |
| P-90 | La preventa tiene **tope por monto** (no solo por cantidad) para no superar la categoría de monotributo que defina el contador, con margen; se carga desde la consola (27-nov) | H4-01: la exclusión del monotributo es de pleno derecho |
| P-91 | Si la apertura del cobro automático se atrasa, el año prepago **no empieza hasta que abra**, con una **fecha límite cierta** en la factura; pasada esa fecha, **reembolso completo** a pedido. Precisa P-87 (27-nov) | H4-02, H4-06 |
| P-92 | Preventa en **dos olas**: primera desde jun-2027 con **fecha de cierre**, segunda en **feb–mar-2028** antes del lanzamiento abierto (27-nov) | H4-02 |
| P-93 | Se **mantiene P-68**: toda la consola web (incluida O3b) **antes del lanzamiento abierto**, aunque corra algunas semanas (27-nov) | H4-05 |
| P-94 | Año prepago de un piloto: **nunca empieza antes de abrir el cobro**; desde la fecha límite de la factura, y mientras no empiece, **reembolso completo a pedido**. Precisa P-91 (27-nov) | H5-02 |
| P-95 | La operación de la preventa la absorbe **Gabriel subiendo a 12–15 h por semana** durante las dos olas (27-nov) | H5-14 |
| P-96 | P1 y P2: **recortar ~5 puntos cada uno al etiquetar** (lo menos usado pasa a después de D-AC) y usar la holgura de R3b; D-LA se mantiene (27-nov) | H5-04 |
| P-97 | Los criterios de R0a los **estiman Gabriel y un agente antes del 1-ene-2027**; la célula los valida el 4 y 5-ene; S1 no se mueve (27-nov) | H5-06 |
| P-98 | Si llega la fecha límite de un piloto con preventa y su año no empezó, se le avisa **por email y en la app** que puede pedir el reembolso completo (27-nov) | Transparencia; evita reclamos (It. 6) |
| P-99 | Si R0a pasa de 100 puntos al estimarlo, el corte de respaldo va a **R4a** (no a R0b); ninguna fecha se mueve (27-nov) | H6-01 |
| P-100 | **Mobbex sale del MVP** (supera P-56); se reabre solo si Mercado Pago no aprueba "Pagos automáticos" (27-nov) | H6, P-56 |
| P-101 | Los recortes de P1 y P2 (P-96) se eligen con un **ranking de pedidos de pilotos, encuestas, entrevistas (P-40) y el relevamiento** de la referencia (27-nov) | H6 |
| P-102 | Unirse: pantalla de nombre y avatar con **"Saltar"** (anónimo); nombre obligatorio solo en el quiz (27-nov) | DP-01 del relevamiento detallado |
| P-103 | Código inexistente: el error **repite el código escrito**; botón deshabilitado con el campo vacío (27-nov) | DP-02 del relevamiento detallado |
| P-104 | "Crear cuenta" en `/join` **solo en el pie** (27-nov) | DP-03 del relevamiento detallado |
| P-105 | Se registra el **canal de unión** (`source`: código, QR, link, embebido) en el evento de producto (27-nov) | DP-04 del relevamiento detallado |
| P-106 | Si el presentador se va: **aviso suave** al participante ("tus respuestas igual se guardan"), que desaparece al volver (27-nov) | DP-05 del relevamiento detallado |
| P-107 | "Terminar" la presentación pide **confirmación** (27-nov) | DP-06 del relevamiento detallado |
| P-108 | Cuenta regresiva: **valores fijos + "Personalizado"** (−/+ de a 5 s, 5 a 600 s) (27-nov) | DP-07 del relevamiento detallado |
| P-109 | Vista del participante: **las dos, a elección** (ventana aparte o panel dentro), con posibilidad de **ampliar una u otra** (27-nov) | DP-08 del relevamiento detallado |
| P-110 | **Tres modos** de mostrar respuestas como la referencia (en vivo, al hacer clic, privadas), con "Aplicar a todas"; default "al hacer clic" (27-nov) | DP-09 del relevamiento detallado |
| P-111 | **Banner en el editor** al volver de presentar con resultados: "Ver resultados" y "Borrar resultados" (con confirmación) (27-nov) | DP-10 del relevamiento detallado |
| P-112 | Vista previa en **doble pantalla con respuestas de prueba** que no se guardan como resultados (27-nov) | DP-11 del relevamiento detallado |
| P-113 | Opción múltiple con "elegir varias": campo **"Máximo de selecciones"** (default sin límite) (27-nov) | DP-12 del relevamiento detallado |
| P-114 | Número fuera de rango: **se ajusta al salir del campo con texto de ayuda** visible; se resuelve en el componente del DS (27-nov) | DP-13 del relevamiento detallado |
| P-115 | **Historial global de deshacer/rehacer** (⌘Z / ⌘⇧Z) en el editor (27-nov) | DP-14 del relevamiento detallado |
| P-116 | **Límites de la referencia**: título 250, opción 150, imagen 15 MB, respuesta aceptada del quiz 150, respuesta del participante 200, tiempo del quiz hasta 300 s (27-nov) | DP-15 del relevamiento detallado |
| P-117 | Imágenes **como la referencia**: banco de fotos, ilustraciones y GIFs, GIF/AVIF/HEIC, 15 MB, recorte y 8 layouts (27-nov) | DP-16 del relevamiento detallado |
| P-118 | Editor en pantallas chicas: **igual que la referencia**, que nunca lo bloquea: tres layouts con cortes en 960 y 600 px (completo; compacto con slides en un panel desplegable; app móvil con lista de slides y edición por panel), con todas las acciones en cada uno (27-nov) | DP-17 del relevamiento detallado |
| P-119 | Ayuda: **"?" con modal de videos y categorías + diálogo de atajos**; centro de ayuda accesible (27-nov) | DP-18 del relevamiento detallado |
| P-120 | El número de "Resultados" cuenta **participantes** sumados de todas las sesiones (27-nov) | DP-19 del relevamiento detallado |
| P-121 | Accesibilidad en el editor: **avisos puntuales** (falta texto alternativo, color sin contraste) (27-nov) | DP-20 del relevamiento detallado |
| P-122 | Slide de Texto con **columnas y animar ítems de lista** (27-nov) | DP-21 del relevamiento detallado |
| P-123 | Opción múltiple común **puede marcar respuesta correcta**, sin puntaje, revelada al mostrar resultados (27-nov) | DP-22 del relevamiento detallado |
| P-124 | Quiz: **revelado automático** al terminar el tiempo (27-nov) | DP-23 del relevamiento detallado |
| P-125 | La animación del ranking **no se puede saltar** (27-nov) | DP-24 del relevamiento detallado |
| P-126 | Ranking del quiz: **top 10** en pantalla; celular con tu posición; podio de 3 (27-nov) | DP-25 del relevamiento detallado |
| P-127 | Música del quiz: **tres temas** a elegir (requiere licencia o composición propia, P-5) (27-nov) | DP-26 del relevamiento detallado |
| P-128 | Al terminar: **calificación de 5 estrellas y "Ver los resultados"** en el celular (27-nov) | DP-27 del relevamiento detallado |
| P-129 | Impacto del relevamiento + tanda 1 (1.250 → 1.729 criterios): **recalibrar el factor de puntos al 15-ene-2027** con la estimación real de R0a y decidir entonces; **en paralelo, buscar una segunda célula para el 1-mar-2027** (escenario C, mantiene todas las fechas). Ver [[Plan maestro - Impacto del relevamiento y tanda 1]] (27-nov) | Escenarios A/B/C |
| P-130 | El sobrante de R0a (si pasa de 100 puntos) **se decide al estimarlo el 31-dic-2026**, junto con la recalibración; precisa P-99 porque R4a ya no tiene lugar (27-nov) | Impacto tanda 1 |
| P-131 | **R0a queda exento del tope de 100 puntos**: no se le hace corte de respaldo aunque lo pase. Si la estimación del 31-dic da más semanas que 5 + 1, el efecto en las fechas se evalúa en la recalibración del 15-ene-2027 (P-129). Reemplaza P-99 y P-130 (27-nov) | Gabriel: "que quede R0 con más de 100, no importa" |
| P-132 | Editor de nube y abierta sin respuestas: **datos de ejemplo atenuados** con etiqueta "Ejemplo" (reusa los de la tecla T) (27-nov) | DP-28 del relevamiento detallado |
| P-133 | Respuestas abiertas con **modo foco** (tarjeta agrandada, "N de M", ←/→, Esc) (27-nov) | DP-29 del relevamiento detallado |
| P-134 | Bajar "Respuestas por persona" con envíos: **sin diálogo**, con el texto "Las respuestas ya enviadas se conservan" (27-nov) | DP-30 del relevamiento detallado |
| P-135 | Escala o ranking con resultados: **se bloquea** cambiar el rango o borrar ítems, con tooltip (igual que R2.4) (27-nov) | DP-31 del relevamiento detallado |
| P-136 | El ranking arranca con **4 ítems** (27-nov) | DP-32 del relevamiento detallado |
| P-137 | En el ranking **hay que ordenar todos** los ítems (27-nov) | DP-33 del relevamiento detallado |
| P-138 | Cada participante ve los ítems del ranking en **orden aleatorio** (27-nov) | DP-34 del relevamiento detallado |
| P-139 | Escala en vivo **como la referencia**: línea hasta el promedio, curva de distribución y "N saltos" por afirmación (27-nov) | DP-35 del relevamiento detallado |
| P-140 | Moderación de Q&A **prendida por defecto en la línea educativa** para cuentas que la tengan en su plan (27-nov) | DP-36 del relevamiento detallado |
| P-141 | En la slide de Q&A la lista de preguntas se ve **directo** en el celular (27-nov) | DP-37 del relevamiento detallado |
| P-142 | En Resultados la nube se muestra como **ranking por niveles** (más popular, también destacadas, otras) con conteo; en vivo sigue la nube (27-nov) | DP-38 del relevamiento detallado |
| P-143 | El PDF se descarga **desde Resultados y desde el menú del editor** (mismo servicio) (27-nov) | DP-39 del relevamiento detallado |
| P-144 | Funciones Enterprise inexistentes **no se muestran**; "Seguridad" solo con lo que funciona (2FA, sesiones abiertas) (27-nov) | DP-40 del relevamiento detallado |
| P-145 | **Sin contador de uso** global; el límite de Gratis (3 sesiones) se avisa en Resultados (27-nov) | DP-41 del relevamiento detallado |
| P-146 | `/planes` con el **encabezado del sitio** y "Ir a la app" si hay sesión (27-nov) | DP-42 del relevamiento detallado |
| P-147 | `/planes` abre en **Anual** (27-nov) | DP-43 del relevamiento detallado |
| P-148 | Borrar resultados y compartir el resumen requieren **"Puede editar"** (27-nov) | DP-44 del relevamiento detallado |
| P-149 | La invitación trae por defecto el **mayor rol disponible** ("Puede editar" si el plan lo permite; si no, "Puede comentar") (27-nov) | DP-45 del relevamiento detallado |
| P-150 | Un miembro común ve la **lista de miembros en solo lectura** (27-nov) | DP-46 del relevamiento detallado |
| P-151 | **Link de invitación al workspace**, apagado por defecto, solo Admin, regenerable (27-nov) | DP-47 del relevamiento detallado |
| P-152 | Unión automática por **dominio de email: no en el MVP** (27-nov) | DP-48 del relevamiento detallado |
| P-153 | **Compartir un tema con el workspace**, en Completo; el tema por defecto, después (27-nov) | DP-49 del relevamiento detallado |
| P-154 | Eliminar va a la papelera **sin confirmación**, con aviso "Deshacer" (27-nov) | DP-50 del relevamiento detallado |
| P-155 | Biblioteca en **grilla ordenada por última edición**; anotarse dos veces en la lista de espera muestra el **mismo mensaje** (27-nov) | DP-51 del relevamiento detallado |
| P-156 | Home con **carrusel de recientes**; resultados nuevos después (27-nov) | DP-52 del relevamiento detallado |
| P-157 | Compartir carpetas: **no en el MVP** (27-nov) | DP-53 del relevamiento detallado |
| P-158 | Se permiten **carpetas con el mismo nombre** en el mismo nivel (27-nov) | DP-54 del relevamiento detallado |
| P-159 | Restaurar con carpeta borrada: vuelve a **Mis presentaciones** con aviso (27-nov) | DP-55 del relevamiento detallado |
| P-160 | **Eliminar definitivamente** desde la papelera antes de 30 días, con confirmación (27-nov) | DP-56 del relevamiento detallado |
| P-161 | Insertar slides de una plantilla en la presentación actual: **no en el MVP** (27-nov) | DP-57 del relevamiento detallado |
| P-162 | Apariencia de la app: **según el sistema** por defecto, con selector en Mi cuenta (27-nov) | DP-58 del relevamiento detallado |
| P-163 | Mi cuenta con **"Cerrar sesión en los demás dispositivos" y "Eliminar cuenta"** (27-nov) | DP-59 del relevamiento detallado |
| P-164 | Columna "Herramienta" en la biblioteca **cuando las evaluaciones** sean un tipo propio (27-nov) | DP-60 del relevamiento detallado |
| P-165 | Preferencias de notificaciones: **solo las categorías de la spec de Notificaciones** (27-nov) | DP-61 del relevamiento detallado |
| P-166 | Exportar la lista de miembros: **no en el MVP** (27-nov) | DP-62 del relevamiento detallado |
| P-167 | IA por MCP (`ai.mcp`, `ai.mcp.results`, `ai.mcp.calls_per_day`) en **Completo con límite diario configurable** (27-nov) | DP-63 del relevamiento detallado |
| P-168 | `billing.checkout_early_access` va a la Grilla como **feature en ningún plan**, solo por beneficio (27-nov) | DP-64 del relevamiento detallado |
| P-169 | Animaciones del sitio de marketing usan los **tokens `motion.*` existentes** más cercanos (27-nov) | DP-65 del relevamiento detallado |
| P-170 | **"Mi cuenta" mínima en la Fase 1** (nombre, email, contraseña); la Fase 10 la completa (27-nov) | DP-66 del relevamiento detallado |
| P-171 | **2FA de usuarios opcional**: cualquier usuario la activa desde "Mi cuenta" (Fase 10). Obligatoria solo para el staff (ya CD-5 de la Fase 8.2). El Admin de un workspace **Completo** puede exigirla a sus miembros desde Seguridad (Fase 9, feature `security.require_2fa`) (27-nov) | Pendiente 1 tras tanda 3 |
| P-172 | Método de 2FA del MVP: **TOTP + 10 códigos de recuperación** de un solo uso. Passkeys quedan después del MVP (27-nov) | Pendiente 1 tras tanda 3 |
| P-173 | Banco de imágenes del editor (`StockMediaProvider`): **Unsplash** para fotos y **GIPHY** para GIF, con la atribución y el aviso de descarga que exige cada API. Tenor no se usa (API en retiro) (27-nov) | Pendiente 2 tras tanda 3 |
| P-174 | Los 3 temas de música del quiz son **pistas CC0 o de dominio público**, servidas desde Tribu, con procedencia verificada y registrada en un archivo de licencias del repo (27-nov) | Pendiente 2 tras tanda 3 |
| P-175 | Se confirman los supuestos: el banner del editor borra solo los resultados de la **última sesión**; la calificación final se muestra **solo agregada** y cierra **1 h** después de la sesión; la slide de Texto admite **0 a 3 columnas**; no se agregan ítems a un ranking **con respuestas**; "Saltar" no aparece con "Pedir nombre" ni con cuenta exigida (27-nov) | Pendiente 3 tras tanda 3 |
| P-176 | **Deshacer/Rehacer visibles siempre** en la barra superior del editor, en los tres layouts y con cualquier puntero (resuelve P2.21). Acciones masivas de la biblioteca: `UndoToast` de 15 s o confirmación con el conteo (27-nov) | Pendiente 4 + revisión UX |
| P-177 | Se aplica **completa la revisión UX del DS** (altos, medios, bajos y fusiones). Renombres: `UpgradeModal`→`UpgradeDialog`, `HelpCenterModal`→`HelpCenterDialog` (sale de `packages/ui`), `QuantityStepper`→`NumberInput steppers`, `ResizableSheet`→`PersistentSheet`, `WordCloud`+`TieredWordList`→`WordResults`, `UpsellPanel`+`UpgradeModal`→`UpsellContent`, `RankedWordChip`→`TieredWordChip`, `ResultsLockBanner`→`ResultsLockNotice`, `ResultsModeSelector`→`ResultsModePicker`, `revealOnRowHover`→`revealOnHover`; primitiva nueva `OptionGroup` (27-nov) | Revisión ux-advisor del 27-nov |
| P-178 | Pestaña **Ilustraciones** del banco de imágenes: **set propio curado de fuentes CC0** (Open Peeps, Humaaans, Open Doodles u otras CC0 verificadas), ~150-300 piezas servidas desde el storage de Tribu, con etiquetas en español para la búsqueda y registro de procedencia en un `LICENSES.md` como la música (P-174). Sin proveedor externo (27-nov) | Pregunta abierta de la Fase 2 tras P-173 |

### Notas de supersesión

Las decisiones de arriba no se reescriben. Cuando una decisión posterior, o el plan maestro, cambia cómo se lee una anterior, la lectura vigente queda acá (H3-21, H4-23, H5-19 y H6-15 de las revisiones críticas):

- **P-12** (verificación educativa automática con email institucional): pasa a post-MVP. La línea Educación arranca con aprobación manual de la constancia (`educationVerification` manual, K6).
- **P-21, P-22 y P-38** (Básico y Pro): se leen como "Completo" desde P-62. La Fase 8, que ata el rol "editar" de la Fase 9 a Pro, se lee igual.
- **P-56** (Mobbex como segunda pasarela): **superada por P-100**. Mercado Pago sigue siendo la pasarela ARS y el primer cobro (R5) sale con una sola pasarela; Mobbex se reabre solo si Mercado Pago no aprueba "Pagos automáticos" (AF-08a). El puerto `PaymentGateway` ya la admite sin cambios.
- **P-60** (un solo camino de emisión): precisada por P-83. La preventa emite a mano en un punto de venta exclusivo hasta la importación (D53, D67).
- **P-65** ("desde el registro"): precisada por P-77 y D46. La prueba corre desde el primer workspace, una vez por persona.
- **P-74** (IPC mensual o trimestral): precisada por P-76. En el MVP, solo ajuste trimestral (`QUARTERLY`, D75).
- **P-82** ("invitados en R1–R3"): precisada por P-84. Entran antes del lanzamiento abierto, con tope de 50.
- **P-83** (primer ingreso S22–S26): con el calendario vigente, D-PV es S24 (14-jun-2027) y el primer ingreso (D-PI) cae entre S24 y S28 (14-jun a 18-jul-2027).
- **P-84** ("antes del lanzamiento abierto (R4)"): el corte es D-LA, el primer día de R4b (17-abr-2028).
- **P-87** (el año de un piloto arranca al terminar su acceso gratis): precisada por P-94. Arranca en D-FB, que siempre es posterior a D-AC.
- **P-89** ("libera su lugar del tope"): el código fundador vence y cierra el beneficio, pero el lugar liberado **no se reasigna**, porque la inscripción de pilotos cierra en D-LA (P-84).
- **P-91** (fecha límite cierta): precisada por P-94 para los pilotos: la fecha límite habilita el reembolso completo y no fuerza el inicio de la cobertura. Para los **no piloto**, la cobertura corre desde el pago (o una fecha acordada de hasta 60 días), con extensión sin cargo mientras el checkout esté cerrado (D72) y sin reembolso por atraso. El texto de la factura no piloto se define con C-15 y A-18 (5-abr-2027).
- **P-92** (dos olas): la ola 1 cierra el 31-oct-2027 (o D-PV + 139 días, con tope 30-nov-2027) y la ola 2 cierra a más tardar el día anterior a D-LA (D73).
- **P-96** ("lo menos usado"): precisada por P-101, que fija con qué datos se arma el ranking.

## Estado por fase

| Fase | Estado |
|---|:---:|
| [[Sistema de diseño y biblioteca de componentes\|Fase 0 · Sistema de diseño y biblioteca de componentes]] | 📋 |
| [[Spec - Sesión en vivo y unión por código\|Fase 1 · Sesión en vivo y unión por código]] | 📋 |
| [[Spec - Editor y opción múltiple en vivo\|Fase 2 · Editor y opción múltiple en vivo]] | 📋 |
| [[Spec - Modo presentación\|Fase 3 · Modo presentación]] | 📋 |
| [[Spec - Quiz competitivo\|Fase 4 · Quiz competitivo]] | 📋 |
| [[Spec - Nube de palabras y respuestas abiertas\|Fase 5 · Nube de palabras y respuestas abiertas]] | 📋 |
| [[Spec - Escalas, ranking y preguntas de la audiencia\|Fase 6 · Escalas, ranking y Q&A]] | 📋 |
| [[Spec - Resultados, historial y exportación\|Fase 7 · Resultados, historial y exportación]] | 📋 |
| [[Spec - Grilla de planes, promociones y beneficios\|Fase 8.1 · Grilla de planes, promociones y beneficios]] | 📋 |
| [[Spec - Planes, límites y cobro\|Fase 8 · Planes, límites y cobro]] | 📋 |
| [[Spec - Consola de administración\|Fase 8.2 · Consola de administración]] | 📋 |
| [[Spec - Colaboración y comentarios\|Fase 9 · Colaboración y comentarios]] | 📋 |
| [[Spec - Biblioteca, plantillas, temas y onboarding\|Fase 10 · Biblioteca, plantillas, temas y onboarding]] | 📋 |
| [[Spec - Sitio de marketing\|Fase 10.1 · Sitio de marketing]] | 📋 |
| [[Spec - Integración con IA (MCP)\|Fase 11 · Integración con IA (MCP)]] | 📋 |
| [[Spec - Evaluaciones\|Fase 12 · Evaluaciones]] | 📋 |
| [[Spec - Multilenguaje (i18n)\|Transversal · Multilenguaje (i18n)]] | 📋 |
| [[Spec - Notificaciones\|Transversal · Notificaciones]] | 📋 |

📋 = spec escrita, sin implementar.

**Plan maestro: convergió en la iteración 6** (27-nov-2026). Lo vigente es [[Plan maestro - Iteración 6]] más las decisiones P-94 a P-101; la revisión crítica no encontró bloqueantes y su única alta quedó decidida en P-99. **Próximo paso: el Definition of Ready de R0a**: célula nombrada al 18-dic-2026, estimación de R0a (Gabriel + agente) al 31-dic-2026, y VPS y dominio provisional al 1-ene-2027, para empezar S1 el lunes 4-ene-2027.
