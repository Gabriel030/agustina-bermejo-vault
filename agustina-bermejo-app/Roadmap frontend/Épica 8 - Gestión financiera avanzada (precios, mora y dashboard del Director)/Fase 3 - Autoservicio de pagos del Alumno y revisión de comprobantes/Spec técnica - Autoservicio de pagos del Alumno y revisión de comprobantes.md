---
proyecto: agustina-bermejo-app
tipo: spec técnica
estado: bloqueada por Fase 1 y por preguntas abiertas de negocio
rama base: la que integre la Fase 1 de esta épica (modelo de precios, mora y becas)
---

# Spec técnica — Autoservicio de pagos del Alumno y revisión de comprobantes

Ver también: [[Spec funcional - Autoservicio de pagos del Alumno y revisión de
comprobantes]]. **No implementar todavía** — depende de la Fase 1 y de las
preguntas abiertas de negocio (QR dinámico vs. estático, reintentos, SLA de
revisión).

## Contexto verificado

- `entity/Student.java:23-27` — `Student` tiene `List<CourseEnrollment>` y
  `List<ProgramEnrollment>` — confirma que un alumno puede tener más de una
  carrera activa en simultáneo, sustento real del selector de carrera que pide
  la spec funcional.
- `controller/MeInvoiceController.java:31-47` — ya existen `GET /me/invoices`,
  `GET /me/invoices/debt-summary`, `GET /me/payment-standing`, todos resolviendo
  el `Student` desde el JWT vía `CurrentStudentService` (nunca un id de la URL,
  mismo criterio a mantener acá). Ninguno pagina ni filtra por estado hoy.
- **Patrón de upload ya existente, a reusar sin reinventarlo**:
  `service/FileStorageService.java:37` (`store()`) valida `contentType` contra
  una whitelist (`application/pdf`, `image/jpeg`, `image/png`, líneas 25-29),
  guarda el archivo en filesystem local bajo `uploadsDirectory/students/{id}/`
  (líneas 43-48) y devuelve la ruta relativa — **no** hay blob/LOB en base ni S3.
  `application.properties:47-48` limita `max-file-size`/`max-request-size` a
  5MB (límite global de Spring, no por endpoint). Rechazo de tipo no soportado:
  `exception/UnsupportedFileTypeException.java`.
- **Patrón de entidad de documento, a reusar como modelo para el comprobante**:
  `entity/StudentDocument.java:14-33` — `id`, `student` (`ManyToOne`,
  `OnDelete CASCADE`), `type` (enum), `filePath` (`nullable=false`, solo ruta,
  no binario), `uploadedAt`. No guarda `contentType` ni `size` como campos
  propios (los infiere del archivo si hace falta).
- **Endpoint de referencia para "el propio Alumno sube un documento"**:
  `controller/ProgramEnrollmentApplicationController.java:67-69` —
  `POST /me/program-enrollment-applications/{id}/documents`, valida
  ownership antes de delegar al service. Mismo patrón de URL (`/me/...`) a
  seguir para el comprobante de pago.
- `service/ProgramEnrollmentApplicationService.java:86-89` documenta
  explícitamente que la lógica de "reemplazar documento existente" está
  duplicada a propósito entre dos servicios, con la decisión de unificar recién
  si aparece un tercer caso — **este comprobante de pago sería ese tercer caso**,
  vale la pena evaluar extraer un `DocumentUploadService` genérico en vez de
  duplicar por tercera vez (a decidir al implementar, no ahora).

## Decisiones tomadas

- **El comprobante se modela como una entidad nueva, `PaymentReceipt`, no como
  un campo más de `Payment`** — porque tiene un ciclo de vida propio
  (`PENDIENTE_REVISION` → `APROBADO`/`RECHAZADO`) independiente del `Payment` en
  sí: un `Payment` solo se crea cuando el comprobante se aprueba (mismo momento
  y mismo actor —Administración— que hoy ya registra el pago a mano vía
  `PaymentService.registrarPago`, no se cambia ese flujo, se le agrega un
  originador nuevo).
- **Se reusa `FileStorageService` tal cual existe** — mismo whitelist de tipos,
  mismo filesystem local, mismo límite de 5MB. No se introduce ningún storage
  nuevo (S3, etc.) para esta fase.
- **La notificación a Administración de "hay un comprobante nuevo" es un evento
  de dominio in-process** (`ApplicationEventPublisher`/`@EventListener`),
  coherente con la decisión ya tomada en la Fase 1 de no introducir colas
  externas.
- **El reintento reusa el mismo `PaymentReceipt` lógicamente asociado a la
  misma cuota** (Sugerencia de producto adoptada) — un rechazo no borra el
  registro, lo deja en estado `RECHAZADO` con motivo, y el Alumno sube un
  comprobante nuevo que crea una fila nueva de `PaymentReceipt` para la misma
  `Invoice`, preservando el historial completo de intentos (se lista, no se
  sobreescribe).

## Patrones de implementación

- **`PaymentReceipt` como Entity con máquina de estados simple** (táctico DDD):
  `PENDIENTE_REVISION` → `APROBADO` | `RECHAZADO`, sin transiciones adicionales
  — no amerita un patrón `State` de GoF completo (con clases por estado) porque
  solo hay una transición posible por rama, sin comportamiento condicional
  complejo asociado a cada estado; un enum + validación en el service alcanza.
- **Reuso de `FileStorageService` como Strategy implícita ya existente** — no se
  crea una abstracción nueva, se inyecta el mismo servicio que ya usan
  `ProspectService`/`ProgramEnrollmentApplicationService`.
- Se evalúa, **sin decidir todavía**, extraer un `DocumentUploadService` genérico
  que unifique la lógica hoy duplicada de "reemplazar documento existente" entre
  `ProspectService`, `ProgramEnrollmentApplicationService` y este
  `PaymentReceiptService` nuevo — el propio código ya señaló que el tercer caso
  sería el trigger para hacerlo (`ProgramEnrollmentApplicationService.java:86-89`).
  Decisión de implementación, no de esta spec.

## Diseño técnico (borrador, sujeto a la Fase 1 y a las preguntas abiertas)

**Entidad nueva**: `PaymentReceipt` — `id`, `invoice` (`ManyToOne`), `student`
(`ManyToOne`, redundante con `invoice.student` pero evita un join extra en
queries de "mis comprobantes"), `filePath`, `montoDeclarado`, `fechaDeclarada`,
`referenciaOperacion` (texto libre, últimos dígitos/nº de operación —
Sugerencia de producto adoptada), `status`
(`PENDIENTE_REVISION`/`APROBADO`/`RECHAZADO`), `motivoRechazo` (nullable),
`uploadedAt`, `reviewedBy` (`Person`, nullable), `reviewedAt` (nullable).

**Endpoints nuevos**:
- `POST /me/invoices/{id}/receipts` (multipart, mismo patrón que
  `ProgramEnrollmentApplicationController:67`) — el Alumno sube el comprobante
  para una factura propia. Rechaza con 409 si ya existe un `PaymentReceipt`
  `PENDIENTE_REVISION` para esa `Invoice` (regla de "no duplicar mientras está
  en revisión").
- `GET /me/invoices?page=&size=&status=` — grilla paginada con filtro, sobre el
  `GET /me/invoices` ya existente (hoy no pagina ni filtra).
- `GET /me/program-enrollments/{id}/billing-summary?year=` (o similar) — tabla
  mensual por carrera; nombre exacto a definir contra el modelo final de
  `FeeSchedule`/`BillingPeriod` de la Fase 1.
- `GET /payment-receipts?status=PENDIENTE_REVISION` — bandeja de Administración,
  `@PreAuthorize("hasRole('ADMINISTRATIVO')")`.
- `POST /payment-receipts/{id}/approve` — crea el `Payment` correspondiente
  (reusa `PaymentService.registrarPago` internamente) y marca el receipt
  `APROBADO`.
- `POST /payment-receipts/{id}/reject` (body con `motivo`, obligatorio —
  Sugerencia de producto adoptada) — marca `RECHAZADO`, no toca `Invoice`.

**Frontend**: sección "Pagos" nueva en el autoservicio del Alumno — grilla
paginada con filtro de estado, selector de carrera + tabla mensual (semáforo de
color con al menos 4 estados, incluyendo "en revisión" visualmente distinto de
"pendiente" — Sugerencia de producto adoptada), modal/flujo de pago (datos de
transferencia o QR, upload de comprobante + campos estructurados). Extensión de
[[Spec - Administrativo, facturación]] (Épica 3, Fase 3) con la bandeja de
revisión de comprobantes — a definir si es una pestaña nueva de esa misma
pantalla o una pantalla separada, dado que esa spec ya la describe como "la
pantalla más densa del sistema" y agregar una bandeja más puede requerir
repensar el layout.

## Observabilidad

Alta/aprobación/rechazo de `PaymentReceipt` logueada en `INFO` con actor,
`invoiceId` y resultado — mismo criterio que la Fase 1 para dinero real. El
`reviewedBy`/`reviewedAt` en la propia entidad ya cubre la auditoría de "quién
aprobó qué" mencionada en el research (comprobantes de pago son un vector de
fraude conocido si no queda trazabilidad).

## Tests

- Karate: Alumno sube comprobante → factura pasa a `PENDIENTE_REVISION`; intenta
  subir un segundo comprobante sobre la misma factura mientras la primera sigue
  pendiente → 409; Administración aprueba → factura refleja el pago como si lo
  hubiera cargado a mano (mismo criterio que ya verifica `facturacion.feature`);
  Administración rechaza con motivo → factura vuelve a estado pagable, el motivo
  es visible para el Alumno vía `GET /me/invoices/{id}` (o el endpoint que
  corresponda).
- Autorización: un Alumno no puede subir comprobante para la factura de otro
  Alumno (ownership vía `CurrentStudentService`, mismo criterio que
  `MeInvoiceController` ya usa); Preceptor no tiene acceso a la bandeja de
  revisión (coherente con decisión 14 ya establecida para todo el módulo de
  facturación).
- Reusar la infraestructura de multipart ya cubierta en Karate para
  `Gestion de personas` (`multipart file file = { value: ..., filename: ...,
  contentType: ... }`) para el upload del comprobante.

## Alcance explícito

Entra: upload de comprobante por el Alumno, bandeja de revisión de
Administración, aprobar/rechazar con motivo, grilla paginada, tabla mensual por
carrera. No entra (quedan como "a evaluar" en la spec funcional): detección de
duplicados por hash, SLA/notificación activa, plazo de gracia post-rechazo,
vista de lote para Administración — se revisan como iteración siguiente una vez
que el flujo base esté funcionando.

## Verificación

- `./mvnw test` completo en verde, incluyendo Karate nuevo de esta fase.
- Verificación manual: subir un comprobante como Alumno, confirmar que la cuota
  pasa a "en revisión"; aprobarlo desde Administración, confirmar que la cuota
  queda pagada; rechazar uno con motivo, confirmar que el Alumno lo ve y puede
  reintentar.
