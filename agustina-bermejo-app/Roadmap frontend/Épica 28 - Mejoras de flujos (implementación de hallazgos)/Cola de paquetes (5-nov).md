---
proyecto: agustina-bermejo-app
tipo: cola de paquetes
fecha: 2026-11-05
origen: Épica 28, secciones 3.9, 3.10 y 6 (decisiones D-L2-xx, D-L3-xx, Q1..NOT del 4-nov)
estado: propuesta para aprobar, nada lanzado
---

# Cola de paquetes (5-nov)

Convierte las decisiones ya tomadas de [[Épica 28 - Mejoras de flujos (implementación de hallazgos)]] en paquetes lanzables. Reglas (Definition of Ready): hasta 100k tokens por paquete, entrega algo observable, rebanada vertical, tests listados, sin decisión pendiente. Máximo 2 agentes con Maven a la vez. Mismo agente para las correcciones de su PR.

Contrato de cada paquete: leer solo su sección de este archivo, el protocolo y la checklist de lecciones; CI local completa antes del PR (incluye `ModulePatternRulesTest`, Karate, `OverloadProtectionIT`, lint); PR contra `develop`.

## 0. Ya está hecho en `develop` (verificado en el repo el 5-nov, no relanzar)
| Ítem | Dónde |
|---|---|
| V-15 editar aviso con `notify` (back y front: `AvisoEditar.jsx:94`) | #518 y commit `cb197b80` |
| DC-09 backend de corrección el mismo día (V178, tabla `attendance_correction`) | #516 (`75b2c938`). Falta el FRONT: paquete P28-02 |
| A-01 asignaciones de personal y E-01 estado de cuenta | #514, #517 |
| Choque de docente bloqueante (`INSTRUCTOR_SCHEDULE_CONFLICT`, D-L3-17) | #533 |
| Períodos para Administrativo y Director (D-L3-18) | #532 |
| Feriados: bloqueo de períodos sin feriados y `POST/DELETE /holidays`, alerta del año siguiente (D-L3-15) | #534, #535. Falta la pantalla de feriados del Administrativo (no estaba en el pedido; ver sección 5) |
| Botones de constancias en Mis carreras (MC-07) | #531 |
| Vista previa de curso sin pago (IA-08, backend) | #529 |
| Preferencias de notificación que se respetan y ocultar eventos sin emisor (NOT) | #522, #530 |
| Disponibilidad y ocupación de aula, turno e identificador de comisión | #524 a #527 |

Último Flyway en `develop`: **V179**. Cada paquete con migración toma el siguiente número libre AL MOMENTO de abrir el PR (`git fetch` y mirar `origin/develop` y `origin/master`); nunca dos paquetes con migración abiertos con el mismo número.

## 1. Carriles (qué no puede correr en paralelo)
| Carril | Paquetes (en orden) | Por qué serial |
|---|---|---|
| ASIS (asistencia) | P28-05, P28-07, P28-06 | Mismos servicios de `attendance/`, mismas pantallas `SolicitudesAsistencia.jsx` y `DocenteTomarAsistencia.jsx`, posible Flyway |
| ASIS-FE | P28-02, luego P28-06 (parte front), luego mockups de DC-05/DC-08 | Todos tocan `DocenteTomarAsistencia.jsx` |
| ALUMNOS | P28-12, P28-09, P28-10, P28-11 | Mismo `ProspectController`, `Student`, `PadronAlumnos.jsx`, `DatosPersonalesTab.jsx`, `routes.jsx` de identity |
| INDEPENDIENTES | P28-01 (graduation), P28-03 y P28-04 (Mis comisiones), P28-08 (announcement) | No comparten archivos con otros carriles |

Slots de Maven sugeridos para arrancar: P28-01 + P28-12; después de cada merge entra el siguiente de su carril. Los de solo front (P28-02, P28-03) no consumen slot de Maven (Vitest con 2 workers).

---

## 2. LANZABLES YA (en este orden)

### P28-01 Regla de "regular" en constancias (D-L1-08)
- **Back + copy front mínimo. Maven: sí. Tamaño: S (~35k).** Sin dependencias.
- **Qué entrega:** la constancia de alumno regular (`CertificateService.issueRegularCertificate`, hoy chequea cursada activa y `hasOverdueDebt`) pasa a exigir también estar al día con la asistencia: se rechaza si el alumno está libre (o supera el máximo de inasistencias) en alguna cursada activa de esa carrera. Los pagos quedan como están: con facturación apagada no hay deuda y el administrativo valida a mano al recibir la solicitud; cuando vuelva billing el chequeo de deuda ya está en su lugar (sólo se verifica con test que apagado no bloquea).
- **Área:** `graduation/service/CertificateService.java`, lector de riesgo `attendance/api/AttendanceRiskReader`, `CertificateNotEligibleException` (mensaje por código), `frontend/src/features/workspace/components/CertificateActions.jsx` (mostrar el motivo).
- **Tests:** regular al día emite PDF; libre en una cursada activa lanza `CertificateNotEligibleException` con motivo de asistencia; sin cursada activa sigue bloqueando; deuda vencida sigue bloqueando; módulo de facturación apagado no bloquea por pagos; front muestra el motivo por código (Vitest).
- **Conflicto:** ninguno relevante. Supuesto declarado (no bloquea): "al día con la asistencia" = no estar libre en ninguna cursada activa de la carrera; si Gabriel prefiere otra lectura se ajusta en la revisión.

### P28-02 Corrección de asistencia el mismo día, front (DC-09, D-L2-01)
- **Front. Maven: no. Tamaño: S-M (~50k).** Backend ya mergeado (#516).
- **Qué entrega:** en Tomar asistencia el docente puede cambiar su propio registro hasta las 23:59 del día (queda auditado); pasado el día, el botón ofrece "Pedir modificación" (circuito existente). Mensaje de error por código si el backend rechaza.
- **Área:** `features/attendance/pages/DocenteTomarAsistencia.jsx`, hooks de asistencia, contrato en `openapi.json` (leer el endpoint de #516; no hay que regenerar nada).
- **Tests (Vitest):** la celda de un registro de hoy es editable y manda la corrección; un registro de otro día muestra "Pedir modificación"; error del backend por código; conserva el borrador local de V-14.
- **Conflicto:** carril ASIS-FE (`DocenteTomarAsistencia.jsx`). Debe mergear antes de P28-06 front.
- **Diseño:** reutiliza el control de estado existente; el ux-advisor lo revisa inline en la conversación, sin mockup nuevo (el backlog lo marca "No").

### P28-03 Quitar el KPI engañoso "Días para el vencimiento" (V-16, parte 1)
- **Front. Maven: no. Tamaño: S (~25k).** Sin dependencias.
- **Qué entrega:** Mis comisiones deja de mostrar un contador que en realidad es "días hasta el inicio de cursada de comisiones en borrador" (`lib/comisiones.js:48`, función `diasHastaInicioDeCursadaMasProximo`). Se elimina la card y la función; el espacio lo ocupa lo que ya hay.
- **Tests:** la página ya no renderiza el KPI; test de `lib/comisiones` actualizado.
- **Conflicto:** `Mis comisiones` y `lib/comisiones.js`; P28-04 se apoya en esto (serial).

### P28-04 Plazo de la configuración de evaluación y alerta real (V-16, parte 2, D-L2-04)
- **Back + front. Maven: sí. Flyway: sí (setting por instituto). Tamaño: M (~80k).** Depende de P28-03 y del mecanismo de configuración por instituto que usó #524 para los rangos de turno (reutilizarlo; si no es reutilizable, el agente lo reporta antes de crear otro).
- **Qué entrega:** la configuración de evaluación de una comisión vence a los N días del inicio del período; N configurable por instituto (15 por defecto, lo edita el Director como el resto de la configuración). Mis comisiones muestra una alerta "Tenés que completar la configuración antes del dd/mm" y "vencida" con la comisión resaltada; `TeachingSectionResponse` expone `evaluationConfigDeadline`.
- **Tests:** plazo calculado con N por defecto y con N configurado; comisión con config aprobada no alerta; vencida alerta; configuración inválida (N<=0) rechazada; contrato OpenAPI regenerado; front muestra los tres estados (por vencer, vencida, completa).
- **Conflicto:** `TeachingSectionResponse` (DC-02 futuro), `Mis comisiones`. Serial con P28-03.

### P28-05 Ventana de justificación de inasistencias (D-L2-13)
- **Back + front. Maven: sí. Flyway: sí. Tamaño: M (~75k).** Depende de los feriados (#534, ya mergeado) para contar días hábiles.
- **Qué entrega:** plazo configurable por instituto (5 días hábiles por defecto, contados desde la fecha de la clase). El alumno que justifica fuera de plazo recibe un error claro por código; en Solicitudes de asistencia el preceptor ve "fuera de plazo" en la fila y puede aprobar igual como excepción con motivo obligatorio (queda en el registro). El alumno ve el plazo restante al justificar.
- **Área:** `attendance/usecase/attendance/JustifyAttendanceService`, `ApproveAttendanceJustificationService`, config de instituto, `SolicitudesAsistencia.jsx`, pantalla de justificar del alumno (`AlumnoMateriaDetalle`).
- **Tests:** dentro del plazo se acepta; vencido por día hábil exacto (borde), con feriado en el medio y con fin de semana; fuera de plazo rechazado para el alumno; excepción del preceptor exige motivo y lo guarda; configuración por instituto distinta de 5; front muestra plazo y la etiqueta.
- **Conflicto:** carril ASIS (serial con P28-07 y P28-06).

### P28-06 Riesgo gradual al tomar asistencia (DC-06, D-L2-05)
- **Back + front. Maven: sí (cambio mínimo). Tamaño: S-M (~55k).** Depende de P28-02 en el front (mismo archivo) y de P28-07 si ambos cambian DTO de asistencia (serial).
- **Qué entrega:** por fila al pasar lista el docente ve "3 de 5 faltas permitidas" y el porcentaje, en vez del booleano; el roster agrega `maxAbsences` / `remainingAbsences`. El docente ve solo el riesgo de asistencia de sus comisiones (nunca el de deserción; D-L2-05).
- **Tests:** el roster devuelve el límite correcto con cómputo de JUSTIFIED sin contar como falta y LATE según regla vigente; un docente no ve comisiones ajenas (403); sin riesgo de deserción en el DTO; Vitest de la fila con 0, a medias y al límite; contrato OpenAPI regenerado.
- **Conflicto:** `RosterEntryResponse` (lo reusa DC-05 de la sección 4) y `DocenteTomarAsistencia.jsx`.

### P28-07 Motivo obligatorio al rechazar una corrección de asistencia (MS-05, D-L2-12 parte 1)
- **Back + front. Maven: sí. Flyway: sí. Tamaño: M (~75k).** Serial con P28-05.
- **Qué entrega:** al rechazar una solicitud de corrección el preceptor escribe un motivo (obligatorio); el docente lo ve en la notificación y en su solicitud.
- **Tests:** rechazo sin motivo da 400 por código; motivo guardado y devuelto en el DTO; la notificación al docente lo incluye; aprobar no exige motivo; front bloquea el botón sin motivo y muestra el motivo en el docente.
- **Conflicto:** `AttendanceChangeRequest`, `SolicitudesAsistencia.jsx`, notificaciones (respetar #522: el rechazo es un evento operativo con preferencia).

### P28-08 Email para avisos urgentes (AV-07, D-L2-09 parte 1)
- **Back (+ texto front). Maven: sí. Tamaño: M (~60k).** Usa outbox y el circuit breaker de correo (24.5 PR2).
- **Qué entrega:** un aviso marcado urgente llega también por email a los destinatarios, sin importar la preferencia (los críticos ignoran la preferencia; la pantalla de preferencias lo dice). Los no urgentes no cambian (siguen sólo en la campana hasta P28-15).
- **Tests:** urgente genera correo por outbox para cada destinatario; no urgente no genera correo; el envío respeta el circuit breaker abierto (queda para reintento); aviso programado urgente dispara al salir; el texto de la pantalla de preferencias.
- **Conflicto:** módulo `announcement` y `NotificationPreferences` (#530). Independiente de los demás.

### P28-12 Endpoint de personal para altas de prospectos y alta de Director (D-L3-08, D-L3-09, V-32)
- **Back + front. Maven: sí. Flyway: sí (autor del alta). Tamaño: M (~80k).** Sin dependencias; abre el carril ALUMNOS.
- **Qué entrega:** `POST /prospects` público se queda sólo para la autoinscripción; se crea un endpoint de personal (`@PreAuthorize` PRECEPTOR, ADMINISTRATIVO, DIRECTOR) con límite de pedidos y auditoría de quién dio de alta (`createdBy`, fecha). El wizard Nuevo alumno usa el endpoint nuevo; los demás endpoints de prospectos suman DIRECTOR; el Director ve el botón "Nuevo alumno" y entra a la ruta (hoy `routes.jsx:27` lo redirige a no-autorizado).
- **Tests:** el endpoint de personal exige rol y devuelve 403 a ALUMNO/DOCENTE; límite de pedidos (429 con `Retry-After`); el alta guarda autor; el público sigue funcionando para autoinscripción; Director completa el wizard (Vitest + IT); `OverloadProtectionIT` y ArchUnit/Modulith OK; OpenAPI regenerado.
- **Conflicto:** `ProspectController/Service`, `NuevoAlumno.jsx`, `PadronAlumnos.jsx`, `routes.jsx` de identity. Primero del carril ALUMNOS.

### P28-09 Baja con motivo y fechas de alta y baja del alumno (D-L3-04)
- **Back + front. Maven: sí. Flyway: sí (aditiva, columnas nulas con backfill de demo). Tamaño: M (~70k).** Serial detrás de P28-12.
- **Qué entrega:** el alumno tiene fecha de alta, fecha de baja y motivo; dar de baja exige motivo (sólo Administrativo y Director); la pestaña Bajas del padrón muestra fecha y motivo (el motivo sólo lo ve Director y Administrativo); se corrige el filtro de `ListStudentsService` para que Bajas no oculte prospectos (V-24).
- **Tests:** baja sin motivo da 400 por código; fecha de baja guardada; alta registra la fecha; preceptor no ve el motivo (DTO por rol); migración no rompe datos existentes; Bajas lista bajas y prospectos dados de baja; Vitest de la tabla.
- **Conflicto:** `Student`, `StudentResponse`, `PadronAlumnos.jsx`, `DatosPersonalesTab.jsx`. Es base de P28-10.

### P28-10 Reactivar alumno dado de baja (PAD-07, D-L3-01)
- **Back + front. Maven: sí. Flyway: no. Tamaño: M (~60k).** Depende de P28-09.
- **Qué entrega:** Administrativo o Director reactivan un alumno desde la pestaña Bajas o su legajo, con motivo obligatorio; el alumno vuelve sin inscripciones previas y la reactivación no toca facturación. Desaparece el texto "no se puede deshacer" (`DatosPersonalesTab.jsx:143`).
- **Tests:** reactivación con motivo ok; sin motivo 400; preceptor 403; el estado vuelve a activo y la baja queda en el historial; no reactiva inscripciones; no genera cargos ni facturas (test con módulo de facturación encendido y apagado); reactivar un alumno ya activo da 409 por código; Vitest del diálogo.
- **Supuesto declarado (pregunta no bloqueante Q7):** "vuelve sin deuda" se implementa como "la reactivación no crea ni cancela nada de facturación".

---

## 3. BLOQUEADOS POR DECISIÓN
| Paquete | Entrega | Back/Front, Maven, tamaño | Falta decidir |
|---|---|---|---|
| **P28-11 Editar datos del alumno** (LEG-03, D-L3-03) | `PUT /students/{id}` para Administrativo y Director; email y DNI con confirmación y auditoría (`ContactChangeRecorder`); formulario en el legajo | Ambos, Maven, L (~95k, partir en dos PR si el primer reporte pasa de 80k). Detrás de P28-09 en el carril | **Q3** |
| **P28-13 Nota final de mesa por el docente del tribunal y corrección** (MS-02 parte back, D-L2-03) | La materia cambia al guardar la nota; `POST` para corregir una nota final equivocada con motivo y auditoría | Back + front mínimo, Maven, Flyway, M-L (~90k). Prerrequisito: MS-01 (contador de inscriptos, filtros y paginación en `GET /exam-boards`, M ~70k, sin decisión: lanzable en cuanto se apruebe) | **Q1** |
| **P28-14 Revertir una decisión de solicitud y alcance del preceptor** (MS-10, D-L2-12) | Revertir hasta 7 días con registro; el director ve toda la cola y el preceptor sólo sus comisiones; historial Pendientes/Resueltas (MS-06) | Ambos, Maven, Flyway, L (~100k). Detrás de P28-07 | **Q6** |
| **P28-15 Interruptor de email para avisos no urgentes** (AV-07, D-L2-09 parte 2) | Los avisos no urgentes envían email sólo si el instituto lo activa | Ambos, Maven, S-M (~45k) | **Q5** (dónde vive el interruptor) |
| **P28-16 Asistencia online manual** (D-L2-14) | Etiquetar la clase como online en Tomar asistencia (se toma igual a mano; sin integración ni QR) | Ambos, Maven, S (~35k) | No es una decisión: **depende de Modalidad Fase 4** (no implementada). Hasta entonces no hay nada que hacer |

### Preguntas concretas (con recomendación)
- **Q1. ¿Quién puede corregir una nota final de mesa cargada por error, y hasta cuándo?** Recomendación: el docente del tribunal puede corregirla hasta que el preceptor cierre el acta; después, sólo el Director reabre, con motivo, y queda auditado. Al revertir, la materia vuelve a su estado previo (regular) y se devuelve el intento consumido.
- **Q3. Al editar el email de un alumno desde el legajo, ¿se re-verifica?** Recomendación: sí. Pasa a "no verificado", se envía el enlace de verificación al email nuevo y un aviso al anterior; el DNI duplicado da 409; en cuentas de Google sin contraseña el email no se edita por esta vía (queda para D-L1-03, reautenticar con Google).
- **Q5. ¿Dónde se prende el email de avisos no urgentes?** Recomendación: en la consola de switches por instituto (backlog del 28-oct); mientras no exista, un único campo en la configuración del Director con valor apagado por defecto, y la consola lo absorbe después.
- **Q6. ¿Cómo se relaciona un preceptor con "sus comisiones"?** No encontré en el código una asignación explícita. Recomendación: preceptor asignado a carreras o cursos (el Director ve todo); si ya existe otra relación, indicarla. Es el único bloqueo real de la parte de visibilidad; el revertir en sí no depende.
- **Q7 (no bloqueante, P28-10).** Confirmar que "vuelve sin deuda" significa que la reactivación no toca facturación. Recomendación: sí, y mostrar al administrativo un aviso si había deuda previa a la baja.

---

## 4. REQUIEREN MOCKUP / ux-advisor PRIMERO
Regla: se pide el mockup (Artifact, dirección B, ux-advisor) ahora, en paralelo con los lanzables; el paquete se libera cuando Gabriel lo aprueba. Cada mockup cubre varios paquetes para no tocar la pantalla dos veces.

| Mockup a pedir | Paquetes que libera | Preguntas a mostrar junto al mockup |
|---|---|---|
| **Docente: Detalle de comisión y Tomar asistencia** (pestaña Alumnos, justificar con comprobante) | **P28-17 Pestaña Alumnos** (DC-05, front S-M ~60k, sin Maven, depende de P28-06): nombre, DNI, faltas, % y riesgo de asistencia de sus comisiones, resumen arriba. **P28-18 Justificar desde la pantalla del docente** (DC-08, D-L2-07; back + front, Maven, M ~90k): el docente sube el comprobante, la decisión sigue siendo del preceptor | Ninguna |
| **Avisos: acuse de lectura** | **P28-19 Contadores de lectura** (AV-02, D-L2-06; back + front, Maven, Flyway `read_at`, M ~95k): el alumno marca leído al abrir; la fila del docente muestra "leído por 18 de 25"; sin lista nominal para el docente. **P28-20 Lista nominal de lectura para preceptor y Director** (M ~55k) | Ninguna |
| **Grilla de notas: Publicar** | **P28-21 Publicar notas** (NT-01, D-L2-02, parte 1; back + front, Maven, Flyway, L ~100k): estado borrador/publicado, el alumno ve sólo publicadas. **P28-22 Evento GradePublished y notificación** (M ~60k; reactiva el evento en preferencias, con emisor real). **P28-23 Corrección de nota publicada con motivo y auditoría** (M ~60k) | **Q4** (ver abajo) |
| **Mesas de examen: pantalla única por rol** | **P28-24 Pantalla de mesas con permisos por rol** (MS-02 parte front, D-L2-11; M-L ~100k): "mis mesas" del docente, anotados con DNI y carga de nota final, Administrativo y Director con permisos recortados (depende de MS-01 y P28-13). **P28-25 Reprogramar y cancelar mesa** (MS-10, D-L2-11; back + front, Maven, M ~80k): reprogramar mantiene las inscripciones y avisa; cancelar da de baja y devuelve el intento. **P28-26 Acta imprimible PDF** (M ~60k, Maven): sube primero entre los parkings de MS-10 | Ninguna |
| **Padrón: señales y paginación** | **PAD-01 Paginación y orden en el servidor** (M ~70k, Maven; prerrequisito: hoy `GET /students` devuelve todo), luego **P28-27 Señales en la fila** (PAD-03, D-L3-02; back + front, M ~70k): riesgo de asistencia, email sin verificar, documentación pendiente, motivo de baja (Director); la deuda queda para cuando vuelva billing | **Q8** (umbral de "cerca del máximo") |
| **Alta de alumno: final con atajo y paso de menores** | **P28-28 Atajo "Inscribir a una carrera ahora"** (D-L3-07; front, M ~60k): al final del alta, deja al alumno preseleccionado en la inscripción de personal; depende de P28-12 y de que exista el flujo de inscripción desde el legajo (LEG-05 parte inscribir: si falta, se hace antes como paquete propio). **P28-29 Menores de edad, tutor y contacto de emergencia** (D-L3-05; back + front, Maven, Flyway, M-L ~100k) | **Q2** y **Q9** (ver abajo) |

### Preguntas que acompañan los mockups
- **Q2. Datos del tutor y del contacto de emergencia (menores).** Recomendación: fecha de nacimiento obligatoria en toda alta nueva (los existentes quedan nulos); menor = menos de 18; tutor con nombre, apellido, DNI, parentesco, teléfono y email opcional; contacto de emergencia con nombre, parentesco y teléfono; el tutor no tiene usuario ni acceso.
- **Q4. Alcance de "Publicar notas".** Recomendación: (a) las notas ya cargadas hoy quedan publicadas; (b) la nota final de mesa y la final de cursada se publican al guardar, no pasan por borrador; (c) corregir una nota ya publicada re-notifica con el motivo.
- **Q8. "Cerca del máximo" para la señal de riesgo.** Recomendación: señal cuando el alumno consumió el 80 % de las inasistencias permitidas en alguna cursada activa, o ya está libre; el umbral configurable por instituto queda para después.
- **Q9. Flujo de inscripción de personal.** Verificar si el staff ya puede inscribir a un alumno desde el legajo (hay controllers de enrollment; no encontré una pantalla de personal para eso). Si no existe, es un paquete previo de ~90k.

---

## 5. Notas para el orquestador
- **Orden sugerido de arranque:** P28-01 y P28-12 (Maven), P28-02 y P28-03 (front). Después P28-09, P28-05, P28-04, P28-08, P28-10, P28-07, P28-06. En paralelo: pedir los 6 mockups de la sección 4 y responder Q1, Q3, Q5, Q6.
- **Total estimado:** lanzables ya (11 paquetes) ≈ 660k tokens; bloqueados por decisión (5) ≈ 290k; con mockup (13) ≈ 1,0 M. Presupuesto de revisión: facturación no está involucrada, así que aplica "revisión sólo plata/contrato" salvo P28-10 (confirmar Q7).
- **Riesgos recurrentes a pegar en cada brief:** regenerar `openapi.json` cuando cambia un DTO (etiqueta contract-break no autorizada, se pide por PR); congelar stores de ArchUnit/Modulith sólo si no hay dependencias nuevas (lección de #522: los métodos de `api` exponen sólo entidades de `model`); Karate y `OverloadProtectionIT` rompen cuando se tocan topes de subida o endpoints públicos (lección de #523); migración con el número libre al abrir el PR.
- **No incluido en el pedido pero detectado:** falta la pantalla de feriados del Administrativo (D-L3-15: ABM más alertas visibles); el backend ya está mergeado (#534, #535). Candidato natural para el próximo corte.
- **Fuera de cola por decisión:** DC-01 agenda y DC-14 (Modalidad Fase 4), adjuntos y avisos individuales (D-L2-10), Q1 y Q3 de modalidad (Moodle aparte), PL-01 parking.


- Mockup de mesas de examen (28A-6 y 28A-7): [[Mesas de examen (pantalla única por rol)]], mockup en revisión, pendiente de aprobación de Gabriel.
