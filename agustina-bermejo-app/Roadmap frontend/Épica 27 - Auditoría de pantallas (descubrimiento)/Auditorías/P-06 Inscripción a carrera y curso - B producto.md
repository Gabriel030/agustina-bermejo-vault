# P-06 Inscripción a carrera / curso — Ángulo B (producto → backend)

Base verificada: `origin/develop` (leído con `git show`). Pantallas: `InscripcionCarrera.jsx`, `InscripcionCurso.jsx` (páginas finas, 33 y 25 líneas) y el wizard compartido `InscripcionWizard.jsx` (637 líneas), todo en `frontend/src/features/enrollment/`. Rol: alumno (o aspirante registrado, ver Épica 7). No corrí la app.

## Qué hay hoy
- Carrera, 2 pasos: elegir cohorte (`InscripcionWizard.jsx:364-395`) y "Tus datos y documentos" (DNI frente/dorso/analítico, `:35-39`). Envía `POST /me/program-enrollment-applications` (`useCatalogo.js:59-69`) y después sube 3 documentos uno por uno (`InscripcionWizard.jsx:300-304`). No se cobra nada; si se aprueba, se emite la factura de matrícula.
- Curso, 2 pasos: datos y pago. Sube comprobante de transferencia con `Idempotency-Key` (`InscripcionWizard.jsx:260,285-298`, `useCatalogo.js:72-82`). Backend: `CourseEnrollmentApplicationService.java:64-101`.
- Las páginas solo le pasan al wizard `{id, name}` + pricing (+ cohortes en carrera) (`InscripcionCarrera.jsx:25-31`, `InscripcionCurso.jsx:18-23`). Se descartan el resto de los datos de la carrera y del curso que ya se cargaron en la pantalla.
- Mensajes de error por código: 12 códigos mapeados (`InscripcionWizard.jsx:85-98`); el resto cae en "No pudimos completar la inscripción".

## Qué esperaría el alumno (contraste con 25.D y mercado)
Saber a qué se compromete antes de pagar o subir papeles (cupo, fechas, modalidad, costo total), no volver a cargar documentos que ya subió, no quedar en un estado a medias si se corta la conexión, ver en qué estado quedó la solicitud, y poder retomar. Referencias típicas de portales de ingreso: borrador guardado, aviso de lista de espera, recordatorio de trámite incompleto. No se tomó de fuentes públicas específicas.

## Lista priorizada
| # | Qué | Archivo:línea | Valor | Backend | Esfuerzo | Riesgo | Dependencias |
|---|---|---|---|---|---|---|---|
| 1 | Solicitud de carrera atómica: hoy se crea la solicitud y luego se suben 3 archivos en llamadas separadas; si falla la 2.ª o 3.ª, la solicitud queda PENDING sin documentos y el reintento choca con "Ya tenés una solicitud pendiente" | Front `InscripcionWizard.jsx:282-304`; BE `ProgramEnrollmentApplicationController.java:85-112`, `RequestProgramEnrollmentApplicationService.java:50-75`. Aprobar tampoco verifica documentos (`ApproveProgramEnrollmentApplicationService.java`, sin referencia a documentos) | Muy alto: pérdida de la solicitud real del alumno y secretaría aprobando sin papeles | Falta: aceptar los documentos en el mismo POST (multipart) o validar en `approve` que existan los 3 tipos; en el front, reanudar subida si ya hay solicitud PENDING | M | Datos (solicitudes huérfanas), regresión del contrato multipart | Decisión: ¿se bloquea la aprobación sin documentos? |
| 2 | Reutilizar documentos ya cargados: "Ya tenés tu DNI cargado (12-ago). ¿Usarlo?" en vez de pedirlos de nuevo | BE `GET /me/documents` (`ProgramEnrollmentApplicationController.java:114-119`) y `AddProgramEnrollmentApplicationDocumentService.java:41-47` (un documento por tipo, reemplaza el anterior). Front lo usa solo en `DetalleSolicitud.jsx:59` | Alto: reingreso y segunda carrera | Listo (solo falta que el wizard lo consulte y permita "mantener") | S-M | Bajo; mostrar solo tipo y fecha, nunca la ruta del archivo | Ninguna |
| 3 | Mostrar el resumen de lo que se contrata: duración, modalidad (`teachingMode`), horario (`schedule`), requisitos de admisión (`admissionRequirements`), cierre de inscripción, fecha de inicio, costo total y cuota | BE `CourseResponse.java:8-21` (`schedule`, `teachingMode`, `registrationEnd`, `capacity`, `durationMonths`) y `ProgramResponse` (`totalYears`, `admissionRequirements`, `teachingMode`, `enrollmentFeeAmount`). El wizard recibe solo id y nombre (`InscripcionCurso.jsx:20`) | Alto: es el último paso antes de pagar | Listo (datos ya viajan a la página anterior; falta pasarlos) | S | Ninguno | Modalidad: la pantalla cambia con `teachingMode` (ver abajo) |
| 4 | Aviso de lista de espera / curso lleno antes de pagar: "Cupo lleno: quedás en lista de espera; no se te cobra hasta que haya lugar" | BE `CourseResponse.full` (`:21,23-25`); `CourseEnrollmentService.java:101,181-185` deja la inscripción en `WAITLISTED` sin avisar; pantalla final dice "vas a quedar inscripto" (`InscripcionWizard.jsx:332-333`). Hoy se pide comprobante de pago igual | Muy alto: el alumno paga por un lugar que puede no tener | Parcial: dato `full` listo; falta definir qué pasa con el pago de un WAITLISTED (reembolso diferido, ver memoria de gaps de facturación) y exponer posición en la lista | M | Dinero (módulo de facturación pausado) | Decisión de Gabriel: ¿se cobra en lista de espera? |
| 5 | Elegir comisión/turno por módulo en el curso: el backend lo exige cuando hay más de una (`AmbiguousSectionException`) y acepta `sectionOverrides`; el wizard nunca lo manda y ese error no tiene mensaje propio | BE `CourseEnrollmentService.java:136-157`, `CreateCourseEnrollmentRequest.java` (`sectionOverrides`); front: `grep sectionOverrides frontend/src` sin resultados | Alto: con dos turnos el alumno no puede inscribirse (error genérico) | Parcial: falta un endpoint público de comisiones activas del curso por módulo y término (hay `findActiveSectionsOfModule` interno) | M | Regresión en el contrato de curso; cupos por comisión | Depende de Modalidad (turnos presencial/online) |
| 6 | Borrador y recordatorio: guardar el avance (datos, cohorte, documentos subidos) y avisar "te falta enviar la solicitud" | Estado solo en `useReducer` local (`InscripcionWizard.jsx:128-164`); no hay endpoint de borrador para alumno (sí existe `SaveProspectDraftRequest` para aspirantes) | Medio-alto: conversión | Falta (estado `DRAFT` en la solicitud o reutilizar la mecánica de prospecto) | M-L | Datos personales en borrador | Ítem 1 (solicitud atómica) |
| 7 | Ver el estado después de enviar y recordatorios de vencimiento: factura de matrícula con fecha límite, comprobante rechazado con motivo, acción directa a pagar | BE ya devuelve `admissionInvoice{dueDate,paymentStatus,receiptStatus}` y `rejectionReason` (`ProgramEnrollmentApplicationResponse.java:14-35`, `CourseEnrollmentApplicationResponse.java`). La pantalla final solo manda a "Mis solicitudes" (`InscripcionWizard.jsx:335-337`) | Medio-alto | Listo | S | Ninguno (facturación pausada: solo lectura) | Depende de P-04/DetalleSolicitud |
| 8 | Errores accionables: mensajes para `AdmissionFeeAwaitingPayment`, sección ambigua, configuración incompleta, 429/Retry-After; enlace "Ver mi solicitud pendiente" en vez de texto plano | Mapa `InscripcionWizard.jsx:85-98` no incluye `AdmissionFeeAwaitingPaymentException` (`RequestProgramEnrollmentApplicationService.java:62-64`), `AmbiguousSectionException`, `IncompleteSectionSetupException` | Medio-alto | Listo (códigos ya salen) | S | Ninguno | Q-05 (contrato de errores) |
| 9 | Autoguardado de datos personales sin pisar la cuenta si la solicitud falla: hoy `PUT /me` se ejecuta antes de la solicitud y queda cambiado aunque la inscripción falle | `InscripcionWizard.jsx:266-280` | Medio | Listo (solo orden/estrategia en front) | S | Datos (email/DNI cambiados sin inscripción) | Ninguna |
| 10 | Móvil: cámara directa para documentos (`capture`), progreso de subida, compresión de imágenes antes de enviar (el alumno entra desde el celular) | Comentario en `InscripcionWizard.jsx:30-34` declara `capture="environment"`; peso/compresión no verificado | Medio | Verificar límite de tamaño (`ProspectDocumentUploadLimitTest` existe para prospectos; confirmar el de solicitud) | S-M | Archivos grandes en datos móviles | PWA 25.E |
| 11 | Aceptación de términos y condiciones/reglamento antes de enviar (con versión y fecha) | No existe en el wizard ni en `CreateCourseEnrollmentRequest` | Medio | Falta (campo + registro) | S-M | Legal | Mismo campo que el ítem 5 de Login-B |

## Modalidad de cursada y facturación
- **Modalidad** (Épica 4, spec del 4-nov, nada implementado): `Program.teachingMode` y `Course.teachingMode` ya existen y viajan (`CourseResponse.java:17`). Esta pantalla debería mostrar la modalidad antes de inscribirse y, en HYBRID/online, qué parte requiere asistir; la elección de comisión (ítem 5) cambia según los turnos presencial/online. Hoy no la muestra.
- **Facturación (pausada)**: el curso emite una factura de admisión y exige comprobante (`CourseEnrollmentApplicationService.java:78-101`); la carrera no cobra al enviar. Los ítems 4 y 7 tocan estados de pago: si el módulo está apagado en un instituto, la pantalla debe degradar a "inscripción sin pago" (sin paso Pago). No verificado cómo se comporta hoy con el módulo apagado.

## Top 3 por valor
1. **Ítem 1**: solicitud de carrera atómica y aprobación que exija documentos (hoy un corte de red deja una solicitud sin papeles que además bloquea el reintento).
2. **Ítem 4**: avisar lista de espera y cupo antes de pagar el curso.
3. **Ítems 3 y 5**: resumen de lo que se contrata (datos que el backend ya devuelve) y elección de comisión para cursos con más de una.

## Huecos de backend
- Documentos junto con la solicitud, o validación de documentos al aprobar (ítem 1).
- Endpoint de comisiones elegibles por curso y término (ítem 5).
- Posición en lista de espera y política de cobro en WAITLISTED (ítem 4).
- Estado DRAFT de solicitud de carrera (ítem 6).
- Aceptación de términos (ítem 11).

## Observaciones sin confirmar (leídas, no ejecutadas)
- El flujo de carrera no llama a `requireConfirmedAndActive` en `RequestProgramEnrollmentApplicationService` (sí lo hace el de curso, `CourseEnrollmentService.java:114`), aunque el front mapea `STUDENT_NOT_CONFIRMED`. Confirmar si es intencional.
- Los textos de la pantalla de éxito dicen "vas a quedar inscripto" aun si el estado resultante es `WAITLISTED`.

## Decisiones para Gabriel
1. ¿La aprobación de una solicitud de carrera exige los 3 documentos (ítem 1)?
2. ¿Se cobra el curso cuando no hay cupo (ítem 4) o se admite lista de espera sin pago?
3. ¿Se permite elegir turno al inscribirse en un curso (ítem 5) o lo asigna la secretaría?

## No verificado
No corrí la UI, el backend ni los tests. No leí `Catalogo.jsx`, `DetalleCarrera`/`DetalleCurso` ni `DetalleSolicitud` más allá de lo citado. No consulté `contracts/openapi.json` (el ángulo A cubre eso). El límite de tamaño de archivo de las solicitudes de carrera no se confirmó. No se fusionó con la tabla de la Épica 28 ni se tocó el inventario (los ítems no coinciden con ningún ID existente; queda para quien consolide).
