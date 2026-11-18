---
proyecto: agustina-bermejo-app
tipo: Definition of Ready (solo lectura, sin código)
fecha: 2026-11-06
base: origin/develop @ afcfb549 (#644), Flyway V187; master en V186
no_verificado: no se corrió Maven ni Vitest; no se leyó el registro D-xxx completo (se respetaron las D citadas en las specs)
---

# Definition of Ready de la cola (6-nov)

Complementa `Specs de implementación (5-nov)/02 Readiness (6-nov).md` (sus Readiness 1 a 4 quedaron viejas: develop avanzó de V182 a V187). Contrastado con `git grep/show origin/develop`.

## Hechos que cambian el cuadro anterior (verificados en origin/develop)

- Ya mergeados, no relanzar: AT-2a/2b (#596, #598), ST-4a/4b/5a (#626, #628, #631, #635), AV-8a/8b/8c/10 (V184, V187), 28A-1 (V186, `InstitutionAcademicSettingsReader` en `identity/api`), E19-01 y E19-01b (#567, #644), E19-07/08a/08b (#590, #629, #638), PW-4a/4b/FONT y `InstallPrompt` (PW-7a) (#593, #634), cert P1 y P2 (#546, #561, V183), SEC-1/2/4/6 (#572, #587, #589, #588), FE-A1..A4, FE-M1/M2, 24-B A/B/C.
- Siguientes números de Flyway: V188 reservada por 28A-5; todo lo demás es V189+ y se asigna al abrir el PR (mirar `origin/develop` y `origin/master`).
- Sigue sin existir en develop: `justification-proof`/`JustificationDeadlinePolicy`/`nthBusinessDayAfter` (AT-4), `GET /academic-offering-cycles/{id}/occupancy` (ocupación de comisiones), `SlotDelivery` (28-C P1), `OverdueDebtProbe`/`regular_certificate_request`/`/public/certificates` (cert P3 y P4), `offlinePersistence` y `push_subscription`, `institute_setting`/`PaymentMethodAvailability` (E19-02), índice único de `x_request_id` (SEC-3), tests `ForeignResourceBodyLeakTest` y `ControllerSecurityRulesTest` (SEC-5; `OwnershipKind` tiene 7 tipos y 27 filas con ownership).
- No hay PRs de funcionalidad abiertos (solo dependabot #611..#625 y #117), así que no hay colisiones vivas.

## Tabla ordenada por prioridad (60% gestión educativa, luego motor, luego refactors/transversal)

| # | Paquete | Listo para lanzar | Qué falta decidir | Mockup | Tamaño | Recurso |
|---|---|---|---|---|---|---|
| 1 | AT-4a (BE: plazo en días hábiles, `POST /attendance/{id}/justification-proof`, docente deja `JUSTIFICATION_PENDING`, motivo de excepción del preceptor) | Sí, con decisiones D1 y D2 | D1 (contrato roto en `justify`), D2 (preceptor a cargo) | No (aprobado: Docente · Detalle de comisión y tomar asistencia) | ~55k | Maven |
| 2 | AT-4b (FE: `JustificarAusenciaDialog`, estados, recuadro del preceptor, promover `ReceiptDropzone` de `components/billing`) | No: espera AT-4a mergeado | Nada propio | No (aprobado) | ~55k | Vitest |
| 3 | ST-3a (BE chico: ocupación por comisión + DIRECTOR en inscripción por staff + fila de matriz) | Sí, con D3 y D4 | D3 (qué es "comisión" en la pestaña Carrera), D4 (Director inscribe) | No | ~45k | Maven |
| 4 | ST-3b (FE: página `InscribirAlumno`, atajo "Inscribir ahora" ya enlazado desde ST-5a) | No: espera ST-3a y D3 | Se cierra con D3 | Aprobado ("Staff · Alta de alumno"); si D3 = A, revisión liviana con ux-advisor de la pestaña Carrera | ~60k | Vitest |
| 5 | 28-C P1 (BE: `SlotDelivery`, aula nullable, `teachingMode` obligatorio, snapshot en el ciclo) | Sí, con D5; va DESPUÉS de 28A-5 por la numeración | D5 (orden y contrato) | No | ~80k (en el límite; no cortar: la migración y el modelo son indivisibles) | Maven |
| 6 | Certificados P3a (BE: migración, entidades, `RegularStandingGate`, puertos de billing, emisor) | Sí, con D6 | D6 (confirmaciones de la spec) | No | ~60k | Maven |
| 7 | Certificados P3b (BE: controller de staff, job de vencimiento, matriz, openapi, integración) | No: tras P3a | Nada | No | ~50k | Maven |
| 8 | Certificados P4 (verificación pública `/public/certificates/{code}` + página `/verificar/:code`) | No: tras P3 (variante regular); la de egreso podría ir ya | Ruta única (pregunta 1 de la spec) | Página pública: ux-advisor liviano | ~70k | Maven + Vitest |
| 9 | PW-5 (FE: lectura offline persistida, sello "Hace 3 h", purga en logout) | Sí (PW-4a/4b ya están; la lista blanca la fijó el mockup X1) | D12 (3 paquetes npm nuevos) | No (aprobado "PWA · Piezas visibles") | ~70k | Vitest |
| 10 | E19-02a (BE: `institute_setting`, snapshot, changer con regla D-481, endpoints, matriz) | Sí, con D8 y D9 | D8, D9 | No | ~60k | Maven |
| 11 | E19-02b (BE: aplicar el rechazo en billing: efectivo, transferencia, pasarela; puerto `OnlinePaymentDependencyPort`) | No: tras E19-02a | Nada | No | ~50k | Maven |
| 12 | E19-03 (dependencia de E19-09, no estaba en el pedido: notificaciones de facturación por familia) | No: tras E19-02a | Nada | No | ~55k | Maven |
| 13 | E19-09 (FE: "Medios de pago y avisos" del Director) | No | D10 (mockup M3) | Sí, falta: M3 chico, ux-advisor | ~60k | Vitest |
| 14 | SEC-3 (webhook MP: frescura, `external_reference`, dedup por `x_request_id`) | Sí, con D11 | D11 (dedup de la migración) | No | ~45k | Maven |
| 15 | PW-6 (push BE) | Sí, con D13 | D13 (VAPID y texto) | No | ~90k; propongo cortar en PW-6a (migración, entidad, endpoints de suscripción y `GET /me/push-config`, canal `PUSH`, ~45k) y PW-6b (envío fuera de la transacción y listener, ~45k) | Maven |
| 16 | PW-7b (push FE: `PushDeviceCard`, columna Push, handler `push` en `sw.js`) | No: tras PW-6 | Nada | Aprobado | ~70k | Vitest |
| 17 | SEC-5 (ownership en matriz, `ForeignResourceBodyLeakTest`, ArchUnit de controllers) | Sí, pero conviene al final de la tanda | D14 (stores congelados) y D15 (ventana corta) | No | ~70k | Maven (matrices lentas) |

Total listo hoy sin condición previa de otro paquete: AT-4a, ST-3a, 28-C P1, cert P3a, PW-5, E19-02a, SEC-3, PW-6a, SEC-5 (~565k).

## Detalle por paquete (hallazgos contra el código)

### AT-4a / AT-4b (28A-4)
- Hoy `POST /attendance/{id}/justify` (`AttendanceController.java:162`) lo puede llamar el DOCENTE y deja la falta en `JUSTIFIED`; `JustifyAttendanceService` ignora plazos. La spec (paso 8) lo restringe a PRECEPTOR/ADMINISTRATIVO y agrega el multipart del docente: eso es un cambio de contrato (etiqueta contract-break no autorizada, se pide por PR) y rompe el `DocenteTomarAsistencia.jsx` actual hasta que AT-4b llegue. Mitigación: AT-4a y AT-4b salen consecutivos y AT-4a deja el `justify` JSON del docente funcionando hasta el merge del front, o se hace el endurecimiento en AT-4b.
- Prerrequisito cumplido: 28A-1 (`InstitutionAcademicSettingsReader`). No hay `nthBusinessDayAfter` en `BusinessDayCalendar`; hay que agregarlo. Tests existentes que esperan `JUSTIFIED` tras `justify` de docente (`AttendanceStaffRulesIT`) se ajustan.
- Alcance del mockup aprobado: menú por fila, diálogo con motivo (500) y comprobante PDF/JPG hasta 5 MB, estados pendiente/rechazada/aprobada/vencida, recuadro "Motivo de la excepción" solo en el preceptor. `ReceiptDropzone` hoy está en `components/billing/`: moverlo a `components/` toca billing (solo un import).
- Choque en serie: `DocenteTomarAsistencia.jsx` (AT-2b ya mergeado, sin conflicto vivo).

### ST-3 (inscripción por staff)
- Contradicción spec vs código a resolver: el mockup elige "carrera/curso + comisión con barra de ocupación", pero `POST /students/{id}/program-enrollments` recibe solo `programId` y `cohortId` (`CreateProgramEnrollmentRequest`), y las comisiones de carrera se eligen por materia con `POST /program-enrollments/{id}/section-enrollments` (`SubjectSectionEnrollmentController.java:28`). Para cursos, `POST /students/{id}/course-enrollments` acepta `sectionOverrides`. No existe hoy un endpoint de ocupación por comisión (solo `GET /classrooms/{id}/occupancy`, de aulas); está especificado en 28-B P7 (`GET /academic-offering-cycles/{id}/occupancy`) y no está implementado.
- Ambos `POST` de inscripción excluyen al DIRECTOR (`ProgramEnrollmentController.java:44`, `CourseEnrollmentController.java:42`); el mockup lo incluye.
- Corte propuesto: ST-3a BE (endpoint de ocupación según 28-B P7, ~45k) y ST-3b FE.

### 28-C P1 (modalidad)
- Cumple prerrequisitos (la rama `refactor/cycle-identity-api` está en develop). Verificado: `SectionScheduleSlot` aún tiene `classroom_id` obligatorio; no hay `SlotDelivery`; `TeachingMode` existe en `Program`/`Course` y los DTOs de alta ya lo traen.
- Es la migración que reescribe datos (backfill `IN_PERSON`, `set not null`, 2 checks por tabla de franjas). Smoke con la base demo antes de abrir PR. El número en la spec (V180) está tomado: usar el siguiente libre tras 28A-5.
- Conflicto de contenido con 28-B P8 (ambos tocan `academic_offering_cycle`) y con 28-C P2..P5 que dependen de P1.

### Certificados P3 en adelante (23-21)
- P1 y P2 están mergeados; P3 está listo en dependencias. Las migraciones de la spec (V181...) están tomadas: renumerar.
- Alcance de P3: constancia nueva de regular con código/QR/vencimiento, "al día" por modo de facturación (OFF y MIRROR = casilla manual con evidencia, FULL = deuda), registro de intentos bloqueados (`noRollbackFor` o `REQUIRES_NEW`), puertos nuevos en `billing/api` (`StudentOverdueDebtQuery`, `CertificateEnrollmentFeeCheck`). No cambia semántica de deuda. Se propone cortar en P3a y P3b por tamaño (spec dice ~100k, con tope duro de 100k).
- P4 (verificación pública) y P5 (autoservicio del alumno) siguen a P3. P6, P7, P8a/b, P9, P10 siguen en la ventana de migraciones del plan; P6 sin tabla si el lote es síncrono.
- Preguntas abiertas de la spec que siguen valiendo: Q3 (MIRROR como OFF), Q5 (evidencia 10..500), Q12 (matrícula solo para PROGRAM), Q10 (validación legal de retención: no bloquea P1..P5).

### PW-5 / PW-6 / PW-7b
- PW-5: `sw.js` ya tiene precache y `NavigationRoute` (PW-4a), `src/pwa/*` tiene `useOnlineStatus`, `SystemBar`, `OfflineState`, `InstallPrompt`. Falta `api/offlinePersistence.js`, `meta.offline` en los hooks de notificaciones, horarios de hoy y avisos, y purga en `AuthContext`. `package.json` no tiene `@tanstack/react-query-persist-client`, `@tanstack/query-async-storage-persister` ni `idb-keyval`. Sin conflicto vivo con `useAvisos`/`useNovedades` (AV-8b/c ya mergeados).
- PW-6: no existe `push_subscription`, ni `PUSH` en `NotificationChannel` (hoy `APP, EMAIL`; la tabla `notification_preference.channel` es varchar(32) sin check, así que no necesita alterar constraint; `notification_delivery` tiene check `IN_APP, EMAIL` pero el push no debería usarla). Necesita dependencia `web-push` + BouncyCastle en `pom.xml` (revisar dependency-check) y claves VAPID en el entorno; sin claves el módulo queda apagado (`PUSH_DISABLED`). Migración V189+ porque V188 es de 28A-5.
- PW-7b depende de PW-6 y toca `sw.js` (hoy sin handler `push`) y `NotificationMatrix.jsx`.

### E19-02 / E19-09
- Solo existe el nivel plataforma (`FeatureCode` con los 3 medios y `BILLING_NOTIFICATIONS`, `/platform/features`). No existe el nivel instituto (`InstituteSettingCode`, `PaymentMethodAvailability`, `/institute-settings`, `/me/payment-methods`). `mp_enabled` sigue en `PaymentGatewayConfig`.
- La spec de E19-02 tiene 18 pasos en `platform` + puerto invertido en `shared.module` + 3 puntos de billing: se propone cortar en E19-02a (tablas, snapshot, changer, endpoints, matriz) y E19-02b (rechazo en billing). Todo queda inerte mientras billing no esté en FULL, pero toca código de cobro: aplica revisión por plata/contrato.
- E19-09 necesita E19-02 y E19-03 (no estaba en el pedido) y un mockup M3 que no existe; la nota v7 solo menciona "dos niveles".

### SEC-3 y SEC-5
- SEC-3: la tabla es `mp_webhook_received_event` con `x_request_id varchar(200) not null` (V169), no `request_id` parcial. Existen `MpWebhookRawEventRecorder` y `MpWebhookSignatureVerifier` sin `Clock` ni `maxAge`. 17 usos de `new MpWebhookSignatureVerifier(secret, bool)` en tests: conservar ese constructor. Puede haber duplicados históricos (MP reintenta con el mismo header): la migración debe deduplicar antes del índice único.
- SEC-5: sin avance; hay que completar la columna `ownership` (10ª del CSV, 27 filas hoy). La spec manda congelar violaciones nuevas en `archunit-frozen`; la spec 28-C dice "no tocar `archunit-frozen`" (ADR 0002): hay que aclarar que SEC-5 solo agrega stores de reglas nuevas. Choca con cualquier PR que agregue filas al CSV: AT-4a, ST-3a, E19-02a, PW-6a. Por eso va al final de la tanda.

## Decisiones que hay que pedirle al usuario (con recomendación)

1. D1, contrato de `POST /attendance/{id}/justify` (AT-4a): ¿se restringe a PRECEPTOR/ADMINISTRATIVO y el docente usa solo el multipart nuevo? Recomiendo sí (es lo que dice la spec y D-L2-07), sacando AT-4a y AT-4b en seguida uno del otro y pidiendo la etiqueta contract-break en el PR de AT-4a.
2. D2, quién justifica fuera de plazo (QA1 dice "preceptor a cargo de la carrera o curso"): ¿filtrar por asignación de personal (A-01) o dejar a todo preceptor/administrativo? Recomiendo todo preceptor/administrativo en este paquete (no verifiqué que el filtro por asignación esté disponible para esta cola) y abrir el filtro por asignación como ítem aparte.
3. D3, "comisión" en la pestaña Carrera de ST-3: (A) elegir carrera + cohorte y la comisión por materia como hoy (el ocupación se muestra donde hay comisión: cursos y vista de materias); (B) crear la matrícula y las inscripciones a comisión en una sola operación (orquestador nuevo en backend, +40k y reglas de cupo/choque por materia). Recomiendo A para el primer corte; la pestaña Curso sí lleva comisión con barra de ocupación (usa `sectionOverrides`).
4. D4, el Director puede inscribir alumnos (hoy excluido en ambos `POST`): recomiendo sí, con filas de matriz y tests de rol (ya lo recomendó Readiness 4).
5. D5, 28-C P1: ¿entra después de 28A-5 (V188) y se aprueba que `teachingMode` pase a NOT NULL con backfill `IN_PERSON` en carreras, cursos y ciclos? Recomiendo sí, una migración por vez con smoke sobre la base demo, y que arranque cuando 28A-5 mergee para no renumerar.
6. D6, confirmar las respuestas de la spec de certificados antes de P3: MIRROR se trata como OFF (Q3), evidencia manual obligatoria de 10 a 500 caracteres (Q5), matrícula exigida solo a carreras (Q12), vigencia por propiedad `app.certificate.regular.validity-days` = 30. Recomiendo confirmar las cuatro.
7. D7, cortes de tamaño: P3 en P3a/P3b, PW-6 en PW-6a/PW-6b, E19-02 en 02a/02b, ST-3 en 3a/3b. Recomiendo aprobarlos para respetar el tope de 100k por agente.
8. D8, E19-02 Q-D (apagar el último medio digital): recomiendo bloqueo duro solo si hay facturas online abiertas; si no las hay, permitido.
9. D9, E19-02 Q-F (la plataforma deshabilita un medio y el Director intenta prenderlo): recomiendo guardarlo inoperante y que la UI lo muestre deshabilitado, sin 409. Además, ¿lanzamos E19-02 con billing pausado? Recomiendo sí, después de los paquetes de gestión, porque no cambia el comportamiento hasta que billing esté en FULL.
10. D10, E19-09: recomiendo un mockup chico M3 (solo la sección del Director, componentes de v7) con ux-advisor antes de lanzar, y agregar E19-03 a la cola como dependencia.
11. D11, SEC-3: ¿cómo se resuelven duplicados históricos de `x_request_id` al crear el índice único? Recomiendo que la migración conserve la fila de menor id por `x_request_id` (los duplicados no aportan información; la tabla es un registro crudo) y que el recorder trate la carrera con `DataIntegrityViolationException`. Ventana de frescura de 5 min como en la spec.
12. D12, PW-5: aprobar tres dependencias nuevas de npm (`@tanstack/react-query-persist-client`, `@tanstack/query-async-storage-persister`, `idb-keyval`) y que la lista blanca sea la del mockup: notificaciones, horarios de hoy y avisos; sin facturación ni notas. Recomiendo sí.
13. D13, PW-6: Gabriel debe generar las claves VAPID y cargar `APP_PUSH_VAPID_PUBLIC_KEY`, `APP_PUSH_VAPID_PRIVATE_KEY`, `APP_PUSH_SUBJECT`; aprobar el texto genérico del push ("Agustina Bermejo" / "Tenés una novedad" con deep link) y la dependencia `web-push`. Recomiendo sí; sin claves el paquete igual se puede mergear apagado.
14. D14, SEC-5: la spec agrega stores en `archunit-frozen` y el ADR 0002 dice no tocarlos. Recomiendo permitirlo solo para las dos reglas nuevas (stores nuevos, sin modificar los existentes).
15. D15, orden de la ventana de migraciones: recomiendo 28A-5 (V188), 28-C P1, cert P3a, PW-6a, E19-02a y SEC-3, una por vez, y SEC-5 al final cuando ya no haya PRs abiertos que agreguen filas a la matriz.

## Orden de lanzamiento sugerido

- Maven (máx. 2): carril 1 gestión: AT-4a, luego ST-3a, luego 28-C P1 (tras 28A-5), luego cert P3a/P3b; carril 2 motor y transversal (solo cuando se libere el slot): SEC-3, E19-02a/02b, E19-03, PW-6a/6b, SEC-5 al final.
- Vitest (máx. 3): PW-5 puede arrancar ya; AT-4b tras AT-4a; ST-3b tras ST-3a; E19-09 y PW-7b esperan sus backends y el mockup M3.
- Mockups pendientes: solo E19-09 (M3) y, si D3 = A, una revisión liviana de ST-3b. Todo lo demás tiene mockup aprobado.
