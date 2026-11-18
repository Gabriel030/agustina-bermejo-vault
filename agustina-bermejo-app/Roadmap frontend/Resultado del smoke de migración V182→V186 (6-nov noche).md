# Resultado del smoke de migración V182→V186 (6-nov noche)

Segundo release develop→master. Base: `origin/master` (d18edbe5) en V182; destino `origin/develop` (8a0f5ce0) en V186. Postgres 16-alpine en Docker, puerto 5545, **Flyway 10 real** (imagen `flyway/flyway:10`), una migración por corrida con `-target`.

## Preparación
- V1..V182 de master con Flyway: OK, 166 migraciones (6,3 s), `flyway_schema_history` real.
- Checksums: `diff -rq` entre migraciones de master y develop muestra solo V183..V186 nuevas; Flyway validó 170 migraciones en cada paso (V1..V182 sin cambios).
- Datos de muestra (escritos para este smoke, no son `legacy-sample-data.sql`): 1 institución, 6 personas (user1 = DIRECTOR+DOCENTE, el resto ALUMNO; password Test1234), 5 alumnos, 1 programa, 1 curso, 1 período, 1 materia, 1 comisión con docente, 2 inscripciones a carrera, 1 a curso, 3 avisos, 15 destinatarios.
- `legacy-sample-data.sql` **ya no aplica** a una base en V182: sus casos (V146, V172, V174/V176) corresponden a V111..V182, que master ya tiene. No hubo que quitar la fila de `invoice_discount`.
- Aclaración: para generar el hash bcrypt creé la extensión `pgcrypto` en la base de prueba (solo del smoke, no es parte de las migraciones).

## Migraciones
| Migración | Duración (Flyway) | Antes | Después | Errores |
|---|---|---|---|---|
| V183 certificados P2 | 92 ms | `graduation_certificate` no existe | tabla creada; inserté 2 certificados (PROGRAM y COURSE) con FKs y unique parciales aceptados | ninguno |
| V184 `announcement_recipient.read_at` + `announcement.read_tracked` | 42 ms | 3 avisos, 15 destinatarios | 3 y 15; `read_at` NULL en 15/15; `read_tracked=false` en 3/3 | ninguno |
| V185 8 columnas en `student` | 28 ms | 5 alumnos | 5; las 8 columnas NULL en 5/5 | ninguno |
| V186 2 columnas en `institution` | 168 ms | 1 institución | 1; `justification_deadline_business_days=5`, `evaluation_config_due_days=15` | ninguno |

Historial: versión máxima 186, 0 filas con `success=false`.

## Arranque del backend
Sin perfil (`No active profile set`), `ddl-auto=validate` (por env), JWT_SECRET de 34 caracteres, sin `PLATFORM_PROVISIONING_INITIAL_BILLING_MODE`. Arrancó en 63 s sin errores de validación de esquema. BILLING: `f|OFF|1` y una fila `feature_change_log` con actor SERVICE.

## Smoke HTTP (login user1)
| Request | Resultado |
|---|---|
| POST /auth/login | 200, token emitido |
| GET /me/modules | 200, `billing.mode=OFF`, facturación fiscal off, analytics on |
| GET /institution/academic-settings | 200, `{5, 15}` |
| GET /course-sections/1/announcements | 200, 3 avisos con `recipientCount=5`, `readCount=0`, `readTracked=false` |

## Checklist de release actualizado
| Ítem | Estado |
|---|---|
| JWT_SECRET >= 32 caracteres | Arranca con 34. Rechazo de uno corto y secreto de producción: sin verificar |
| VITE_API_BASE_URL | Sin verificar en el deploy; default `http://localhost:8080` en `frontend/src/api/client.js:8` si no se define en el build |
| BILLING OFF | Verificado de nuevo: `f|OFF|1` |
| Tokens previos sin `iss` rechazados | Verificado el 6-nov; no repetido hoy (sin cambios conocidos en `JwtService`) |
| Service worker (PWA) | Sin verificar (requiere navegador). `vite.config.js:29` sigue en `registerType: 'prompt'` |
| zod 3 a 4 | `package.json` declara `^4.6.7`; sin correr lint/build/test del front: sin verificar |
| nightly-tests, Dependabot y workflows de seguridad | Siguen existiendo solo en develop; cobran efecto al llegar a master (no re-verificado hoy) |
| NVD_API_KEY | Sin verificar |
| Flyway real con checksums/historial | Verificado: 170 validadas, 186 máx, 0 fallidas |
| **Nuevo:** Maven necesita red por dependencias subidas por Dependabot | El `mvnw spring-boot:run` de hoy compiló y arrancó con red disponible; offline: sin verificar. El CI/deploy debe tener acceso a Maven Central |
| **Nuevo:** msw 3 | master `^2.15.0`, develop `^3.0.3` (package.json). Tests del front con msw 3: sin verificar |
| **Nuevo:** service worker + barra de sistema | Sin verificar (requiere navegador/dispositivo): comprobar que el SW actualiza y que la barra de sistema (theme-color) se ve bien tras el release |
| **Nuevo:** ajv-formats se mantiene en 2 | Verificado en package.json: `ajv-formats 2.1.1` y `ajv 8.20.0` iguales en master y develop |

## Limpieza
Contenedor `smoke2-pg` eliminado, backend detenido (8099 libre), worktree temporal de develop eliminado. No se tocó el repo principal ni se pusheó nada. Sin verificar: rollback de V183..V186, migración con volumen real de datos.
