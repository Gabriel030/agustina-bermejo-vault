---
proyecto: agustina-bermejo-app
tipo: propuesta
estado: propuesta, a decidir por Gabriel
fecha: 2026-10-31
relacionado: "[[Plan de documentación y manual de usuario (31-oct)]], [[Mapa de capacidades por rol y flujos transversales (31-oct-2026)]]"
---

# Propuesta de organización de la documentación

Pedido de Gabriel (31-oct-2026): la documentación técnica nos sirve a nosotros y hay que mantenerla viva, con índice; aparte, un documento para el usuario con pasos y capturas de pantalla señaladas. Se aceptan propuestas de cualquier tamaño.

## Principios (salen del modelo de negocio y del código)

1. **Dos públicos, dos documentos, dos lugares.** Lo técnico vive en el repo (`docs/`), se revisa en cada PR junto al código. El manual de usuario vive aparte (`docs/manual/`), en castellano y sin jerga. Obsidian queda para roadmap, specs y decisiones (D-xxx, ADR), no para documentación operativa.
2. **Lo que se puede generar, se genera; lo que se escribe a mano, se verifica.** El repo ya tiene el modelo a imitar: `contracts/openapi.json`, `docs/architecture/*` y `docs/billing/policy-catalog.md` fallan en CI si quedan viejos. Todo anexo nuevo copia ese patrón.
3. **Documentos cortos, con índice.** Un archivo por tema (de 1 a 3 pantallas de lectura) y un índice que los une, no un documento gigante.
4. **El producto se vende por módulos (add-ons).** Cada página que dependa de un módulo opcional (facturación) lo declara, y el manual se puede armar con o sin esos capítulos según lo que tenga activo el instituto.
5. **Cada documento dice cuándo se verificó por última vez y contra qué.**

## Documento técnico (para nosotros)

Ubicación: `docs/` con `docs/README.md` como índice. Estructura propuesta:

| Sección | Contenido | Cómo se mantiene |
|---|---|---|
| Visión y alcance | qué es el producto, qué módulos tiene, qué entra en el MVP | a mano, corto |
| Arquitectura | capas y módulos, patrón ADR 0002, lista de ADR | diagramas generados (`docs/architecture`), ADR a mano |
| Dominio | glosario, reglas de negocio por función (inscripción, asistencia, notas, exámenes y finales) | a mano, con enlace a los tests que las prueban |
| Seguridad y roles | matriz de capacidades por rol | **generada** de `authorization-matrix.csv` |
| Eventos y notificaciones | tabla evento → listener → tema → destinatarios | **generada** de los listeners y `NotificationType` |
| Procesos periódicos | jobs y orden del pipeline nocturno | **generada** de `@Scheduled` |
| Datos | modelo y migraciones | DER generado, tabla de migraciones generada |
| Facturación | motor v2 | ya existe (`docs/billing`) |
| Operación | despliegue por instituto, módulos on/off, backups, runbooks | a mano |
| Desarrollo | cómo agregar un módulo/funcionalidad, tests, CI | `docs/context/*` ya existe, se limpia |

**Cómo se evita que se desactualice:**
- Test que exige que todo documento de `docs/` esté en el índice y que los enlaces internos existan.
- Cada anexo generado tiene un test "verify" (igual que el catálogo de políticas).
- Una cabecera por documento a mano con `verificado: fecha y commit`; un script lista los que llevan más de N días.
- Casilla en la plantilla de PR: "cambia comportamiento visible o permisos → ¿actualizaste docs?".

## Manual de usuario (para quien opera la app)

Ubicación: `docs/manual/`, un archivo por tarea. Formato de salida: HTML y PDF por rol.

- **Estructura recomendada** (se decide con el mapa de capacidades): un capítulo por rol con sus pantallas y tareas, un capítulo de **flujos entre roles** (lo que abarca varios roles, requiere autorización o dispara notificaciones) y un capítulo de **puesta en marcha del instituto** (crear carrera, curso, ciclos, comisiones, personal), más un anexo de permisos y notificaciones generado.
- **Cada tarea**: para qué sirve, quién puede hacerla, pasos numerados, captura con la zona señalada, qué pasa después (a quién se notifica) y errores comunes.
- **Capturas**: se sacan con Playwright, que ya existe en `e2e/`, con los usuarios demo; cada captura marca el elemento con un recuadro y un número. Se vuelven a generar con un comando, así que cuando cambia una pantalla se regeneran en vez de rehacerse a mano.
- **Módulos opcionales**: cada capítulo lleva una etiqueta `requiere: facturación`; el build del manual excluye lo apagado.
- **Páginas `Placeholder`** no se documentan hasta que existan.

## Tres tamaños posibles

| Opción | Qué incluye | Costo estimado (plataforma) | Cuándo |
|---|---|---|---|
| **Liviana (recomendada)** | README al día, índice de `docs/` con su test, anexos generados (matriz, notificaciones, jobs, migraciones), ADR faltantes, manual con los 8 recorridos de punta a punta y la puesta en marcha | ~600k en 4 olas | técnico: ya; manual: tras la cobertura |
| Media | lo anterior + manual completo por rol con todas las pantallas + DER generado | ~1M | tras estabilizar pantallas |
| Pesada | portal de documentación publicado (MkDocs/Docusaurus) con búsqueda y versiones por instituto | +300k | cuando haya institutos reales |

La opción liviana ya cubre lo que pediste y deja crecer a la media. El portal publicado conviene cuando haya más de un instituto, no antes.

## Orden

1. Documento técnico: README, índice con test, generadores y ADR faltantes (no depende de pantallas, puede empezar ya).
2. Cobertura de casos de uso en la gestión educativa (prioridad de Gabriel antes del manual).
3. Manual: puesta en marcha y flujos transversales; después los capítulos por rol.
