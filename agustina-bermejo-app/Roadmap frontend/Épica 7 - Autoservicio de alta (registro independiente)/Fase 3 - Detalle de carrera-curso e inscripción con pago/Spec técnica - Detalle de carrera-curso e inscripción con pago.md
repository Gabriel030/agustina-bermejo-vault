---
proyecto: agustina-bermejo-app
tipo: spec técnica
estado: para implementar
---

Ver [[Spec funcional - Detalle de carrera-curso e inscripción con pago]] para
el flujo completo. **Desbloqueada (2026-08-28)** — todas las preguntas de
negocio están resueltas. Depende de [[Spec técnica - Backend, modelo de
precios, mora y becas]] (Épica 8 Fase 1) para `FeeSchedule` (matrícula/cuota)
y `PaymentReceipt` (el modelo de datos del comprobante vive ahí, esta fase lo
consume) — implementar esa fase primero.

# Spec técnica — Detalle de carrera/curso e inscripción con pago

## Contexto verificado

- `Program`/`Course` ya tienen `price` (`BigDecimal`, nullable) —
  `backend/.../entity/Program.java`, `Course.java`. **Esta fase deja de usar
  ese campo tal cual** — el monto real a cobrar (matrícula o cuota) sale de
  `FeeSchedule` (Épica 8 Fase 1), que reemplaza a `price` como fuente de
  verdad de precio. `price` queda como dato legado hasta que se migre o se
  elimine (fuera de alcance de esta fase decidir eso).
- `ProgramEnrollmentApplicationController.solicitar()` (`POST
  /me/program-enrollment-applications`) solo recibe `programId` — no hay
  ningún campo de pago hoy. `agregarDocumento()` (`POST
  .../{id}/documents?type=...`) ya sube archivos vía `FileStorageService`,
  reusable para el comprobante si se generaliza (ver Diseño técnico).
- `CourseEnrollmentService.matricularComoAutoservicio()` (`POST
  /me/course-enrollments`) matricula y otorga rol `ALUMNO` en una sola
  transacción, sin ningún paso de pago — se mantiene sin cambios; el pago se
  agrega **alrededor**, no adentro de esa transacción (ver decisión 3).
- `Invoice`/`Payment` (`entity/Invoice.java`, `Payment.java`) ya existen para
  facturación post-matriculación: `Invoice.status` es
  `PENDING|PARTIALLY_PAID|PAID|OVERDUE|CANCELLED` (`InvoiceStatus.java`, sin
  ningún estado de "revisión de comprobante" todavía), y `Payment` requiere
  `registeredBy` (`Person`, `nullable=false`) — hoy asume que quien carga el
  pago es staff de confianza, no el propio Alumno subiendo un comprobante sin
  revisar. Esto es exactamente lo que impide reusar `Payment` tal cual para
  un comprobante recién subido (ver decisión 1).
- `FileStorageService.store(Long studentId, DocumentType type, MultipartFile
  file)` (`service/FileStorageService.java`) está acoplado a `DocumentType`
  (enum de documentos de alumno: `DNI`, `ANALITICO_SECUNDARIO`, `FOTO`) — no
  sirve tal cual para un comprobante de pago sin extender ese enum con un
  significado que no le pertenece (un comprobante no es un "documento de
  alumno" en el mismo sentido). Se generaliza la firma (ver decisión 2).
- `StudentDocumentResponse`/`ProspectController` confirman el mismo patrón de
  subida ya usado en 3 lugares del proyecto (Prospecto, Solicitud de alta,
  ahora comprobante) — mismo `FileStorageService`, mismas restricciones de
  tipo (`application/pdf`, `image/jpeg`, `image/png`).
- Frontend: `Catalogo.jsx`, `MisSolicitudes.jsx`, `DetalleSolicitud.jsx`,
  `EstadoSolicitudBadge.jsx` ya implementados (Fase 2,
  [PR #24](https://github.com/Gabriel030/agustina-bermejo-app/pull/24)) —
  esta fase los reemplaza/extiende, no arranca de cero. `apiFetch` ya soporta
  `FormData` (fix de la Fase 2, `api/client.js`) — el upload de comprobante
  reusa esa misma Facade sin tocarla de nuevo.
- **Bug de layout corregido en esta misma sesión, ya en `develop`** (o a
  incluir en el primer commit de esta fase si todavía no se mergeó):
  `Sidebar.jsx` tenía `h-full` sobre un contenedor cuyo padre solo define
  `min-h-screen` — un `height:100%` no resuelve contra un `min-height`, así
  que la sidebar quedaba con la altura de su contenido en vez de estirarse a
  pantalla completa. Fix: sacar `h-full`, dejar que el `align-items: stretch`
  por default del flex padre haga el trabajo. Cualquier pantalla nueva de
  esta fase hereda el fix automáticamente (es un cambio en el componente
  compartido, no algo que haya que repetir).
- **Bug de ruteo corregido en esta misma sesión**: `/catalogo` y
  `/mis-solicitudes*` estaban fijas bajo `AutoservicioLayout` sin importar el
  rol del usuario — un Alumno con rol ya asignado perdía su sidebar completo
  al entrar. Fix: `AutoservicioOCapaDelRol` en `AppRouter.jsx` elige el
  `Layout` según si el usuario tiene rol. Esta fase cambia las rutas de
  `/catalogo` a `/catalogo/carreras/:id` y `/catalogo/cursos/:id` — hay que
  mantener el mismo criterio (layout según rol) en las rutas nuevas.

## Decisiones tomadas

1. **`PaymentReceipt` es la entidad definida en Épica 8 Fase 1** — no se
   redefine acá (ver su spec técnica). Resumen: comprobante recién subido por
   el propio Alumno es una AFIRMACIÓN sin confirmar (`PENDING_REVIEW`), nunca
   un `Payment` real (`registeredBy` no-nulo, "cargado por alguien de
   confianza") hasta que Administración/Preceptoría lo aprueba — mismo
   criterio de dominio que ya separa `Prospect` de `Student`.
2. **`FileStorageService.store` se generaliza**: pasa de recibir
   `(Long studentId, DocumentType type, MultipartFile file)` a
   `(Long studentId, String carpeta, MultipartFile file)`, donde `carpeta` es
   hoy `type.name()` para los 3 usos existentes y `"comprobantes"` para
   `PaymentReceipt` — mismo método, sin condicionales nuevos, solo generaliza
   el segundo parámetro. No se crea una clase nueva de storage — sigue siendo
   Responsabilidad Única (guardar bytes, devolver ruta), el enum era un
   acoplamiento accidental, no parte del contrato real del método.
3. **Ni carrera ni curso otorgan acceso hasta que el `PaymentReceipt` se
   aprueba** (decisión revisada — el borrador anterior asumía inscripción
   inmediata para curso, el usuario lo corrigió explícitamente):
   - **Carrera**: el `Invoice` (concepto `MATRICULA`) + `PaymentReceipt` se
     crean en la MISMA request que `solicitar()` — una sola transacción
     nueva `ProgramEnrollmentApplicationService.solicitarConPago(...)` que
     hace las tres cosas (documentos ya subidos antes en pasos previos del
     wizard, esto solo agrupa comprobante + solicitud). La aprobación de la
     solicitud (`aprobar()`, ya existe) se extiende para que, en la MISMA
     transacción, también apruebe el `PaymentReceipt` asociado y cree el
     `Payment` real — una sola decisión, un solo commit.
   - **Curso**: se crea un `Invoice` (concepto `CUOTA_MENSUAL`, la primera) +
     `PaymentReceipt` al confirmar el wizard, pero **`matricularComoAutoservicio()`
     NO se llama todavía** — el `CourseEnrollment` recién se crea cuando el
     `PaymentReceipt` se aprueba (nuevo trigger:
     `PaymentReceiptService.aprobar()` para un receipt de concepto
     `CUOTA_MENSUAL` sin `Payment` previo del mismo `Invoice.student` +
     `Course` dispara la matriculación, reusando
     `CourseEnrollmentService.matricularComoAutoservicio()` sin tocarlo).
     Esto es lo que reemplaza la "solicitud" que carrera sí tiene: para
     curso, el `PaymentReceipt` mismo cumple el rol de "cosa pendiente que
     alguien aprueba", no hace falta una entidad de solicitud nueva.
4. **`FeeSchedule.concept`** (Épica 8 Fase 1) resuelve qué monto corresponde:
   `MATRICULA` para el paso 2 del wizard de carrera, `CUOTA_MENSUAL` (la
   vigente) para el paso único del wizard de curso — nunca se usa
   `Program.price`/`Course.price` directo (ver Contexto verificado).
5. **Catálogo pasa a Composite de 3 tabs** (Strategy ya establecido en el
   proyecto extendido: cada tab es un componente independiente —
   `CatalogoCursos`, `CatalogoCarreras`, `MisSolicitudesTab` — montado según
   la tab activa, en vez de un único componente con `if`s). Buscador y
   paginador son estado local de cada tab (no se comparte entre tabs), server
   query params (`?search=&page=`) para que la URL sea compartible/recargable
   sin perder la página actual — primer caso del proyecto con paginación real,
   documentado para que Épica 8 Fase 2 (grilla de pagos, también paginada) lo
   reuse.
6. **React Query recién ahora, no antes** — esta es la primera pantalla con
   fetch + paginación + invalidación real (subir comprobante invalida la
   lista de "Mis solicitudes") que justifica la dependencia, tal como
   `docs/context/frontend.md` ya anticipaba ("se suma en cuanto haya
   pantallas con listados, mutaciones y necesidad de invalidar cache"). Se
   instala en esta fase, no antes — evita el fetch a mano + invalidación
   manual que ya empieza a repetirse entre `MisSolicitudes.jsx` y el nuevo
   wizard.

## Patrones de implementación

- **Factory Method** (`InvoiceService.aprobarComprobante`): construye el
  `Payment` real a partir de un `PaymentReceipt` aprobado — encapsula la
  regla "un comprobante aprobado se convierte en pago confirmado" en un solo
  lugar, mismo criterio que otras conversiones de "paso previo → entidad
  confirmada" ya usadas en el proyecto.
- **Strategy** (tabs del Catálogo, wizard multi-paso): cada tab y cada paso
  del wizard es su propio componente, seleccionado por estado en vez de un
  componente gigante con ramas condicionales — mismo patrón que
  `RUTAS_POR_ROL` ya aplica al ruteo.
- **State** (wizard de Inscribirme): el wizard tiene pasos con transiciones
  válidas explícitas (Documentación → Pago → Confirmación para carrera; Pago
  → Confirmación para curso) — se modela como una máquina de estados chica
  con `useReducer` (Context + `useReducer` ya es el patrón establecido del
  proyecto para estado que sobrevive varios pasos, ver
  `docs/context/frontend.md`), no un array de `useState` sueltos por paso.

## Diseño técnico

### Backend — entidad

`PaymentReceipt` se define en [[Spec técnica - Backend, modelo de precios,
mora y becas]] (Épica 8 Fase 1) — esta fase la consume, no la redefine.

### Backend — endpoints

**Carrera** — el comprobante viaja en la MISMA request que crea la
solicitud (no hay un `Invoice` "huérfano" esperando a que alguien complete
`solicitar()` después — evita el estado intermedio "pagué pero no mandé la
solicitud" que no tiene sentido de negocio):

```
POST /me/program-enrollment-applications   (multipart, BODY EXTENDIDO respecto de hoy:
                                             programId + el archivo del comprobante en la
                                             misma request — Content-Type multipart/form-data
                                             en vez de JSON, cambio de contrato sobre el
                                             endpoint existente)
```

Al aprobar (`POST /program-enrollment-applications/{id}/approve`, ya
existe): además de lo que ya hace, aprueba el `PaymentReceipt` asociado y
crea el `Payment` real — misma transacción, un solo commit.

**Curso** — mismo criterio, comprobante en la misma request:

```
POST /me/course-enrollments   (multipart, BODY EXTENDIDO: courseId + sectionOverrides + comprobante)
```

`matricularComoAutoservicio()` deja de llamarse acá — en su lugar se crea el
`Invoice`(`CUOTA_MENSUAL`)+`PaymentReceipt` en estado `PENDING_REVIEW`
directo, sin matricular todavía. Nuevo endpoint de aprobación específico
para este caso (curso no tiene una "solicitud" que alguien decida, el
`PaymentReceipt` es lo único que se aprueba):

```
POST /payment-receipts/{id}/approve   (staff — si el receipt es de una inscripción a
                                        curso todavía sin matricular, dispara
                                        matricularComoAutoservicio() en la misma
                                        transacción; si es de una matrícula de carrera
                                        o una cuota regular, solo crea el Payment)
POST /payment-receipts/{id}/reject    (staff, con motivo — reintentos ilimitados:
                                        el Alumno sube un PaymentReceipt nuevo sobre
                                        el mismo Invoice)
GET  /payment-receipts?status=PENDING_REVIEW   (bandeja de Administración)
```

**Estado visible para el Alumno** — `ProgramEnrollmentApplicationResponse` y
la respuesta de "mis inscripciones a curso" (a definir el DTO exacto al
implementar) exponen el estado combinado solicitud+pago como un único
campo de UI (`"Solicitado"`/`"En Revisión"` mientras el `PaymentReceipt`
está `PENDING_REVIEW`, `"Inscripto"`/`"Aprobado"` cuando se aprobó,
`"Rechazado"` con motivo si se rechazó) — nunca dos estados separados que el
frontend tenga que combinar a mano.

### Frontend — rutas nuevas (`AppRouter.jsx`)

```
/catalogo                        → tabs Cursos | Carreras | Mis solicitudes (reemplaza el Catálogo de Fase 2)
/catalogo/carreras/:id           → Detalle de carrera (nuevo)
/catalogo/cursos/:id             → Detalle de curso (nuevo)
/mis-solicitudes/:id             → Detalle de solicitud (ya existe, se mantiene igual)
```

Todas siguen bajo `AutoservicioOCapaDelRol` (mismo criterio que ya corrige el
bug de esta sesión).

### Frontend — componentes nuevos

```
src/
  pages/
    Catalogo.jsx                    # MODIFICADO: pasa a shell de 3 tabs
    DetalleCarrera.jsx               # nuevo
    DetalleCurso.jsx                 # nuevo
  components/
    catalogo/
      TabCursos.jsx | TabCarreras.jsx | TabMisSolicitudes.jsx
      Buscador.jsx | Paginador.jsx    # genéricos, reusables por Épica 8 Fase 2
      WizardInscripcion.jsx           # State machine (useReducer), pasos por tipo (carrera/curso)
      PasoDocumentacion.jsx | PasoPago.jsx
```

## Observabilidad

Sin logging de cliente nuevo (mismo criterio que Fase 2). En backend: un
`PaymentReceipt` rechazado o aprobado debería loguearse en `INFO` con
`studentId`/`invoiceId`/`reviewedBy` — mismo nivel que ya usa
`AuthService` para eventos de negocio relevantes (ej. token de recuperación
de password) — para que alguien de soporte pueda reconstruir la secuencia sin
tener que leer la base directo.

## Tests

- **Backend, unitario/integración**: `PaymentReceiptServiceTest` — subir
  comprobante, aprobar (crea `Payment` real con el monto correcto), rechazar
  (con motivo, no crea `Payment`), reintentar tras rechazo.
- **Frontend, componente**: `WizardInscripcion.test.jsx` — transiciones de
  estado válidas (no se puede confirmar sin completar el paso de pago),
  wizard de carrera pide documentación + pago, wizard de curso pide solo pago.
- **Frontend, integración (crítico)**: flujo completo carrera — Catálogo →
  detalle → Inscribirme → subir 3 documentos + comprobante → confirmar → ver
  "Solicitado" en tab Mis solicitudes y en la card del Catálogo (sin rol
  `ALUMNO` todavía) → (simulando aprobación de staff) → ver "Aprobado"/
  acceso real. Flujo completo curso — Catálogo → detalle → Inscribirme →
  comprobante → confirmar → ver "En Revisión" (sin rol `ALUMNO`, sin
  `CourseEnrollment`) → (simulando aprobación) → ver "Inscripto"/acceso real.
- **Responsive**: verificación manual en viewport mobile (375px) de Catálogo
  (tabs + buscador + grid de cards) y de los 2 detalles — primera vez que se
  audita esto explícitamente, no hay tests automatizados de layout todavía en
  el proyecto (fuera de alcance agregar esa infraestructura acá).

## Alcance explícito

**Entra**: Catálogo con tabs/buscador/paginador, 2 pantallas de detalle,
wizard de inscripción con pago (carrera y curso), gating de acceso hasta
aprobación del `PaymentReceipt` en ambos flujos, endpoints extendidos de
solicitud/inscripción + aprobación, responsive en las pantallas nuevas.

**Depende de** (implementar primero): [[Spec técnica - Backend, modelo de
precios, mora y becas]] (Épica 8 Fase 1) — `FeeSchedule` y `PaymentReceipt`.

**No entra**: grilla de pagos completa del Alumno para cuotas regulares
posteriores a la primera (Épica 8 Fase 2 — esta fase solo resuelve
matrícula/primera cuota), video real, bandeja de Administración para revisar
comprobantes como pantalla completa (se expone el endpoint, la pantalla
puede resolverse junto con Épica 3 Fase 3 o acá — a confirmar al
implementar).

## Verificación

- `./mvnw test` en verde, incluyendo `PaymentReceiptServiceTest` nuevo.
- `npm run test` en verde, incluyendo los tests de wizard e integración
  nuevos.
- Manual: flujo de carrera y de curso de punta a punta contra el backend
  real, más verificación visual en viewport mobile de las 3 pantallas nuevas
  (Catálogo, Detalle de carrera, Detalle de curso).
- Karate + Bruno para los endpoints nuevos de `PaymentReceipt`, siguiendo la
  misma convención de backfill ya establecida en el proyecto (feature nueva
  bajo `karate/`, colección nueva bajo `qa/bruno/`).
