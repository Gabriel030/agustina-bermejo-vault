---
proyecto: agustina-bermejo-app
tipo: spec funcional
estado: lista para implementar
épica: "[[Épica 9 - Gestión de personas]]"
spec técnica: "[[Spec técnica - Padrón de alumnos]]"
---

# Spec funcional — Padrón de alumnos

## Qué resuelve y para quién

Preceptores y Administrativos necesitan ver el listado completo de alumnos de la institución, buscarlos por nombre o DNI, y acceder al legajo individual de cada uno para ver sus datos personales y documentos. El Director tiene acceso de lectura a las mismas pantallas.

Esta fase provee dos pantallas: el listado de alumnos con filtrado por estado, y el legajo del alumno con las secciones que están disponibles en esta fase. Las secciones académica, de evaluación y financiera del legajo son placeholders que se completan en las épicas correspondientes.

## Flujos de usuario

### 1 — Ver el listado de alumnos

1. El usuario navega a la sección "Padrón de alumnos" desde el menú principal.
2. El sistema carga el listado con el tab **Activos** seleccionado por defecto (`status=ACTIVE&onboardingStatus=CONFIRMADO`).
3. Cada fila muestra: nombre completo, DNI, email y estado de onboarding.
4. La lista se ordena por apellido ascendente por defecto.

### 2 — Cambiar de tab

1. El usuario hace click en uno de los tres tabs: **Activos**, **Prospectos** o **Bajas**.
2. El sistema recarga la lista con los parámetros correspondientes:
   - **Activos**: `status=ACTIVE&onboardingStatus=CONFIRMADO`
   - **Prospectos**: `onboardingStatus=PROSPECTO` (sin filtro de status)
   - **Bajas**: `status=INACTIVE`
3. La búsqueda activa se mantiene al cambiar de tab.

### 3 — Buscar alumnos por nombre o DNI

1. El usuario escribe en el campo de búsqueda.
2. El sistema filtra la lista de forma reactiva (debounce de 300ms) aplicando el texto como búsqueda sobre nombre, apellido y DNI simultáneamente.
3. Si no hay resultados, se muestra el estado vacío: "No se encontraron alumnos que coincidan con la búsqueda."
4. La búsqueda se combina con el tab activo (ambos filtros aplican al mismo tiempo).

### 4 — Acceder al legajo de un alumno

1. El usuario hace click en una fila del listado.
2. El sistema navega al legajo del alumno.
3. El legajo muestra tabs: **Datos personales**, **Académico**, **Evaluación**, **Financiero**.
4. El tab **Datos personales** está disponible. Los otros tres muestran el placeholder "Disponible próximamente".

### 5 — Ver datos personales en el legajo

El tab Datos personales muestra dos secciones:

**Información personal:**
- Nombre y apellido (solo lectura)
- DNI
- Sexo/Género
- Nacionalidad
- Teléfono
- Email
- Username (solo lectura)
- Estado del alumno (Activo / Prospecto / Baja)

**Domicilio:**
- Calle, Número, Piso, Ciudad, Provincia, Código Postal, País

Si el alumno está en estado Baja, se muestra además:
- Motivo de baja
- Detalle de baja (si fue cargado)

### 6 — Ver documentos en el legajo

Al final del tab Datos personales (o en una subsección "Documentos"), se muestra la lista de documentos subidos del alumno:
- DNI frente (DNI_FRENTE)
- DNI dorso (DNI_DORSO)
- Analítico secundario (ANALITICO_SECUNDARIO)

Cada documento muestra: tipo, fecha de carga, y un botón/link para ver el archivo (si hay implementación de storage disponible — en esta fase se muestra el estado del documento sin preview de archivo).

Si el alumno no tiene documentos cargados, se muestra: "Sin documentos cargados."

## Reglas de negocio

- El tab **Activos** muestra alumnos con `status=ACTIVE` y `onboardingStatus=CONFIRMADO`. Un prospecto confirmado que todavía no inició sesión no aparece en Activos — sí en Prospectos.
- El tab **Prospectos** muestra alumnos en proceso de onboarding (`onboardingStatus=PROSPECTO`), sin importar su `status`.
- El tab **Bajas** muestra alumnos con `status=INACTIVE`. Los alumnos con `status=DELETED` no se muestran en ningún tab (son eliminaciones físicas de datos, fuera del scope de esta pantalla).
- La búsqueda es case-insensitive y busca coincidencias parciales (LIKE `%término%`) en nombre, apellido y DNI.
- El Director puede ver todo el listado y todos los legajos, pero **no puede realizar ninguna acción** sobre ellos — eso es de Fase 9.4.
- Los documentos del alumno se obtienen de la entidad `StudentDocument` vinculada al student. La URL real del archivo no se expone en esta fase (pendiente decisión de storage).

## Criterios de aceptación

- **Dado** que un PRECEPTOR navega al padrón, **cuando** la pantalla carga, **entonces** ve la lista de alumnos con `status=ACTIVE&onboardingStatus=CONFIRMADO` y el tab "Activos" seleccionado.
- **Dado** que el usuario hace click en el tab "Prospectos", **cuando** la lista recarga, **entonces** muestra solo alumnos con `onboardingStatus=PROSPECTO`.
- **Dado** que el usuario hace click en el tab "Bajas", **cuando** la lista recarga, **entonces** muestra solo alumnos con `status=INACTIVE`.
- **Dado** que el usuario escribe "garcia" en el buscador, **cuando** pasan 300ms, **entonces** la lista muestra solo alumnos cuyo nombre, apellido o DNI contienen "garcia" (case-insensitive), combinado con el tab activo.
- **Dado** que no hay alumnos que coincidan con la búsqueda, **cuando** la lista se actualiza, **entonces** muestra el mensaje de estado vacío.
- **Dado** que el usuario hace click en una fila, **cuando** navega al legajo, **entonces** ve el nombre completo del alumno en el encabezado y el tab "Datos personales" activo.
- **Dado** que el legajo de un alumno con domicilio cargado está abierto, **cuando** el usuario ve el tab de datos personales, **entonces** ve la dirección completa (calle, número, piso, ciudad, provincia, CP, país).
- **Dado** que el alumno está en estado "Baja", **cuando** el usuario ve el legajo, **entonces** el tab de datos personales muestra el motivo de baja y el detalle si existe.
- **Dado** que el alumno tiene documentos cargados, **cuando** el usuario ve el tab de datos personales, **entonces** ve la lista de documentos con su tipo y fecha de carga.
- **Dado** que un DIRECTOR accede al legajo, **cuando** el frontend evalúa los permisos, **entonces** no muestra ningún botón de acción (baja, reset de contraseña).

## Fuera de alcance

- **Baja de alumno y reset de contraseña**: son modales que se agregan en Fase 9.4 sobre este mismo legajo.
- **Tab Académico**: placeholder. Se completa al implementar la épica de inscripciones académicas.
- **Tab Evaluación**: placeholder. Se completa al implementar la épica de evaluación.
- **Tab Financiero**: placeholder. Se completa al implementar la épica de facturación.
- **Preview de archivos**: mostrar el contenido del PDF/imagen de los documentos requiere una decisión de storage (local vs. S3). En esta fase solo se muestra la metadata (tipo y fecha).
- **Paginación**: el listado devuelve todos los alumnos sin paginar. Si el volumen de alumnos lo requiere, la paginación se agrega como mejora posterior.
- **Edición del legajo**: el legajo del alumno es de solo lectura en esta fase. La edición de datos del alumno (si aplica) se define en una épica separada.
- **Export a Excel/CSV**: fuera de scope.

## Preguntas abiertas

- ¿El campo Sexo/Género debe mostrarse como texto libre (como está en la BD como VARCHAR) o como un select con opciones predefinidas? La entidad ya tiene `sex` como `VARCHAR` libre — si se define un enum, requiere migración.
- ¿Los documentos deben poder verse inline (PDF/imagen) en el legajo, o solo mostrar si están cargados o no? Depende de la decisión de storage.
