---
proyecto: tribu
tipo: plan
estado: iteración 1 (27-nov-2026)
---

# Plan maestro — Iteración 1

Índice: [[Indice]] · Plan por fases (base de esta iteración): [[Plan de implementación - Tribu MVP]] · Arquitectura: [[Arquitectura - Monolito modular hexagonal]]

Esta es la **primera vuelta** del ciclo que fija P-64: propuesta, revisión crítica de un agente y comentarios de Gabriel. No modifica ninguna spec ni decisión: reordena la construcción en **releases por valor** y define qué hay que dejar construido desde el día uno para no rehacerlo. Donde este plan tensiona una decisión P-x o una spec, lo señala en [[#6. Cambios respecto del plan actual]] o en [[#7. Riesgos, supuestos y preguntas para Gabriel]], sin cambiarla.

**Cómo leerlo.** Las *fases* (1 a 12, 8.1, 8.2, 10.1 y las transversales) siguen siendo las unidades de especificación, con sus criterios. Los *releases* (R0 a R7) son las unidades de entrega: cada uno agrupa fases enteras o partes de fases, termina en algo que una persona real usa y tiene un criterio de salida medible. Una fase puede quedar repartida en dos releases; en ese caso se citan las secciones de criterios (por ejemplo `F8.10`) que van en cada uno.

---

## 1. Principios de ordenamiento

1. **Cada release le da algo usable a una persona con nombre y apellido.** No hay releases "de backend" ni "de infraestructura". Hasta los cimientos se entregan pegados a la primera rebanada vertical (R0 = cimientos + sesión en vivo de punta a punta). Es la lección del motor de facturación del otro proyecto: avanzó mucho en backend, casi sin pantallas, y el porcentaje medía paquetes de construcción en lugar de cosas usables. Cada PR declara "después de este PR, X puede hacer Y" y cómo probarlo.

2. **Rebanadas verticales, con el front primero.** Dentro de cada release, cada rebanada arranca por el mockup aprobado (Artifact revisado por `ux-advisor`), y de la pantalla se deriva el backend. Antes de escribir código de un release se presenta el plan concreto (endpoints, tablas, componentes, qué queda afuera) y se espera el "dale" de Gabriel.

3. **Los cimientos no se rehacen.** Todo lo que vaya a atravesar varias fases (contratos, errores, i18n, outbox, `Clock`, entitlements, auditoría, multi-tenant, notificaciones) se construye **con el patrón completo** desde el principio, aunque al principio tenga un solo consumidor. Lo que se recorta es la *funcionalidad* (cuántos casos se usan), nunca la *estructura* (la forma del modelo y de los puertos). Un patrón a medias es más caro de mantener que uno completo con pocos usos. Por eso la sección 2 distingue siempre "estructura lista" de "funcionalidad completa".

4. **Riesgo primero en lo crítico.** Hay dos cosas que, si fallan, hunden el producto:
   - **Tiempo real**: si los votos tardan o se pierden con 300 alumnos en un aula, no hay producto. Se mide con carga desde R0 y el umbral sube en cada release.
   - **Cobro**: si se cobra mal, se pierde plata y confianza, y en Argentina además hay una obligación fiscal (ARCA). Se ataca con un **carril paralelo de facturación** que arranca en R0 con los trámites y los spikes que tienen tiempos externos (Paddle, "Pagos automáticos" de Mercado Pago, homologación en ARCA), sigue con el motor probado con `Clock` simulado a 24 meses y sale a producción en R5. Ese carril también entrega pantallas (en la consola) en cada paso, para no repetir el error de "backend sin pantallas".

5. **Lo que se vende es dato, no código.** Planes, features, precios, promociones, límites y textos localizados de la grilla viven en la base desde R0 (P-10, P-14, P-48, P-62). Ningún release posterior necesita un deploy para cambiar qué incluye un plan.

6. **Prioridad de producto**: Evaluaciones (P-31) es el diferencial y la prioridad de Gabriel, así que se adelanta todo lo que permiten sus dependencias reales (R3), en lugar de esperar a cobro y colaboración.

7. **Lanzar abierto antes de cobrar.** El lanzamiento público (R4) sale con la grilla Gratis + Completo ya aplicada y una **promoción de lanzamiento** (Fase 8.1) que regala Completo por un tiempo. Cuando entra el cobro (R5), la promoción termina con los avisos de GD-3 y empieza la conversión. Así los límites de Free nunca "aparecen de golpe" (no hay que quitarle nada a nadie) y el motor de entitlements se prueba con usuarios reales antes de que haya plata en juego.

---

## 2. Cimientos ("Fase 0")

Hoy la "Fase 0" del plan es solo el sistema de diseño. En esta iteración pasa a ser el conjunto de **cimientos**: lo que hay que dejar desde R0 porque todo lo que viene se apoya en ello. Cada cimiento entra con su **estructura completa** en R0; su **funcionalidad** se completa en el release que la necesita.

| # | Cimiento | Estructura lista en R0 | Funcionalidad completa en | Por qué desde el principio | Qué pasa si se posterga |
|---|---|---|---|---|---|
| C1 | **Monorepo y CI** (pnpm + Turborepo; `apps/web`, `apps/api`, **`apps/admin`**, `packages/*`) | Workspaces, `config` compartido, CI con typecheck, lint, unit, integración con Testcontainers, `dependency-cruiser` (reglas de capas y de módulos), script `traceability`, build de imágenes y deploy a **staging y producción** desde el primer día | R0 | Las reglas de dependencia y la trazabilidad solo sirven si existen antes del primer módulo | Con código ya escrito, meter `dependency-cruiser` destapa decenas de violaciones y nadie las arregla; la trazabilidad retroactiva no se hace nunca |
| C2 | **`packages/contracts` + registro de `ErrorCode`** | Esquemas zod de requests, responses y eventos; `ErrorCode` con su mapa a HTTP; filtro de excepciones de NestJS que traduce por `code`; test DS-20 (un criterio que cita un código inexistente rompe CI) | R0 | Es la columna del "tipo compartido front/back" (P-6). Cada fase agrega códigos; si el registro no existe, cada módulo inventa su forma de error | Errores con formas distintas por módulo, front con `if` por mensaje, i18n de errores imposible sin tocar todo |
| C3 | **i18n** (`packages/i18n`) | Catálogos ICU `es-419` y `en` activos, carpeta `pt-BR` creada y apagada, resolución de idioma (P-33), "Mi cuenta" con idioma y huso (P-47), formatos (P-57, sujeto a su spike de medio día), CI de claves, pseudo-idioma, lint de textos sueltos. Secciones I18N.A a I18N.D | I18N.E en R1, I18N.F en R2–R3, I18N.G–H en R4, I18N.I (pt-BR beta) en R4 | Ya decidido (la spec lo hace nacer en la Fase 1). Todo texto que se escriba sin catálogo es deuda | Extraer textos de cientos de componentes después es el refactor más tedioso y propenso a errores que existe |
| C4 | **Sistema de diseño** (`packages/ui`) | Tokens (incluido motion medido, P-18 y P-28), Storybook, lint que prohíbe estilos y animaciones propios en pantallas, los componentes de base y de participante que pide la Fase 1 | Crece con cada release (cada fase suma sus componentes al catálogo) | P-18: el mismo componente se comporta igual en todas las pantallas. El lint solo es barato si existe antes de la primera pantalla | Cada pantalla trae su CSS; unificar después es rehacer las pantallas |
| C5 | **Puertos con suite de contrato** | Los de la Fase 1 (`RealtimeGateway`, `RealtimeTokenIssuer`, `RealtimeClient`, `KeyValueStore`, `RateLimiter`, `Clock`, `IdGenerator`, `Telemetry`, `IdentityProvider`) **más** `Mailer` y `OutboxDispatcher` adelantados (ver C6 y C10), cada uno con adapter propio, fake en memoria y suite de contrato | Cada fase suma los suyos (`JobScheduler` en R1, `ContentModerator` en R3b, `BlobStorage` y `DocumentRenderer` en R2, `PaymentGateway`, `BillingEngine` e `InvoiceIssuer` en el carril de cobro) | Es el requisito "plug and play" (P-7). La suite de contrato es lo que garantiza que cambiar de proveedor no rompe nada | Un adapter sin suite de contrato se vuelve "el" proveedor; el puerto queda decorativo |
| C6 | **Outbox + jobs** | Tabla `outbox_event`, escritura en la misma transacción que el cambio, dispatcher sobre pg-boss con reintentos, idempotencia por `eventId` y cola de muertos visible en la consola; `JobScheduler` con clave de idempotencia por job (entra en R1, pero el diseño de la clave se fija en R0) | R2 (exportaciones), R3 (notas publicadas), R5 (cobro) | La Fase 1 ya manda emails (recuperar contraseña, verificar email). Un email que se pierde porque el SMTP estaba caído es un usuario que no puede entrar. Además, `GradesPublished` (Fase 12, insumo de LTI) y todo el cobro dependen del camino durable | Cada módulo manda emails "a mano" después del commit; cuando llega el cobro hay que reescribir todos los envíos para pasarlos por outbox |
| C7 | **`Clock` y simulación del tiempo** | Puerto `Clock` usado en **todo** cálculo de tiempo (prohibido `new Date()` fuera del adapter, con lint), `FakeClock` para tests, **arnés de simulación temporal** (avanzar el reloj, correr los jobs vencidos, verificar invariantes después de cada paso) y un adapter `OffsetClock` **solo en staging** que la consola puede adelantar para demostrar flujos que dependen del tiempo | R1 (cuenta regresiva), R2 (quiz y retención), R3 (ventanas de evaluación), R4 (fin de promociones), R5 (ciclo de cobro de 24 meses, F8.13) | Lección explícita del otro proyecto: los errores de plata aparecen con el paso del tiempo (cuotas perdidas, altas tardías). Vencimiento del código (P-19), ventanas de evaluación, anonimización a 12 meses (P-13), promociones y renovaciones son todos "tiempo" | Tests que dependen de la hora real, flakies; flujos temporales que solo se pueden probar esperando días; el cobro sin red de seguridad |
| C8 | **Entitlements** | Catálogo de features en la base con su seed, tablas `plan` y `gridVersion` (**planes como datos**, P-62), interfaz `EntitlementPolicy`, decorador `@RequiresFeature`, hook `useEntitlement`, test G-49 (una key usada en el código tiene que existir en el catálogo). Resolver con **dos capas** activas: plan de la organización + beneficios por organización (capa 4). Al principio, todos los pilotos tienen "Completo" por beneficio | R4 (resolver de cuatro capas completo: versiones fijadas GD-2, promociones GD-4, restricciones GD-1, fin de beneficios GD-3) | Cada fase que agrega algo que se va a cobrar (color libre y logo en la Fase 2, nombres obligatorios en la 3, moderación de Q&A en la 6, exportación en la 7, exportar notas en la 12) ya llama a `@RequiresFeature` con su key. El día que se cobra no hay que tocar ningún endpoint | El día del cobro hay que recorrer todos los módulos para meter chequeos; seguro se escapa alguno (función paga gratis) o sobra alguno (función gratis cobrada) |
| C9 | **Multi-tenant (organización = workspace)** | Toda raíz de agregado lleva `organizationId`; los repositorios filtran por organización desde un contexto de request (no por parámetro suelto); cada cuenta nace con su workspace personal (Fase 1); `PresentationAccessPolicy` con el enum de roles completo (`OWNER`, `EDIT`, `COMMENT`, `VIEW` y rol de workspace `ADMIN`/`MEMBER`/`MEMBER_LITE`), aunque en R0 solo se use `OWNER` | R3 (rol Admin del workspace para Evaluaciones), R6 (colaboración completa) | La suscripción, los entitlements, la retención (P-37) y las evaluaciones son por organización. Agregar `organizationId` a tablas con datos es una migración con backfill en caliente | Datos cruzados entre clientes (el peor incidente posible para un SaaS educativo) o migraciones de backfill riesgosas |
| C10 | **Notificaciones (estructura)** | Módulo `notifications`: catálogo de tipos de notificación, preferencias por tipo y canal, canales como Strategy (`InAppChannel`, `EmailChannel`, `PushChannel` con el push apagado), entrega por outbox, plantillas de email localizadas | Campana en R2 (exportación lista), email de notas en R3, **push del navegador y preferencias en R4** (P-63 "desde el lanzamiento"), menciones en R6 | P-63 lo pide desde el lanzamiento. Si cada fase manda su email por su cuenta, después no hay cómo dar preferencias ("no quiero emails de comentarios") ni sumar push | Cinco formas distintas de avisar; la campana llega tarde y vacía; preferencias imposibles sin reescribir |
| C11 | **Auditoría interna** | Tabla `auditEntry` (quién, qué, sobre qué, antes/después, motivo, cuándo, desde qué app) y servicio `AuditTrail` que se llama desde los use cases sensibles | R3 (ajuste de nota con motivo, F12.7), R4 (consola: beneficios, restricciones, grilla), R5 (cobro: registro de pagos, anulaciones, correcciones de ARCA) | Varias specs ya dicen "queda auditado" (G4, F8-100, F12 ajustes). No es la feature de cliente `security.audit_log` *(futuro)*: es el registro interno, que esa feature va a reutilizar | Cada módulo inventa su tabla de historial; no hay forma de responder "¿quién cambió esto?" ante un reclamo |
| C12 | **Observabilidad y métricas de producto** | Logs JSON con `requestId`, `sessionId`, `participantId` y `organizationId`; trazas y métricas OpenTelemetry (conexiones, eventos por segundo, latencia de publicación); health checks por adapter; **eventos de producto propios** (tabla `productEvent` alimentada por outbox: sesión iniciada, participante unido, pregunta respondida, evaluación entregada…) sin terceros | R0 (técnica), R1 (tablero de pilotos) | Los criterios de salida de cada release son medibles solo si las métricas existen antes del piloto | Se sale a piloto a ciegas y la decisión de "pasar al siguiente release" es de intuición |
| C13 | **`apps/admin` (consola, P-61)** | App Next.js aparte en `admin.tribu.app` (o el dominio que se decida), con su login, **2FA obligatorio** y cookies separadas; layout, navegación y la primera pantalla útil: **organizaciones y beneficios** (para dar "Completo" a los pilotos con motivo auditado) y el visor de outbox y auditoría | R4 (grilla, planes como datos, prender/apagar venta, promociones, simulador, restricciones), R5 (suscripciones, facturas, conciliación, comprobantes, verificación educativa), R6 (dividir y fusionar planes) | Si el back office arranca dentro de `apps/web` (como dice hoy la grilla con `/admin/plans`), sacarlo después implica separar sesiones, cookies y permisos ya mezclados | Rutas de administración expuestas en la app pública; dos sistemas de login que conviven mal |
| C14 | **Seguridad base** | Rate limit en todos los endpoints públicos, CSP, cookies HttpOnly, secretos fuera del repo, backups diarios de Postgres con restauración probada, política de retención como dato por organización (P-13, P-37) | R2 (anonimización), R3 (retención de notas) | Los pilotos de R1 ya son datos de menores de edad en muchos casos (aulas) | Un incidente con datos de alumnos en el piloto mata la relación con la institución |

**Distinción importante.** "Estructura lista" quiere decir: el modelo, las tablas, los puertos y las suites existen y tienen al menos un uso real probado de punta a punta. No quiere decir "código especulativo sin uso". Si un cimiento no tiene un consumidor real en R0 (por ejemplo `PushChannel`), entra solo la interfaz y su lugar en el modelo, apagado por configuración, con su test de contrato.

---

## 3. Releases por valor

Resumen de la secuencia:

| Release | Nombre | Para quién | Fases incluidas | Tamaño (criterios aprox.) |
|---|---|---|---|---|
| R0 | Esqueleto que camina | Equipo y docentes entrevistados (P-40), como demo | Cimientos C1–C14 + Fase 0 (inicio) + Fase 1 completa + I18N.A–D | ~84 F1 + DS + ~25 I18N |
| R1 | Primera clase interactiva | 5–10 docentes piloto, gratis por invitación | Fase 2 + Fase 3 completas + I18N.E | ~150 |
| R2 | Quiz y resultados | Docentes piloto ampliados + 1–2 capacitadores de empresa | Fase 4 + Fase 7 completas + campana (C10) | ~103 |
| R3 | Evaluaciones | 1–2 instituciones piloto (secundario y terciario) | Fase 12 completa + Fase 9 mínima (rol Admin, `PresentationAccessPolicy`) | ~90 + ~10 |
| R3b | Paleta completa (en paralelo a R3) | Empresas y eventos piloto | Fases 5 y 6 completas | ~90 |
| R4 | Lanzamiento abierto | Público general (es, en, pt-BR beta) | Fase 10 + 10.1 + 8.1 completa + 8.2 (grilla y promociones) + notificaciones completas + I18N.G–I | ~140 + 8.2 |
| R5 | Cobro | Clientes que pagan (individuales, educación y empresas) | Fase 8 núcleo (Gratis + Completo) + 8.2 (suscripciones y facturación) | ~95 de 118 |
| R6 | Equipos e instituciones | Empresas e instituciones con varias licencias | Fase 9 completa + Fase 8 resto (licencias, prorrateo, Net-30) + 8.2 (dividir planes) | ~80 |
| R7 | IA (MCP) | Usuarios de Claude y ChatGPT | Fase 11 | 25 |
| Post-MVP | LTI 1.3, responsable inscripto, Mobbex, productos nuevos | — | P-36, F8.18, P-56 | — |

Carril paralelo de **cobro** (B0 a B3), que corre al lado de R0–R4 y desemboca en R5: ver [[#Carril paralelo de cobro]].

### R0 — Esqueleto que camina

**Qué puede hacer un usuario real.** Un presentador se registra (email, Google o Microsoft), crea una presentación, agrega una slide de texto y la presenta: aparece el lobby con el código de 8 dígitos y el QR. Desde el celular, decenas de personas entran con el código, se ponen nombre y avatar y aparecen en el contador en vivo. Si alguien recarga, sigue adentro. Todo en español o inglés según el navegador o el perfil.

**Incluye.**
- Fase 1 completa (F1.1 a F1.6, F1-01 a F1-84), con `participant.userId` y `liveSession.accountRequired` ya en el schema (F12-50 los usa en R3).
- Fase 0: tokens, lint, Storybook y los componentes que pide la Fase 1.
- I18N.A a I18N.D (catálogos, resolución, errores de la API y formatos).
- Los catorce cimientos con su estructura (sección 2). Primeros usos reales: emails de verificación y recuperación **por outbox**; beneficio "Completo" para la organización del equipo desde la consola; auditoría de ese beneficio.
- Deploy a staging y producción en el VPS (Docker Compose), con backups.

**Cimientos que usa.** Todos; es el release que los crea.

**A quién se le muestra.** Al equipo y, como demo técnica, a los docentes de las entrevistas de P-40 (sirve para validar la unión por código y el QR en aulas reales con mala conectividad).

**Criterio de salida.**
- 100 % de F1-01 a F1-84 con test (reporte de trazabilidad verde).
- Prueba de carga: **1.000 participantes simulados** se unen a una sesión en menos de 60 s; el contador del presentador refleja cada unión con p95 < 1 s; 0 uniones perdidas.
- Un ciclo completo de "matar el proceso de la api en medio de la sesión": todos los participantes reconectan solos y el contador vuelve al número correcto (resincronización por `seq` + snapshot).
- Un email de recuperación encolado con el SMTP caído se entrega cuando vuelve.
- `dependency-cruiser`, i18n CI, G-49 y DS-20 corriendo en cada PR.

**Riesgos.**
- R0 es el release más largo y el que menos valor visible da: riesgo de "sobreconstruir cimientos". Mitigación: cada cimiento tiene un primer consumidor real en R0 o entra solo como interfaz apagada.
- Better Auth: organizaciones, Microsoft y 2FA para la consola son plugins; hay que verificar en R0 que el mismo proveedor sirve para la app y para la consola con cookies separadas (o decidir dos instancias).

### R1 — Primera clase interactiva

**Qué puede hacer un usuario real.** Un docente arma una presentación de varias slides con preguntas de opción múltiple y slides de texto, la presenta marcando el ritmo con el teclado, usa la cuenta regresiva, muestra el QR cuando hace falta y ve las barras crecer en vivo mientras los alumnos votan desde el celular. Quien llega tarde o se reconecta cae en la slide correcta.

**Incluye.**
- Fase 2 completa (F2.1 a F2.7). El color libre y el logo (que la Fase 8 vuelve pagos) ya llaman a `useEntitlement('design.custom_colors')` y `('design.logo')`; hoy los pilotos los tienen por beneficio.
- Fase 3 completa (F3.1 a F3.10), con el puerto `JobScheduler`. "Pedir nombre a los participantes" llama a `live.participant_names_required`. El botón de Q&A queda deshabilitado hasta R3b.
- I18N.E (idioma del participante por presentación, P-43).
- Tablero de métricas de piloto (C12) en la consola.
- Carga de imágenes con `BlobStorage` (la Fase 10 dice que la Fase 2 introduce `POST /api/assets`, R2.8): el puerto entra acá y no en la Fase 7.

**Cimientos que usa.** C2, C3, C4, C5 (`JobScheduler` nuevo), C7 (cuenta regresiva y cierre por tiempo), C8 (keys de diseño y nombres), C12.

**A quién se le muestra.** 5–10 docentes piloto, gratis y por invitación (idealmente, los de las entrevistas de P-40).

**Criterio de salida.**
- Al menos **20 clases reales** dadas por al menos 5 docentes distintos, con ≥ 15 participantes cada una.
- Latencia voto → barra en pantalla p95 < 500 ms con 300 participantes simulados votando a la vez; con **dos instancias de api** y el adapter de Redis activo (paso 2 del camino de escala) la suite de contrato de `RealtimeGateway` sigue verde.
- 0 votos perdidos en la carga (conteo del servidor = votos enviados aceptados).
- Encuesta de cierre a los docentes: ¿lo volverías a usar la semana que viene? ≥ 4 de 5 dicen que sí.

**Riesgos.**
- El editor (Fase 2) es la pantalla más compleja del producto; el mockup tiene que estar muy iterado antes de codificar.
- Conectividad de aulas: redes con proxies que cortan WebSocket. Socket.IO cae a long-polling, pero hay que probarlo en una red escolar real.

### R2 — Quiz y resultados

**Qué puede hacer un usuario real.** El docente arma un quiz (elegir o escribir la respuesta), lo juega en vivo con ranking, puntaje por velocidad y ganador. Después de la clase entra a Resultados: ve el resumen, cada pregunta y la tabla por alumno, compara con sesiones anteriores, exporta a Excel o PDF y recibe en la campana el aviso de que la exportación está lista. Una capacitadora de empresa usa lo mismo para cerrar un taller.

**Incluye.**
- Fase 4 completa (F4.1 a F4.6), con el campo `explanation` y `AnswerMatcher` / `multiCorrectScoring` (P-35) que reutiliza la Fase 12.
- Fase 7 completa (F7.1 a F7.6): exportaciones (`DocumentRenderer`), retención y anonimización (P-13). La exportación y el PNG llaman a `results.export.xlsx`, `results.export.pdf` y `results.export.image`; el límite de P-8 llama a `results.history_sessions` (hoy, con el beneficio, ilimitado).
- C10: la campana de notificaciones en la app con su primer tipo (`export.ready`).
- I18N.F para exportaciones (I18N-39).

**Cimientos que usa.** C6 (exportación en segundo plano), C7 (fases del quiz por tiempo y anonimización a 12 meses, probadas con el arnés), C8, C10, C14 (retención como dato).

**A quién se le muestra.** Docentes piloto ampliados (20–30) y 1–2 capacitadores de empresa.

**Criterio de salida.**
- Quiz con **500 participantes simulados**: el reveal y el ranking llegan a todos con p95 < 1 s y el puntaje calculado por el servidor coincide 100 % con el esperado por el script de carga.
- ≥ 50 quizzes reales jugados en el piloto; ≥ 30 % de las sesiones con alguien que entra a Resultados después.
- Una simulación con el arnés de C7 que avanza 13 meses: las sesiones viejas quedan anonimizadas, las nuevas no, y los agregados no cambian.

**Riesgos.**
- La sincronización de las 7 fases del quiz es la parte más sensible a la latencia de todo el producto. Riesgo cubierto por la carga del criterio de salida y por `JobScheduler` con claves idempotentes.
- `PlaywrightPdfRenderer` consume mucha memoria en el VPS; medirlo en este release y, si hace falta, sacar el render a un worker aparte (el puerto ya lo permite).

### R3 — Evaluaciones

**Qué puede hacer un usuario real.** Una docente arma una evaluación desde su quiz, la programa con ventana de fechas y límite de tiempo, comparte el link; los alumnos entran con su cuenta (Google, Microsoft o email), rinden a su ritmo desde el celular o la compu y entregan. La docente sigue el avance en vivo, da tiempo extra, revisa las respuestas escritas agrupadas, ajusta notas con motivo, publica las notas (los alumnos reciben email y notificación) y exporta el XLSX. También puede tomar la evaluación en vivo, con el quiz de R2 y cuenta obligatoria.

**Incluye.**
- Fase 12 completa (F12.1 a F12.10, F12-01 a F12-90), incluidos los cambios que la Fase 12 ya aplicó a las Fases 1, 4 y 7.
- Fase 9 **mínima**: lo que la Fase 12 consume de ella. Es decir, el rol **Admin del workspace** (de F9.7) y `PresentationAccessPolicy` con roles (estructura ya lista por C9). El `Mailer` ya existe desde R0 (C5/C6), así que no hace falta traer la Fase 9 para los emails. Invitar colaboradores, comentarios y edición simultánea quedan para R6.
- Las tres features nuevas del grupo Evaluaciones en el catálogo (`assessments.students_per_assessment`, `assessments.export`, `assessments.custom_retention`) y su seed.
- `GradesPublished` en el outbox y el VO `Grade` con `scaleMax`, listos para LTI (P-36).

**Cimientos que usa.** C6 (cierre automático de intentos, publicación), C7 (ventanas, vencimientos de intentos y tiempo extra probados con el arnés; `OffsetClock` en staging para demostrar una evaluación de una semana en una tarde), C8, C9 (rol Admin), C10 (email y campana de notas publicadas), C11 (ajuste de nota con motivo), C14 (retención de notas, P-37 y P-58).

**A quién se le muestra.** 1–2 instituciones piloto (un secundario y un terciario), con su beneficio "Completo" cargado desde la consola.

**Criterio de salida.**
- ≥ 3 evaluaciones reales a ritmo propio con ≥ 25 alumnos cada una, de punta a punta: programar → rendir → revisar → publicar → exportar.
- 0 intentos perdidos: cada respuesta guardada aparece en la revisión (auditoría cruzada con los logs).
- Simulación con el arnés: 200 alumnos, ventana de 7 días, límites de tiempo y extensiones; todos los intentos quedan en el estado esperado sin intervención.
- Las docentes del piloto validan las decisiones D12 que quedaron sujetas a las entrevistas (P-40, P-58).

**Riesgos.**
- **Tensión con la spec**: la Fase 12 declara que depende de la Fase 9 completa y de la 8.1 completa. Este plan trae solo lo que realmente consume (ver sección 6, cambio 5). Si la revisión crítica encuentra un uso que se me escapó, se suma a R3.
- Alumnos menores de edad que tienen que crear cuenta: fricción y privacidad. Las instituciones van a preguntar por términos y por datos; hace falta tener los textos legales para R3, no para R4.
- La Free con 30 alumnos (P-58) no se prueba en el piloto (todos tienen beneficio). Se prueba en staging y se valida en R4.

### R3b — Paleta completa (en paralelo a R3)

**Qué puede hacer un usuario real.** Además de votar y jugar quizzes: nube de palabras animada, respuestas abiertas con votos, escalas, ranking y preguntas de la audiencia con votos y moderación. Es lo que un evento o una reunión de empresa necesitan.

**Incluye.** Fase 5 completa (con `ContentModerator` y las listas por idioma, I18N-35) y Fase 6 completa. `qa.moderation` y el filtro por idioma llaman a sus keys. Como la 5 y la 6 son independientes entre sí y de la 12, pueden avanzar con otra persona o agente mientras R3 avanza.

**Cimientos que usa.** C5 (`ContentModerator`), C8, C3 (orden y listas por `participantLocale`).

**A quién se le muestra.** 2–3 empresas o eventos piloto, más los docentes de R1 y R2.

**Criterio de salida.** ≥ 10 sesiones reales con nube o Q&A; nube con 500 participantes simulados enviando 3 palabras cada uno, recálculo y animación sin perder palabras; Q&A con 200 preguntas y votos concurrentes sin duplicados.

**Riesgos.** Competencia por atención del equipo con R3 (prioridad de Gabriel). Regla: si hay que elegir, R3 gana y R3b se corre.

### R4 — Lanzamiento abierto

**Qué puede hacer un usuario real.** Cualquier persona llega por Google a `/funciones/nube-de-palabras`, entiende el producto con la demo animada, se registra en un clic, hace el onboarding, elige una plantilla y da su primera clase o reunión. Tiene una biblioteca con carpetas, temas y plantillas. Recibe notificaciones por campana, email y push. El sitio está en español, inglés y portugués (beta). Ve su plan en Configuración y la grilla con el chip "Incluido por la promoción de lanzamiento hasta el …".

Para Gabriel: desde la consola edita la grilla Gratis + Completo como datos, prende o apaga la venta de cada plan (Completo queda apagado para la venta hasta R5), arma promociones, da beneficios o restricciones a una organización y simula qué ve un cliente.

**Incluye.**
- Fase 10 completa (F10.1 a F10.8). El paso "Elegí un plan" del onboarding se oculta hasta R5 (la spec ya lo prevé).
- Fase 10.1 completa, con **pt-BR beta** (P-42: se activa con la primera de 8 o 10.1; acá es la 10.1. P-46: puede salir sin revisión, marcado beta).
- Fase 8.1 completa: resolver de cuatro capas, versionado GD-2, promociones GD-4, beneficios y restricciones, fin de beneficios GD-3, simulador G5, panel de cliente G6 y canje de códigos G7.
- Fase 8.2 (consola), parte de grilla: planes como datos (crear, prender o apagar la venta, P-62), grilla de tildes, versiones, promociones, beneficios, restricciones y simulador.
- Notificaciones completas (transversal, P-63): push del navegador, preferencias por tipo y canal, avisos de fin de promoción (G8).
- I18N.G (contenido localizado en la base), I18N.H (sitio y SEO), I18N.I (pt-BR beta).
- Páginas legales (términos, privacidad, cookies) en los tres idiomas.
- La **promoción de lanzamiento**: "Completo para todas las cuentas creadas hasta el día D, hasta el día D + N" (cargada como dato, no como código).

**Cimientos que usa.** Todos. En particular C8 completo, C10 completo, C13 con su primera funcionalidad grande.

**A quién se le muestra o vende.** Público general, todavía sin cobrar. A las instituciones y empresas piloto se les puede mandar una propuesta comercial con los precios de la grilla (P-14: los montos reales se cargan antes de R5).

**Criterio de salida.**
- Lighthouse ≥ 90 en performance, accesibilidad y SEO en home, `/funciones/*` y `/planes`; sitemap y `hreflang` validados (I18N.H).
- ≥ 500 cuentas registradas en las primeras 4 semanas y ≥ 25 % de ellas con al menos una sesión con ≥ 5 participantes (activación).
- Simulación con el arnés: la promoción de lanzamiento vence; las cuentas reciben los avisos de 7 días y 1 día; al vencer, lo creado queda en solo lectura (GD-3) y ninguna sesión en vivo se corta.
- Tasa de entrega de emails ≥ 98 % (SPF, DKIM y DMARC en el dominio definitivo).

**Riesgos.**
- **Nombre y dominio** (pregunta abierta 1 del plan): sin dominio definitivo no hay SEO, ni `admin.<dominio>`, ni reputación de email. Bloquea R4.
- SEO tarda meses en rendir; por eso el sitio sale antes del cobro.
- Lanzar sin cobrar acostumbra a "todo gratis". Mitigación: la promoción tiene fecha visible desde el primer día y el chip la recuerda en cada pantalla paga.
- Tamaño: es el release más ancho. Si hace falta partirlo, el corte natural es R4a (10 + 10.1 + notificaciones) y R4b (8.1 + 8.2 grilla), siempre con R4b antes de R5.

### R5 — Cobro

**Qué puede hacer un usuario real.** Un docente o una persona de empresa ve `/planes` con Gratis y Completo, en ARS o USD según su país, con precio mensual o anual y línea Educación o Empresas. Paga con Mercado Pago (ARS) o Paddle (USD), recibe su factura comercial y su comprobante fiscal de ARCA, ve su facturación, desactiva la renovación o pide el reembolso. Un docente con email institucional ve los precios de Educación al instante; si no, sube una constancia y Gabriel la aprueba desde la consola. Al vencer la promoción de lanzamiento, quien no paga vuelve a Gratis con sus límites (P-4, P-8) y lo creado queda en solo lectura.

Para Gabriel: en la consola ve las suscripciones, las facturas, los comprobantes (y reintenta los rechazados por ARCA), la conciliación diaria y las alertas.

**Incluye.** La Fase 8 con **el modelo completo** y la funcionalidad acotada a Gratis + Completo:

| Va en R5 | Secciones de la Fase 8 |
|---|---|
| Página de planes, paywalls y checkout | F8.1, F8.3, F8.4 (con 1 licencia; el selector de licencias queda en 1 hasta R6) |
| Ciclo de la suscripción, facturas, reembolso | F8.5, F8.6, F8.9 (factura comercial y cupones), F8.11 (`INCOMPLETE`, P-55), F8.12 (dunning, P-53) |
| Línea educativa | F8.7 (P-12) |
| Ciclo completo con reloj simulado | F8.13 (24 meses con `FakeClock`) |
| Webhooks, conciliación, comprobante, notas de crédito, adapters, registro | F8.14, F8.15, F8.16 (factura C y E, monotributo, P-49), F8.17, F8.19, F8.20 (P-54) |
| Correcciones de la revisión | F8.8 (las que apliquen a lo anterior) |
| Consola (8.2): suscripciones, facturas, comprobantes, conciliación, verificación educativa | — |

Fuera de R5 (van a R6 o post-MVP): F8.10 prorrateo al agregar licencias (con un solo plan pago y una licencia no hay prorrateo que hacer; el **cálculo** se implementa igual en el motor del carril B2, porque es parte del modelo), Net-30 (`billing.bank_transfer`, para Pro y Empresas) y F8.18 (cambio de condición fiscal, se activa cuando Tribu pase a responsable inscripto).

**Tensión a señalar**: P-62 dice "Lanzamiento con Gratis + Completo", pero varias decisiones y la grilla inicial hablan de Básico, Pro y Empresas (P-21, P-22, P-38, Net-30 en Pro y Empresas, `qa.moderation` en Pro). Este plan lee "Completo" como "todas las features pagas del catálogo" y no cambia esas decisiones: los valores por plan siguen siendo datos, y cuando se dividan los planes (R6) vuelven a aplicar tal cual.

**Cimientos que usa.** C6 (webhooks, emisión de comprobantes, avisos de dunning), C7 (todo el ciclo de cobro), C8 (fin de la promoción y paywalls), C11 (registro de pagos, anulaciones, correcciones de ARCA), C13.

**A quién se le vende.** Docentes individuales (línea Educación), profesionales y equipos chicos (línea Empresas), y las instituciones piloto con una licencia por docente (sin descuento por volumen todavía).

**Criterio de salida.**
- 100 % de F8.13 verde: 24 meses simulados con altas, bajas, renovaciones, reintentos, reembolsos y cambios de período sin un solo centavo de diferencia entre la factura comercial, el pago y el comprobante.
- Cobertura de decisiones de cobro (P-54) al 100 % en CI.
- Conciliación diaria con 0 diferencias durante 30 días seguidos en producción.
- ≥ 20 suscripciones pagas en el primer mes después del fin de la promoción de lanzamiento (umbral a definir por Gabriel; ver preguntas).

**Riesgos.**
- **Paddle** (P-30): todavía falta confirmar que le paga a un vendedor con base en Argentina. Si no, USD no sale en R5 (ver preguntas).
- **Mercado Pago "Pagos automáticos"** (P-56): si no lo aprueban a tiempo, sale en modo `PREAPPROVAL` (ya previsto, con la diferencia de dunning registrada como decisión aceptada).
- **ARCA**: homologación del certificado y del punto de venta; los tiempos son externos.
- **Validaciones del contador** pendientes (P-59): factura E a Paddle por liquidación, total 0 sin comprobante.
- **Reembolso y ley de defensa del consumidor**: en Argentina, la venta a distancia a consumidores tiene un derecho de revocación de 10 días sin condiciones y el "botón de arrepentimiento". F8.6 condiciona el reembolso a "no haber usado una sesión en vivo". Hay que validarlo con un abogado antes de R5 (ver preguntas). No cambio la spec.

### R6 — Equipos e instituciones

**Qué puede hacer un usuario real.** Una docente invita a colegas a ver, comentar o editar su presentación; comentan por slide con menciones; editan a la vez viendo quién está en qué slide. Una institución o empresa compra 25 licencias con descuento por volumen, las asigna a sus miembros, agrega licencias a mitad de período pagando el prorrateo, y si es Pro o Empresas paga por transferencia a 30 días. Plantillas del equipo.

Para Gabriel: divide "Completo" en Básico, Pro y Empresas desde la consola, fusiona o apaga planes para la venta, y quien ya tiene Completo lo conserva (P-62, GD-2).

**Incluye.**
- Fase 9 completa (F9.1 a F9.8). Menciones como tipo de notificación (campana + email + push).
- Fase 8, resto: selector de licencias de F8.4 con descuento por volumen, F8.10 (prorrateo, P-55), transferencia Net-30 (P-26) con registro de pagos en la consola, asignación de licencias en F8.5.
- Fase 8.2: dividir y fusionar planes, gestión de licencias de clientes.
- `workspace.team_templates` de la Fase 10 (si no entró en R4).

**Cimientos que usa.** C9 (colaboración completa), C10 (menciones), C11, C13, C7 (prorrateos y Net-30 con el arnés).

**A quién se le vende.** Instituciones educativas (por docente), empresas (por presentador), con contrato anual y Net-30.

**Criterio de salida.** ≥ 3 organizaciones con ≥ 5 licencias pagas; una simulación de 12 meses con altas de licencias a mitad de período y Net-30 vencido sin diferencias; edición simultánea con 5 editores sin pérdida de cambios (última escritura gana, con aviso, F9.5).

**Riesgos.** El prorrateo es el punto donde el otro proyecto tuvo más errores; va con su matriz de casos completa en el PR.

### R7 — IA (MCP)

**Qué puede hacer un usuario real.** Desde Claude o ChatGPT, le pide a su asistente "armame un quiz de 8 preguntas con estas notas" y obtiene una presentación de Tribu lista; la edita conversando; en planes pagos, le pregunta cómo le fue a la clase.

**Incluye.** Fase 11 completa (F11-01 a F11-25), con la página `/funciones/mcp` de la 10.1. Usa los `QuestionTypeHandler` de las Fases 2, 4, 5 y 6 y el resumen de resultados de la 7. `ai.mcp.results` es pago.

**Por qué al final (y por qué podría adelantarse).** Depende de casi todo (tipos de slide, resultados, entitlements) y su valor comercial crece cuando hay un plan pago que lo diferencia. Pero es barato (25 criterios) y es un buen gancho de marketing: si la revisión crítica o Gabriel lo prefieren, puede ir en paralelo a R6 o incluso justo después de R4.

**Criterio de salida.** Conector funcionando en Claude y ChatGPT con OAuth 2.1; ≥ 100 presentaciones creadas por MCP en el primer mes; costo por presentación medido y dentro del análisis de la spec.

### Post-MVP (ya decidido que viene)

- **LTI 1.3** con Moodle primero (P-36), dentro de un plan institucional; consume `GradesPublished`, `Grade.scaleMax` y `AssessmentRoster` de R3.
- **Responsable inscripto** (P-49, F8.18), cuando el negocio lo exija.
- **Mobbex** como segunda pasarela ARS (P-56), cuando haya volumen que lo justifique.
- Productos del relevamiento (Form, Pulse, importar PDF/PPT, pase por evento): pendiente de la decisión de roadmap que pidió Gabriel.

### Carril paralelo de cobro

Corre al lado de los releases y cada paso entrega una pantalla (en la consola o en staging), no solo backend.

| Paso | Cuándo | Qué entrega | Pantalla o demo |
|---|---|---|---|
| **B0 — Trámites y spikes** | Durante R0 | Pedir el acceso a "Pagos automáticos" de Mercado Pago (P-56); iniciar el alta en Paddle y **confirmar que paga a un vendedor argentino** (P-30); certificado de homologación de ARCA y spike de WSAA + `wsfev1`; spike de 1–2 días de Mercado Pago en sandbox (P-50); preguntas al contador (P-59) y al abogado (reembolso). | Informe del spike en el vault; un comprobante C de homologación emitido desde un script |
| **B1 — Modelo y registro** | Durante R1–R2 | Módulo `billing` con sus límites en CI (P-60); `Money` y `Percentage`; máquinas de estado de `Subscription`, `Invoice` y `CreditNote` exhaustivas (estado × evento); registro de decisiones con su test de cobertura (P-54); arnés temporal de C7 aplicado a facturación | En la consola de staging: "crear suscripción de prueba" para una organización y ver la línea de tiempo de facturas al adelantar el `OffsetClock` |
| **B2 — Motores y adapters** | Durante R3–R4 | `InHouseBillingEngine` (incluido el cálculo de prorrateo), `MercadoPagoPaymentGateway` en sus dos modos, `PaddleBillingEngine` con su proyección local, `ArcaInvoiceIssuer`; suites de contrato contra sandbox en el job nocturno; F8.13 completo en verde | En staging: una compra real en sandbox de punta a punta, con la factura y el comprobante de homologación visibles en la consola |
| **B3 — Salida a producción** | R5 | Checkout, paywalls y facturación del cliente (pantallas de la app), montos reales cargados (P-14), credenciales de producción | R5 |

---

## 4. Mapa de dependencias

```mermaid
flowchart TB
  subgraph CIM[Cimientos - estructura en R0]
    C1[C1 Monorepo y CI]
    C2[C2 contracts + ErrorCode]
    C3[C3 i18n]
    C4[C4 Sistema de diseño]
    C5[C5 Puertos + suites de contrato]
    C6[C6 Outbox + jobs]
    C7[C7 Clock + arnés temporal]
    C8[C8 Entitlements + planes como datos]
    C9[C9 Multi-tenant + roles]
    C10[C10 Notificaciones]
    C11[C11 Auditoría]
    C12[C12 Observabilidad + métricas]
    C13[C13 apps/admin]
    C14[C14 Seguridad y retención]
  end

  R0[R0 Esqueleto que camina<br/>Fase 1]
  R1[R1 Primera clase<br/>Fases 2 y 3]
  R2[R2 Quiz y resultados<br/>Fases 4 y 7]
  R3[R3 Evaluaciones<br/>Fase 12 + 9 mínima]
  R3b[R3b Paleta completa<br/>Fases 5 y 6]
  R4[R4 Lanzamiento abierto<br/>10, 10.1, 8.1, 8.2 grilla, notificaciones, pt-BR]
  R5[R5 Cobro<br/>Fase 8 núcleo + 8.2 suscripciones]
  R6[R6 Equipos e instituciones<br/>Fase 9 + Fase 8 resto]
  R7[R7 IA MCP<br/>Fase 11]
  LTI[Post-MVP: LTI 1.3]

  B0[B0 Trámites y spikes] --> B1[B1 Modelo y registro] --> B2[B2 Motores y adapters] --> R5

  CIM --> R0
  R0 --> R1 --> R2
  R2 --> R3
  R1 --> R3b
  R3 --> R4
  R3b --> R4
  R4 --> R5 --> R6
  R4 --> R7
  R5 -.->|ai.mcp.results pago| R7
  R3 --> LTI
  R6 --> LTI

  C7 -.-> R3
  C7 -.-> B1
  C8 -.-> R4
  C6 -.-> R2
  C10 -.-> R4
  C13 -.-> R4
  C9 -.-> R3
  C11 -.-> R3
```

Lectura: las flechas llenas son "no puede empezar sin"; las punteadas son "acá se completa la funcionalidad de ese cimiento". R3 y R3b son paralelos. R7 puede adelantarse en paralelo a R5–R6 si se acepta que su herramienta de resultados quede detrás del paywall recién en R5.

---

## 5. Construir pensando en lo que viene

Decisiones de diseño tempranas que habilitan fases futuras sin migraciones dolorosas ni refactors. Varias ya están en las specs; la tabla las junta para que nadie las saque "porque todavía no se usan".

| # | Decisión temprana | Release donde se toma | Fase o release que la necesita | Qué evita |
|---|---|---|---|---|
| D1 | `participant.userId` nullable y `liveSession.accountRequired` en el schema de la Fase 1 | R0 | R3 (Fase 12, F12-50) | Migrar la tabla de participantes con datos de pilotos |
| D2 | `presentation.participantLocale` en el schema inicial de `presentation`, con default = idioma efectivo del creador (P-57: se fija al crear) | R0 (hoy está en la migración de la Fase 3) | R1 (I18N.E) | Backfill de las presentaciones creadas en R0 con un valor inventado |
| D3 | Tipo `LocalizedText` (`{ es-419, en, pt-BR? }`) en `contracts` y columna `jsonb` validada | R0 (lo usa el catálogo de features de C8) | R4 (grilla, promociones, plantillas oficiales; P-48) | Dos formas de guardar textos traducibles |
| D4 | **Planes como datos**: tablas `plan`, `gridVersion`, `feature` y el seed del catálogo completo (incluidas las *futuro*) desde el día uno; `plan.saleEnabled` | R0 | R4–R6 (P-62: crear, dividir, fusionar, prender/apagar la venta) | Hardcodear "Free/Pro" en enums que después hay que migrar |
| D5 | Todo lo que se va a cobrar ya llama a `@RequiresFeature` / `useEntitlement` con su key del catálogo | Desde R1 | R5 (cobro) | Recorrer el código para meter paywalls |
| D6 | **Outbox** desde el día uno, con idempotencia por `eventId` | R0 | R2 (exportaciones), R3 (`GradesPublished`, insumo de LTI), R5 (webhooks y comprobantes) | Reescribir los envíos de email y eventos cuando llegue el cobro |
| D7 | `organizationId` en toda raíz de agregado y filtro por organización en el repositorio | R0 | R3, R5, R6 | Fugas entre clientes y backfills |
| D8 | Enum de roles completo en `PresentationAccessPolicy` (dueño, editar, comentar, ver; admin, miembro, miembro lite) | R0 | R3 (Admin del workspace), R6 (colaboración) | Cambiar la firma de la política en cada fase |
| D9 | `QuestionTypeHandler` (Strategy) con registro de tipos y su esquema zod por tipo; tipos futuros registrados como "Pronto" | R1 | R2, R3b, R7 (el MCP crea slides con los mismos handlers) | Un `switch` por tipo repetido en editor, resultados, exportación y MCP |
| D10 | Contenido de la slide serializable e inmutable por versión (copiable como snapshot) | R1 | R3 (la evaluación congela las preguntas al programar), R4 (usar plantilla = copiar), R7 | Snapshot ad hoc para evaluaciones y plantillas |
| D11 | "Renderer de resultados" por tipo (patrón de la Fase 7) y `RESULT_AGGREGATE` por pregunta y sesión | R2 | R3 (reportes), R7 (`get_results_summary`) | Recalcular resultados en cada consumidor |
| D12 | Puntaje por velocidad separado de la corrección (`AnswerMatcher` decide correcto/incorrecto; `ScoringStrategy` decide puntos) y campo `explanation` | R2 | R3 (P-34: la velocidad nunca cuenta para la nota; P-39) | Desarmar el motor del quiz para reutilizarlo en evaluaciones |
| D13 | `ExportKind` como enum extensible del pipeline de exportación | R2 | R3 (`ASSESSMENT_GRADES`) | Un pipeline nuevo para notas |
| D14 | Retención como **política por organización** (dato), no como constante del job | R2 | R3 (P-37, P-58), R6 (`results.custom_retention` *futuro*) | Reescribir `anonymize-participants` |
| D15 | `Clock` como única fuente de tiempo + `OffsetClock` en staging | R0 | R1–R6 | Tests y demos que dependen de esperar |
| D16 | Huso horario en el perfil (P-47) y todas las fechas en UTC en la base | R0 | R3 (ventanas "hora de Madrid"), R5 (prorrateo por día en hora argentina, P-53) | Errores de un día en ventanas y facturas |
| D17 | Identidad de **plataforma** separada de la identidad de cliente (consola con login y 2FA propios) | R0 | R4–R6 (consola, P-61) | Mezclar `PLATFORM_ADMIN` con cuentas de clientes (hoy la Fase 8 propone `account.platformRole`; ver sección 6) |
| D18 | Catálogo de tipos de notificación + preferencias + canales como Strategy | R0 | R2–R6 (P-63) | Un mecanismo de aviso por fase |
| D19 | `planPrice` por plan, línea, moneda y período; `sellerFiscalProfile` versionado | B1 | R5 (P-10, P-11), post-MVP (P-49 responsable inscripto) | Migrar precios o rehacer el cálculo de impuestos |
| D20 | `subscription.billingCountry` y `BillingEngineResolver` (Strategy por país) desde el primer modelo, aunque al principio solo funcione un motor | B1 | R5 (ARS + USD) | Tener que "agregar USD" a un modelo pensado solo en pesos |
| D21 | Namespace único para `voteKey` y `slug` de `/v/{slug}` (P-26) | R0 | Cuando entre el link personalizado | Colisiones entre slugs y claves generadas |
| D22 | Better Auth configurado de forma que pueda actuar como servidor OAuth 2.1 (plugin) sin cambiar de proveedor | R0 (verificación) | R7 (MCP) | Cambiar el `IdentityProvider` para el MCP |
| D23 | Participante como PWA con service worker desde la Fase 1 | R0 | R4 (push del navegador, P-63) | Agregar el service worker a una app ya en producción |
| D24 | `GradesPublished`, `Grade.scaleMax` y `AssessmentRoster` como abstracciones | R3 | Post-MVP (LTI 1.3, P-36) | Rehacer evaluaciones para LTI |
| D25 | Eventos de producto propios (tabla alimentada por outbox) | R0 | Criterios de salida de todos los releases | Decidir a ciegas |

---

## 6. Cambios respecto del plan actual

| # | Cambio | Motivo |
|---|---|---|
| 1 | **Las fases se agrupan en releases** (R0–R7) con criterio de salida medible y público objetivo. Las fases siguen siendo las unidades de especificación | P-64 y el pedido de "fases que vayan sumando valor" |
| 2 | **"Fase 0" pasa de ser solo el sistema de diseño a ser los cimientos C1–C14**, con la distinción estructura / funcionalidad | Varias piezas transversales (outbox, entitlements, auditoría, notificaciones, consola) hoy nacen tarde y obligarían a tocar fases ya terminadas |
| 3 | **`Mailer` se adelanta de la Fase 9 a la Fase 1.** Es una inconsistencia del plan actual: la Fase 1 ya recupera la contraseña por email (F1.1) y la spec de i18n pone los emails de autenticación en la Fase 1, pero el catálogo de puertos introduce `Mailer` en la Fase 9 | Coherencia entre documentos |
| 4 | **`OutboxDispatcher` se adelanta de la Fase 7 a la Fase 1** (la Fase 9 ya tenía un plan B por si la 7 no estaba) | Los emails de la Fase 1 tienen que ser durables; un solo camino durable desde el principio |
| 5 | **Evaluaciones (Fase 12) se adelanta a R3**, justo después de quiz y resultados, sin esperar a 8.1 completa ni a 9 completa. Trae solo lo que consume: rol Admin del workspace y `PresentationAccessPolicy` (de la 9) y `EntitlementPolicy` (esqueleto de C8). **Tensiona** la sección "Depende de" de la spec de Evaluaciones, que lista las Fases 8.1 y 9 enteras; no la modifico | Prioridad de Gabriel (P-31); las dependencias reales son menores que las declaradas |
| 6 | **Entitlements se parte**: esqueleto (catálogo, planes como datos, política, decoradores, dos capas) en R0; la Fase 8.1 completa en R4. Hoy la 8.1 depende de la 7 y llega después de casi todo | Evitar el "retrofit" de paywalls (D5) |
| 7 | **`BlobStorage` se adelanta a R1** (la Fase 10 ya dice que lo introduce la Fase 2 con `POST /api/assets`, pero el catálogo de puertos lo pone en la Fase 7) | Coherencia entre documentos; las imágenes de contenido son de la Fase 2 |
| 8 | **La Fase 10 y la 10.1 van antes del cobro** (R4) y el lanzamiento público sale con una promoción de lanzamiento de la 8.1 | SEO tarda meses; probar entitlements sin plata en juego; que Free no "pierda" cosas de golpe |
| 9 | **La Fase 8 se parte en dos releases** (R5 núcleo con Gratis + Completo; R6 licencias, prorrateo y Net-30), con el **modelo completo** construido en el carril B desde R1 | Cobro simple al principio con modelo completo, como pidió Gabriel |
| 10 | **Carril paralelo de cobro** (B0–B3) que arranca en R0 con trámites y spikes de tiempos externos | Riesgo primero; Paddle, Mercado Pago y ARCA no dependen de nosotros |
| 11 | **Fase 8.2 (consola) se reparte**: esqueleto y beneficios en R0, grilla y promociones en R4, suscripciones y facturación en R5, dividir planes en R6. `apps/admin` entra en la estructura del monorepo | P-61 y P-62 |
| 12 | **Notificaciones (transversal) se reparte**: estructura en R0, campana en R2, email de notas en R3, push y preferencias en R4, menciones en R6 | P-63 "desde el lanzamiento" = R4 |
| 13 | **`presentation.participantLocale` se adelanta a la migración inicial** (hoy en `0003_presentation_mode`) | P-57: se fija al crear; en R0 ya se crean presentaciones |
| 14 | Las Fases 5 y 6 quedan como R3b, **en paralelo** a Evaluaciones y antes del lanzamiento | Son independientes de la 12 y el lanzamiento necesita la paleta completa (la nube es la función más buscada del rubro) |
| 15 | La Fase 11 (MCP) queda al final, con la opción explícita de adelantarla | Depende de casi todo; es barata |

**Tensiones con decisiones que señalo y no cambio:**
- **P-61 vs la spec de la grilla y la Fase 8**: la grilla ubica el panel en `/admin/plans` y la Fase 8 propone `account.platformRole = PLATFORM_ADMIN` en la cuenta de cliente; P-61 pide una app aparte con login propio. La spec de la Fase 8.2 que se está escribiendo debería resolverlo; este plan asume P-61 (D17).
- **P-62 ("Gratis + Completo") vs P-21, P-22, P-38, Net-30 y la grilla inicial** (que hablan de Básico, Pro y Empresas). Este plan las lee como valores por plan que se aplican cuando se dividan los planes en R6.
- **P-42**: con este orden, `pt-BR` se activa con la 10.1 (R4), antes del cobro. Es lo que dice la decisión ("la primera de 8 o 10.1"); lo señalo porque implica marketing en portugués varios meses antes de poder cobrar en Brasil.
- **Dependencias declaradas de la Fase 12** (ver cambio 5).

---

## 7. Riesgos, supuestos y preguntas para Gabriel

### Riesgos principales

| Riesgo | Impacto | Mitigación en este plan |
|---|---|---|
| Tiempo real no escala en aulas reales (redes escolares, proxies, 300+ celulares) | Sin producto | Carga creciente como criterio de salida en R0, R1, R2 y R3b; prueba en una red escolar real en R1; camino de escala ya previsto por puertos |
| Paddle no acepta un vendedor con base en Argentina (P-30 pendiente) | Sin cobro en USD | B0 lo confirma en el primer mes; si falla, R5 sale solo con ARS (ver pregunta 4) |
| Mercado Pago no aprueba "Pagos automáticos" | Dunning menos controlado | Modo `PREAPPROVAL` ya especificado (P-56) |
| Homologación de ARCA y validaciones del contador demoran | R5 se corre | B0 en paralelo a R0 |
| Reembolso condicionado vs derecho de revocación del consumidor en Argentina | Riesgo legal | Validar con abogado en B0 (pregunta 7) |
| Cimientos sobredimensionados demoran R0 | Moral y tiempo | Regla: cada cimiento tiene un consumidor real en R0 o entra apagado con su contrato |
| Nombre y dominio sin definir | Bloquea R4 (SEO, email, consola) | Pregunta 1 |
| R4 demasiado ancho | Lanzamiento tarde | Corte previsto R4a / R4b |
| Datos de alumnos menores en pilotos (R1–R3) | Confianza institucional | C14 desde R0; textos legales para R3 |

### Supuestos

- La secuencia asume que las entrevistas de P-40 terminan antes de empezar R3, de modo que las decisiones D12 llegan validadas.
- Los umbrales numéricos de los criterios de salida (1.000 uniones, 500 en quiz, 500 cuentas, 20 suscripciones) son propuestas para discutir, no compromisos.
- Se asume un único VPS hasta R4; el paso 2 del camino de escala (varias instancias con Redis) se prueba en R1 pero se activa en producción solo si la medición lo pide.
- No estimo duraciones en semanas: el tamaño relativo se ve en la cantidad de criterios por release. Se puede sumar en la iteración 2 si Gabriel lo quiere.

### Preguntas para Gabriel

1. **Nombre y dominio definitivos: ¿cuándo se deciden?**
   - a) Antes de R1, para que los pilotos ya usen el link definitivo. **(Recomendado: el link del piloto queda en los QR impresos, los favoritos y la reputación del email.)**
   - b) Antes de R4 (último momento posible: bloquea SEO, email y consola).
   - c) Lanzar con "Tribu" y migrar después (caro en SEO).

2. **¿Lanzamiento abierto antes del cobro (R4 → R5) o juntos?**
   - a) Separados, con promoción de lanzamiento "Completo gratis hasta tal fecha". **(Recomendado: SEO y adquisición arrancan antes; los entitlements se prueban sin plata; nadie "pierde" nada de golpe.)**
   - b) Juntos: un solo lanzamiento con cobro desde el día uno (menos riesgo de acostumbrar a "gratis", pero R4+R5 se vuelve enorme y el cobro queda en el camino crítico del lanzamiento).

3. **¿Evaluaciones (R3) con las Fases 5 y 6 en paralelo, o en serie?**
   - a) En paralelo (R3 y R3b), con la regla "si hay que elegir, gana R3". **(Recomendado.)**
   - b) Evaluaciones primero y 5 y 6 después (más lento hasta el lanzamiento).
   - c) 5 y 6 primero (la nube es lo más buscado), Evaluaciones después (contradice la prioridad).

4. **Si Paddle no confirma que paga a un vendedor argentino, ¿qué hacemos con USD?**
   - a) R5 sale solo con ARS y USD queda para después, buscando otro *merchant of record*. **(Recomendado: no bloquear el cobro en Argentina por un tercero.)**
   - b) Esperar a resolver USD antes de R5.
   - c) Evaluar ya una alternativa a Paddle en B0, en paralelo.

5. **¿Qué metas fijamos para los criterios de salida?** Propuesta: R0 1.000 uniones; R1 300 votantes simultáneos y 20 clases reales; R2 500 en quiz; R4 500 cuentas en 4 semanas con 25 % de activación; R5 20 suscripciones pagas en el primer mes.
   - a) Aceptar estas como punto de partida y ajustarlas con los datos del piloto. **(Recomendado.)**
   - b) Fijar otras (indicar cuáles).

6. **Métricas de producto (C12): ¿propias o una herramienta?**
   - a) Tabla propia de eventos alimentada por outbox y un tablero en la consola. **(Recomendado: cero infraestructura nueva, alineado con "autoalojado" de P-6, y sin mandar datos de alumnos a terceros.)**
   - b) Una herramienta autoalojada de analítica (más funciones, otro servicio que operar).

7. **Reembolso (F8.6) y la ley de defensa del consumidor de Argentina.** F8.6 permite reembolso dentro de 14 días solo si no se usó en una sesión en vivo; la venta a distancia a consumidores en Argentina tiene derecho de revocación de 10 días y botón de arrepentimiento.
   - a) Consultar a un abogado en B0 y ajustar F8.6 antes de R5 si hace falta. **(Recomendado.)**
   - b) Dejar F8.6 como está.

8. **¿La Fase 9 mínima en R3 alcanza?** (Solo el rol Admin del workspace y la política de acceso; invitar colaboradores y comentarios quedan para R6.)
   - a) Sí. **(Recomendado: es lo único que la Fase 12 consume de la 9.)**
   - b) No: las instituciones piloto necesitan que varios docentes compartan evaluaciones desde R3 (entonces R3 suma F9.1, F9.3 y F9.4).

9. **pt-BR en R4 (por P-42), meses antes de poder cobrar en reales.**
   - a) Activarlo como beta en R4 solo en el sitio y la app, sin campañas para Brasil hasta que el cobro en USD (o BRL) funcione. **(Recomendado.)**
   - b) Esperar a R5 (implica revisar P-42).

10. **MCP (R7): ¿al final o adelantado?**
    - a) Al final, después de R6. **(Recomendado si el foco es instituciones.)**
    - b) En paralelo a R5–R6, como gancho de marketing (barato: 25 criterios).
