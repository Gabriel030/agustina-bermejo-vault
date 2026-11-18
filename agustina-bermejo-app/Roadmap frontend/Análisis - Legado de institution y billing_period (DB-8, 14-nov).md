# Análisis: legado de `institution` y `billing_period` (DB-8, 14-nov)

Paquete de análisis de solo lectura sobre `origin/develop` (última migración: V213; en `origin/master`: V208). Parte de N8, N9, DB-8 y DB-13 del análisis del 8-nov. Decisión de Gabriel (12-nov): verificar uso y borrar; `sms_password` se borra, o se cifra si se usa.

Método: `git grep` sobre todo el repo en `origin/develop` (backend main y test, frontend, docs, qa, contratos, seeds). Limitación: no consulté ninguna base viva, así que no sé si alguna fila de `institution` tiene valores cargados en esas columnas.

## 1. Columnas de `institution`

Todas nacen en `V1__baseline.sql:15`. La entidad es `backend/src/main/java/com/red_escuela/backend/identity/entity/Institution.java`.

| Columna | Entidad (línea) | Uso en código de producción | Seeds / tests / front / docs | Veredicto |
|---|---|---|---|---|
| `facebook` | `Institution.java:37-38` | Ninguno | Ninguno | Borrar |
| `tweeter` | `Institution.java:40-41` | Ninguno | Ninguno | Borrar |
| `pref_notas` | `Institution.java:43-44` | Ninguno | Ninguno | Borrar |
| `pref_calendario` | `Institution.java:46-47` | Ninguno | Ninguno | Borrar |
| `pref_asignar_curso` | `Institution.java:49-50` | Ninguno | Ninguno | Borrar |
| `sms_url` | `Institution.java:55-56` | Ninguno | Ninguno | Borrar |
| `sms_usuario` | `Institution.java:58-59` | Ninguno | Ninguno | Borrar |
| `sms_password` | `Institution.java:61-62` | Ninguno | Ninguno | Borrar (ver 2) |
| `phone_number` | `Institution.java:28-29` | Ninguno | Ninguno | Tampoco se usa; no estaba en el encargo, decidir |
| `secondary_phone_number` | `Institution.java:31-32` | Ninguno | Ninguno | Ídem |
| `website` | `Institution.java:34-35` | Ninguno | Ninguno | Ídem |
| `email` | `Institution.java:52-53` | Ninguno | Ninguno | Ídem |
| `address_id` (FK a `address`, único) | `Institution.java:24-26` | Ninguno (no hay `getAddress` de instituto en ningún servicio) | Ninguno | Ídem |
| `name` | `Institution.java:21-22` | Sí: `InstitutionResponse.java:8`, `InstitutionNameResolver.java:18`, `InstitutionProvisioner.java:23` | Tests insertan `insert into institution (name)` | Se queda |
| `justification_deadline_business_days`, `evaluation_config_due_days` (V186), `announcement_email_enabled` (V187) | `Institution.java:64-71` | Sí: `InstitutionAcademicSettingsReader.java:20-21`, controller de ajustes académicos | Tests de V186/V187 | Se quedan (vigentes) |

Evidencia de "cero uso": un `git grep -i` de `facebook|tweeter|pref_*|prefNotas|prefCalendario|prefAsignarCurso|sms_url|sms_usuario|sms_password|smsUrl|smsUsuario|smsPassword` sobre todo `origin/develop` devuelve solo `Institution.java` y `V1__baseline.sql:15`. La entidad tiene solo `@Getter/@Setter` de Lombok (sin `toString`), así que tampoco se vuelcan a logs. El único DTO que expone un instituto es `InstitutionResponse(id, name)` (`InstitutionResponse.java:5`); no aparecen en `contracts/openapi.json` (`InstitutionResponse` en :6563 solo tiene id y nombre). Ninguna migración inserta filas de `institution` con esas columnas; los tests insertan solo `name` (por ejemplo `CollectionReminderMigrationTest.java:32`, `PlatformProvisioningControllerIT.java:199`). `InstitutionProvisioner.java:22-24` crea el instituto solo con nombre. No hay referencias en frontend, `docs/`, `qa/`, `diagrama_entidades.puml`.

Observación de alcance: otras cinco columnas (`phone_number`, `secondary_phone_number`, `website`, `email`, `address_id`) están en el mismo estado, sin uso. Son datos de contacto del instituto que un producto podría querer mostrar (por ejemplo en constancias), así que no las incluyo en el borrado automático; las dejo como decisión.

## 2. `sms_password`

- Lectura o escritura: ninguna. Solo existe el campo (`Institution.java:61-62`) y la columna (`V1__baseline.sql:15`, `varchar(255)`).
- Integración de SMS real: no hay. Un grep de `sms` (sin distinguir mayúsculas) en `backend/src/main/resources`, `docs`, `qa` y `.github` no devuelve nada; no hay cliente HTTP, servicio ni configuración de SMS.
- Seeds, tests, exports, logs: no aparece en ninguno. No se puede ver desde la API (el DTO no lo expone) ni se imprime (sin `toString`).
- Riesgo de que esté en claro: en el código, nulo, porque nada lo escribe ni lo lee. El riesgo real es solo de datos: si alguna vez alguien cargó una contraseña a mano en una base (entorno demo o productivo), queda en claro en el volcado, en backups y en snapshots. Eso no se puede verificar desde el repo. Como nadie lo usa, cifrar no tiene sentido: corresponde borrar la columna, y antes de borrar conviene correr en cada base `select count(*) from institution where sms_password is not null` para saber si había algo cargado y, si lo hay, rotar esa credencial en el proveedor.

## 3. `billing_period`

- Origen: creada en V23 (`V23__pricing_mora_becas.sql:44`, con columnas en castellano), borrada en V42 (`V42__drop_legacy_billing.sql:18`) y recreada en V43 (`V43__billing_nucleo_facturacion.sql:187-196`) con `start_day`, `end_day`, `effective_from`, `created_by_id`, `created_at`. No tiene `version`; FK `fk_billing_period_created_by` a `person`.
- Entidad: `BillingPeriod.java:15` (`@Table(name = "billing_period")`).
- Consumidores de la tabla: solo su propio CRUD.
  - `BillingPeriodController.java` (POST `/billing-periods`, solo DIRECTOR, `minMode = FULL`; GET `/billing-periods/current`, administrativo y director).
  - `CreateBillingPeriodService.java:24-31` (escribe) y `GetCurrentBillingPeriodService.java:22-24` (lee el vigente por fecha).
  - `BillingPeriodRepository.java:9-11`, `BillingPeriodResponse.java:7`, `CreateBillingPeriodRequest.java:7`.
  - Un grep de `GetCurrentBillingPeriodUseCase|BillingPeriodRepository` fuera de esos archivos no encuentra ningún otro consumidor: el motor de emisión, mora y cobranzas no leen el período. El campo `startDay/endDay` no condiciona ninguna factura.
- Frontend: sin uso (no hay `billing-periods` en `frontend/src`).
- Estado frente al modelo vigente: está listada como clase legado de facturación en `backend/src/test/resources/billing-legacy-classes.txt` (líneas 3, 20, 23, 61, 109, 146-149). El modelo vigente son `price_version` y los términos por ciclo (`LectiveYearBillingTerms`, `annual_upfront_terms_version`).
- Otras referencias que hay que tocar al borrar: `backend/src/test/resources/security/authorization-matrix.csv:54-55` (dos filas de endpoints), `BillingMirrorEndpointsIT.java:31` (lista de tablas de facturación), `docs/billing/mirror-mode-endpoint-classification.md:54-55`, `docs/api/error-catalog.md:643`, `docs/context/backend.md:117` (menciona el paquete `billingperiod`), `qa/bruno/BACKFILL.md:200`, `contracts/openapi.json` (:1709, :3461, :20243, :20361), dos archivos `archunit-frozen` (`4b3f107a-...` y `ae28e3d3-...`, y `dd374ab3-...` se relaciona con `Institution`, no con esto).
- Es un endpoint expuesto: si algún cliente externo o un usuario director lo usa por API, se rompe. No hay uso en el front, pero conviene revisar los logs de acceso antes de borrar. Datos que se pierden: las filas de `billing_period` (configuración sin efecto).

## 4. DB-13

### `certificate_issuance` frente a `graduation_certificate` y `regular_student_certificate`

`certificate_issuance` NO es legado: está en uso y es la única auditoría del flujo de autoservicio del alumno.

- Escritura: `ProgramCertificateIssuer.java:111-117` (`recordIssuance`), llamado desde `issueRegularCertificate` (`:64-86`) e `issueApprovedSubjectsCertificate` (`:89-109`).
- Esos métodos los invoca `MeCertificateController.java:33-42`, rutas `GET /me/program-enrollments/{id}/certificates/regular` y `/approved-subjects`, y el front los usa en `frontend/src/features/workspace/components/CertificateActions.jsx:8,28`.
- Lectura: `CertificateIssuanceRepository.findByProgramEnrollmentId` solo la usa un test (`ProgramCertificateIssuerTest.java:199`); en producción nada lee el historial.
- Tabla: `V21__billing_certificates_graduation.sql:58-67` (`type`, `program_enrollment_id`, `issued_at`, `requested_by_id`; sin código ni estado ni snapshot). CHECK de `type` en V209/V211 (`APPROVED_SUBJECTS`, `REGULAR_STUDENT`).

Las otras dos tablas son los flujos nuevos con código verificable y snapshot: `graduation_certificate` (V183, entidad `GraduationCertificate.java:25`, rutas `/graduation-certificates`) y `regular_student_certificate` (V191, entidad `RegularStudentCertificate.java:24`, rutas `/regular-certificates` y `/regular-certificate-requests`).

Solapamiento real: la constancia de alumno regular existe dos veces. El flujo viejo (`/me/.../certificates/regular`, PDF generado al vuelo, sin código, sin vencimiento, registro en `certificate_issuance` con tipo `REGULAR_STUDENT`) convive con el nuevo (`/regular-certificates`, con código, vencimiento, estado y snapshot). La constancia de materias aprobadas solo existe en el flujo viejo. Conclusión: `certificate_issuance` no se puede borrar hoy; queda superada solo para la constancia regular, y habría que decidir si el front de "Mis carreras" migra a los endpoints nuevos y se retira el viejo. Es una decisión de producto, no de limpieza. Además `docs/context/backend.md:350-356` todavía describe el flujo viejo como "nunca persistido", lo cual ya no es exacto.

### `institution` frente a `institute_setting`

- `institute_setting` (V193, entidad `platform/entity/InstituteSetting.java:20`): pares `code` / `enabled` para interruptores del instituto (`PAYMENT_METHOD_CASH`, `PAYMENT_METHOD_BANK_TRANSFER`, `PAYMENT_METHOD_GATEWAY`, `BILLING_NOTIFICATIONS`, `V193:21-25`), con bitácora `institute_setting_change_log` y los modifica el administrador de plataforma. Es la fuente vigente para banderas on/off.
- `institution`: hoy solo aporta el nombre y tres ajustes académicos con columna propia (`justification_deadline_business_days`, `evaluation_config_due_days`, `announcement_email_enabled`; `Institution.java:64-71`).
- Solapamiento: conceptual, no de columnas. `announcement_email_enabled` es un interruptor booleano del instituto igual que los de `institute_setting`, pero vive como columna y sin bitácora. Las columnas legado `pref_*` (booleanos de preferencia) nunca se usaron, así que no compiten con `institute_setting`. Recomendación: dejar los números (plazos) en `institution`, y en otro paquete decidir si `announcement_email_enabled` migra a `institute_setting` para ganar la bitácora (no hace falta para DB-8).

## 5. Plan de ejecución

Numeración: el último número es V213 en `origin/develop` y V208 en `origin/master`; el siguiente libre sería V214. Volver a mirar `origin/develop` y `origin/master` al abrir cada PR (puede haber otras ramas con migraciones).

`spring.jpa.hibernate.ddl-auto=validate` (`application.properties:28`): desmapear de la entidad es seguro con la columna todavía presente; lo inverso (borrar la columna con el campo mapeado) rompe el arranque. Por eso la entidad y la migración van en el mismo PR.

| Paquete | Alcance | Archivos | Tokens estimados |
|---|---|---|---|
| E1 `institution` legado | Quitar de `Institution.java` los 8 campos (`facebook`, `tweeter`, 3 `pref_*`, 3 `sms_*`) y migración V214 `alter table institution drop column ... ` (8 columnas, sin `if exists` no hace falta porque vienen de V1). Agregar un test de migración tipo `InstitutionAcademicSettingsMigrationTest` que verifique que las columnas ya no existen y que `name` y los tres ajustes siguen. Actualizar `docs/context/backend.md` si menciona la tabla. Sin cambios de seeds, DTO ni front: no los usan | 3 a 5 archivos | ~35k |
| E2 `billing_period` | Borrar controller, DTO (2), entidad, repositorio, use case y service (4); migración V215 `drop table billing_period`; sacar `billing_period` de `BillingMirrorEndpointsIT.java:31`; sacar las 9 clases de `billing-legacy-classes.txt`; sacar 2 filas de `authorization-matrix.csv:54-55`; regenerar `contracts/openapi.json`; actualizar `mirror-mode-endpoint-classification.md`, `error-catalog.md`, `backend.md:117`, `qa/bruno/BACKFILL.md:200`; regenerar o ajustar los `archunit-frozen` afectados; revisar si el `pre-migration-checks.sql` lista la tabla (hoy no la lista) | ~25 archivos, mayormente borrados | ~60k |
| E3 opcional: contacto de `institution` | Solo si Gabriel decide borrar también `phone_number`, `secondary_phone_number`, `website`, `email`, `address_id`: mismo patrón que E1; `address_id` además tiene FK única a `address` (`V1__baseline.sql:47`) | 3 a 5 archivos | ~25k |
| E4 opcional: constancia regular vieja | Decidir el destino de `/me/.../certificates/regular`: migrar el front a `/regular-certificates` y retirar el método, luego evaluar `certificate_issuance`. No es parte de DB-8 | front y back | ~80k, requiere especificación |

Todos los paquetes quedan por debajo de 100k. E1 y E2 no dependen entre sí y pueden ir en paralelo en PR separados con migraciones consecutivas (V214 y V215; si van en paralelo, se coordinan los números).

Pasos comunes a E1 y E2, en este orden: (1) desmapear de la entidad y borrar clases; (2) migración `DROP`; (3) seeds: no hay (los seeds de tests insertan solo `name`); (4) tests de migración y limpieza de listas de tests; (5) docs y `docs/release/pre-migration-checks.sql` (no referencia ninguna de estas columnas ni la tabla, así que no requiere cambio; si se quisiera, se puede agregar un chequeo previo del conteo de `sms_password` no nulo); (6) CI local completa antes de abrir el PR, contra `develop`.

### Riesgos

| Riesgo | Detalle | Mitigación |
|---|---|---|
| Pérdida de datos productivos | Si alguna fila de `institution` tiene `sms_*`, redes o `pref_*` cargados, se pierden. `billing_period` pierde su configuración (sin efecto en la facturación). Al 9-oct todo es local o demo (memoria "Sin datos productivos"), pero no lo pude verificar en una base viva | Antes de migrar, `select count(*)` por columna en cada base; si hay credenciales de SMS, rotarlas en el proveedor |
| Vistas que referencien las columnas | No hay vistas ni vistas materializadas en el esquema (análisis del 8-nov, sección 3) y ninguna migración de V1 a V213 menciona esas columnas salvo V1 | Un `grep` previo en la rama del PR sobre `db/migration` |
| Front | Cero referencias a las columnas y a `/billing-periods` | Ninguna |
| Endpoints `/billing-periods` | Cliente externo o API usada a mano por un director | Revisar logs de acceso; el contrato `openapi.json` tiene la verificación de rotura (etiqueta `contract-break-approved` si el diff de contratos la requiere) |
| Despliegue con versión vieja corriendo | Si la versión previa sigue levantada con la columna mapeada tras migrar, falla el arranque por `validate` | No aplica con un solo instituto por infraestructura y reinicio completo; confirmar en el release |
| Modulith y ArchUnit | Los archivos `archunit-frozen` listan violaciones de las clases a borrar; si no se actualizan, el test de línea base falla | Regenerar la línea base en el mismo PR (E2) |

## 6. Qué necesita decisión de Gabriel

1. Confirmar el borrado de las 8 columnas de E1 (sin riesgo desde el código) y de `billing_period` (E2), sabiendo que `billing_period` tiene dos endpoints públicos que desaparecen.
2. ¿Se borran también las 5 columnas de contacto sin uso (`phone_number`, `secondary_phone_number`, `website`, `email`, `address_id`) o se conservan por si se quieren mostrar en constancias? (E3)
3. ¿Se retira el flujo viejo de constancia regular (`/me/.../certificates/regular`) a favor del nuevo? Mientras no se decida, `certificate_issuance` se queda. (E4)
4. Antes de ejecutar E1: contar filas con `sms_password` no nulo en cada base y, si hay, rotar esa credencial.
