---
proyecto: agustina-bermejo-app
tipo: índice de épica
estado: completada (100 %, relevado el 14-nov-2026; ver Tablero de control)
---

# Épica 9 — Gestión de personas

Ciclo de vida completo de alumnos y personal desde el frontend: preinscripción pública, alta vía wizard, legajo con tabs por dominio, baja lógica, y perfil propio para cualquier rol autenticado. Cubre los 11 endpoints del backend implementado en PR #4 / #17 más los endpoints nuevos identificados durante el diseño de esta épica.

**Dependencia externa**: [[Épica 1 - Login y autenticación]] (Fase 1) debe estar mergeada — ninguna pantalla de negocio funciona sin sesión.

## Fases de esta épica

1. ✅ **Fase 9.1 — Mi perfil** — [[Fase 9.1 - Mi perfil/Spec funcional - Mi perfil|Spec funcional]] · [[Fase 9.1 - Mi perfil/Spec técnica - Mi perfil|Spec técnica]] — datos personales, contacto, domicilio, cambio de contraseña, sesiones activas, notificaciones (tabla App × Email) y apariencia. Specs listas — pendiente implementación.

2. ✅ **Fase 9.2 — Padrón de alumnos** — [[Fase 9.2 - Padrón de alumnos/Spec funcional - Padrón de alumnos|Spec funcional]] · [[Fase 9.2 - Padrón de alumnos/Spec técnica - Padrón de alumnos|Spec técnica]] — listado de alumnos con tabs Activos / Prospectos / Bajas, búsqueda por nombre o DNI, y legajo del alumno con tabs por dominio (Datos personales disponible; Académico, Evaluación y Financiero como placeholders). Specs listas — pendiente implementación.

3. ✅ **Fase 9.3 — Alta de alumno** — [[Fase 9.3 - Alta de alumno/Spec funcional - Alta de alumno|Spec funcional]] · [[Fase 9.3 - Alta de alumno/Spec técnica - Alta de alumno|Spec técnica]] — flujo prospecto con dos entradas (landing pública para el alumno, panel del Preceptor para alta desde mostrador) y wizard multi-step reutilizable (`src/components/Stepper/`). Verificación de email híbrida. Specs listas — pendiente implementación.

4. ✅ **Fase 9.4 — Acciones en el legajo** — [[Fase 9.4 - Acciones en el legajo/Spec funcional - Acciones en el legajo|Spec funcional]] · [[Fase 9.4 - Acciones en el legajo/Spec técnica - Acciones en el legajo|Spec técnica]] — baja de alumno con motivo y reset de contraseña, ambas como modales que se agregan al Legajo de la Fase 9.2. Sin pantallas nuevas. Specs listas — pendiente implementación.

5. ✅ **Fase 9.5 — Gestión de personal** — [[Fase 9.5 - Gestión de personal/Spec funcional - Gestión de personal|Spec funcional]] · [[Fase 9.5 - Gestión de personal/Spec técnica - Gestión de personal|Spec técnica]] — listado de personal (Docentes + Preceptores), legajo de personal, alta (form en modal), edición, baja lógica reversible (`INACTIVE`) y reset de contraseña. Solo Administrativo y Director. Specs listas — pendiente implementación.

## Diseño de cada fase

### Fase 9.1 — Mi perfil (todos los roles)

**Secciones de la pantalla:**
- Datos personales: nombre, apellido, DNI, rol (read-only) + foto editable (JPG/PNG, 5 MB)
- Datos de contacto: email, teléfono
- Domicilio: dirección completa
- Seguridad: cambio de contraseña (invalida todos los RefreshTokens) + métodos de login activos (Contraseña / Google)
- Apariencia: tema claro/oscuro
- Notificaciones: tabla App × Email, opt-out por defecto (todo prendido), WhatsApp como placeholder deshabilitado. Eventos disponibles: Alta de cuenta, Inscripción a materia, Nota cargada, Factura generada, Vencimiento próximo, Mesa de examen, Aviso institucional.
- Sesiones activas: listado de RefreshTokens + botón "Cerrar todas las sesiones"

**Backend nuevo necesario antes de implementar:**
- `PUT /me/password` — invalida todos los RefreshTokens del usuario
- `PUT /me/photo` — campo `photo_path` en `Person` + `FileStorageService`
- `GET /me/notification-preferences` y `PUT /me/notification-preferences` — tabla `NotificationPreference`
- Campo `telefono` en `Person` (migración)
- `authProvider` multi-proveedor: tabla `person_auth_provider` en lugar de columna única (permite tener local + Google simultáneamente)

---

### Fase 9.2 — Padrón de alumnos (Preceptor, Administrativo)

**Pantalla 1 — Listado de alumnos:**
- Tabs: Activos / Prospectos / Bajas (mapean a `?status=` y `onboardingStatus`)
- Búsqueda por nombre o DNI
- Patrón card-por-fila en mobile (tabla densa)
- Click en fila → Legajo

**Pantalla 2 — Legajo del alumno:**
- Tab Datos personales + documentos — disponible en 9.2
- Tab Académico — placeholder (se completa al implementar épica de inscripciones frontend)
- Tab Evaluación — placeholder (se completa al implementar épica de evaluación frontend)
- Tab Financiero — placeholder con subsecciones: estado financiero, becas activas + botón "Otorgar beca", facturas, historial de pagos (se completa al implementar épica de facturación frontend)

**Deuda técnica documentada:** ver [[Deuda técnica y gaps de QA]] — completar tabs del legajo al implementar cada épica dependiente.

---

### Fase 9.3 — Alta de alumno: flujo prospecto (Público, Preceptor, Administrativo)

**Dos entradas al mismo flujo:**
1. Landing pública: el alumno llena el Step 1 sin autenticación. Sistema envía verificación de email. El email verificado se muestra como estado en el wizard del Preceptor pero no lo bloquea para avanzar.
2. Desde el panel (mostrador): el Preceptor/Admin carga los datos del alumno en persona. Se saltea la verificación de email — la identidad ya fue validada con documentos físicos.

**Wizard multi-step (`src/components/Stepper/` — componente compartido):**
- Step 1: Datos básicos (nombre, apellido, email, teléfono)
- Step 2: Documentos (subir DNI, analítico secundario, foto — PDF/JPG/PNG, máx 5 MB)
- Step 3: Datos de confirmación (número de DNI, domicilio completo)
- Step 4: Resumen + confirmación modal obligatorio

**Reglas del stepper (estandarizadas para toda la app):**
- Gris = no iniciado · Azul/acento = en curso · Verde = completo
- Navegación libre entre steps (puede ir y volver)
- Borrador guardado en el backend vía `PUT /prospects/{id}`
- Modal de confirmación en cada acción "Guardar"
- El step queda verde cuando todos sus campos están completos

**Decisiones de diseño cerradas:**
- Verificación de email: híbrida según origen (landing = verificar; mostrador = saltear)
- El estado de verificación es informativo en el wizard, nunca un bloqueo duro
- `username = DNI` se asigna al confirmar el alta (`POST /prospects/{id}/confirm`)
- La confirmación del alta dispara `requestPasswordReset` automáticamente → el alumno recibe el email de activación de contraseña

**Backend nuevo necesario:**
- `PUT /prospects/{id}` — guardar estado intermedio del wizard sin confirmar
- Campo `emailVerified` en `Person`
- `POST /prospects/{id}/send-verification` — emite o reenvía el token de verificación
- `GET /verify-email?token=` — endpoint público que activa `emailVerified`

---

### Fase 9.4 — Acciones en el legajo (Preceptor, Administrativo)

Sin pantallas nuevas — modales que se agregan al Legajo de 9.2.

**Modal: Dar de baja al alumno**
- Select de motivo: `ABANDONO / CAMBIO_CARRERA / OTRO`
- Textarea de detalle libre (opcional)
- Confirmación destructiva obligatoria
- Post-baja: alumno pasa a tab "Bajas", legajo queda read-only
- Endpoint: `POST /students/{id}/withdraw`

**Modal: Resetear contraseña del alumno**
- Confirmación simple — el sistema manda el email de reset al alumno
- Backend responde 202, no se expone ninguna contraseña
- Endpoint: `POST /students/{id}/reset-password`

Ambas acciones invalidan la query del legajo al completarse.

---

### Fase 9.5 — Gestión de personal (Administrativo, Director)

**Pantallas:**
- Listado de personal: tabs Activos / Bajas, filtro por rol (Docente / Preceptor)
- Legajo de personal: datos del staff, comisiones asignadas (placeholder — se completa en [[Épica 10 - Gestión académica]]), botones de acción
- Modal: Alta de personal (Docente o Preceptor) — solo Administrativo
- Modal: Alta de Administrativo — solo Director (RF-DI-04, backend pendiente)
- Modal: Edición de personal — solo contacto y domicilio, sin DNI ni rol

**Decisión: baja lógica del personal**
- `person.status = INACTIVE` (reversible, no `DELETED`) — un docente puede volver
- Login bloqueado inmediatamente
- FK de comisiones preservadas — historia intacta
- Reasignación de comisiones: flujo en [[Épica 10 - Gestión académica]]

**Sin verificación de email en el alta de personal** — el Administrativo carga el email correcto en nombre del nuevo staff, la identidad ya está validada presencialmente. El sistema envía el link de activación de contraseña.

**Backend nuevo necesario:**
- `GET /staff` — listado de personal (no existe hoy)
- `POST /staff/{id}/reset-password` — mismo patrón que alumnos
- `POST /staff/{id}/withdraw` — baja lógica a `INACTIVE`, preserva todas las FKs
- RF-DI-04 backend: alta de Administrativo por Director (excluido del PR #4)

## Épicas identificadas durante el diseño

Durante la sesión de diseño de esta épica se identificaron dos épicas nuevas que no existían en el roadmap:

- **[[Épica 10 - Gestión académica]]** — Alta de carrera/curso, alta de cohorte (manual o automático heredando config del anterior), asignación de docentes a comisiones por cohorte, y reasignación de comisiones tras baja de docente. Desbloquea el tab Académico del legajo de 9.2 y el tab Comisiones del legajo de 9.5.
- **[[Épica 11 - Ausentismo del docente]]** — Registro de ausencias por día/período/comisión, notificación a alumnos de la comisión afectada, gestión de reemplazantes y reportes de ausentismo. Tiene dependencia de [[Épica 10 - Gestión académica]].

## Backend total requerido por esta épica

| Endpoint | Fase | Estado |
|---|---|---|
| `PUT /me` | 9.1 | ✅ existe |
| `PUT /me/password` | 9.1 | 🔲 nuevo |
| `PUT /me/photo` | 9.1 | 🔲 nuevo |
| `GET /me/notification-preferences` | 9.1 | 🔲 nuevo |
| `PUT /me/notification-preferences` | 9.1 | 🔲 nuevo |
| `GET /students` | 9.2 | ✅ existe |
| `GET /students/{id}` | 9.2 | ✅ existe |
| `GET /prospects/{id}/documents` | 9.2 | ✅ existe |
| `POST /prospects` | 9.3 | ✅ existe |
| `PUT /prospects/{id}` | 9.3 | 🔲 nuevo |
| `POST /prospects/{id}/documents` | 9.3 | ✅ existe |
| `POST /prospects/{id}/confirm` | 9.3 | ✅ existe |
| `POST /prospects/{id}/send-verification` | 9.3 | 🔲 nuevo |
| `GET /verify-email?token=` | 9.3 | 🔲 nuevo |
| `POST /students/{id}/withdraw` | 9.4 | ✅ existe |
| `POST /students/{id}/reset-password` | 9.4 | ✅ existe |
| `GET /staff` | 9.5 | 🔲 nuevo |
| `POST /staff` | 9.5 | ✅ existe |
| `PUT /staff/{id}` | 9.5 | ✅ existe |
| `POST /staff/{id}/reset-password` | 9.5 | 🔲 nuevo |
| `POST /staff/{id}/withdraw` | 9.5 | 🔲 nuevo |

## Próximos pasos

Antes de implementar cualquier fase: **mockup de la fase en el sistema de diseño Vidrio Líquido** → acuerdo → spec técnica → implementación. No se codea sin mockup aprobado.

El orden recomendado respeta las dependencias del diagrama del Índice:
1. Implementar 9.1 primero (desbloquea 9.2 y 9.5, y requiere el backend nuevo más extenso)
2. Implementar 9.2 (desbloquea 9.3 y 9.4)
3. Implementar 9.3 y 9.4 en paralelo
4. Implementar 9.5 (independiente de 9.2–9.4, puede hacerse antes o después)


## Mockups pendientes de aprobación (2-nov, prueba #465)
- [[Legajo del alumno · Académico y Evaluación]]
